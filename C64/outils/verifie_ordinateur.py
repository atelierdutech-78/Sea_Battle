"""Teste l'étape 4 dans VICE : tir de l'ordinateur sur 400 parties, puis tours affichés.

Usage : verifie_ordinateur.py [dossier des captures]
Chaque tir est comparé aux cases permises par les règles, calculées ici
avec les seuls résultats des tirs précédents.
"""
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from genere_donnees import RACINE
from verifie_placement import (HASARD, TAILLES, bateaux, ecran_attendu, execute, flotte_valide,
                               grille_attendue, joue, message, touches, viseur)
from verifie_tir import CODE, FLOTTE, INVITE, tir

PARTIES = 100               # par lot ; 100 octets de tirs et 100 octets de flotte chacune
NOMS = ["PORTE-AVION", "CROISEUR", "SOUS-MARIN", "SOUS-MARIN", "TORPILLEUR"]

debut, _, suite = HASARD.partition("lot_suivant:")
_, _, sources = suite.partition("repere:")
SIMULATION = debut + """lot_suivant:
    lda #CAMP_JOUEUR
    jsr place_hasard
    jsr prepare_partie
    ldy #99
sim_copie:
    lda FLOTTE_J,y
    sta ($f5),y
    lda #255
    sta sim_tirs,y
    dey
    bpl sim_copie
    lda #0
    sta $02aa
sim_tir:
    jsr ia_choisit
    jsr ia_tire
    jsr index_viseur
    tya
    ldy $02aa
    sta sim_tirs,y
    inc $02aa
    lda $02aa
    cmp #100
    beq sim_note
    lda total+CAMP_JOUEUR
    bne sim_tir
sim_note:
    jsr sim_avance
    ldy #99
sim_copie2:
    lda sim_tirs,y
    sta ($f5),y
    dey
    bpl sim_copie2
    jsr sim_avance
    dec $02a8
    beq repere
    jmp lot_suivant
sim_avance:
    lda $f5
    clc
    adc #100
    sta $f5
    bcc sim_avance_fin
    inc $f6
sim_avance_fin:
    rts
sim_tirs = $0334
repere:""" + sources + """
!source "{racine}/tir.asm"
!source "{racine}/ordinateur.asm"
!source "{racine}/ecrans.asm"
confirme_tir = sim_avance_fin
tire_adverse = tire         ; réseau : hors sujet ici
choisit_adverse = ia_choisit
reseau_jeu = $ffff
ecran_records = $ffff
texte_adresse = $ffff
lettres_lo = $ffff
lettres_hi = $ffff
bords_titre = $ffff
nom_langue = $ffff
bord_resultat = $ffff
"""

# Le joueur n'a plus qu'une case intacte : l'ordinateur doit la trouver.
CODE_DEFAITE = CODE.replace("test_flotte:", """test_flotte:
    jsr test_imposee
    lda #0
    sta pos_y
def_ligne:
    lda #0
    sta pos_x
def_case:
    jsr index_viseur
    lda FLOTTE_J,y
    beq def_suivante
    lda total+CAMP_JOUEUR
    cmp #1
    beq def_suivante
    jsr ia_tire
def_suivante:
    inc pos_x
    lda pos_x
    cmp #10
    bne def_case
    inc pos_y
    lda pos_y
    cmp #10
    bne def_ligne
    lda #4
    sta pos_x
    sta pos_y
    rts
test_imposee:""")


def cases_permises(connu, dernier):
    """Cases permises par la spécification. connu : {(x, y): "eau" | "touche" | "coule"}."""
    libres = [(x, y) for y in range(10) for x in range(10) if (x, y) not in connu]
    sens = [(1, 0), (-1, 0), (0, 1), (0, -1)]

    def touche(x, y):
        return connu.get((x, y)) == "touche"

    voisines = {c for c in libres for dx, dy in sens if touche(c[0] + dx, c[1] + dy)}
    bouts = {c: (c[0] + dx, c[1] + dy) for c in libres for dx, dy in sens
             if touche(c[0] + dx, c[1] + dy) and touche(c[0] + 2 * dx, c[1] + 2 * dy)}
    suite = {c for c in libres for dx, dy in sens
             if (c[0] + dx, c[1] + dy) == dernier and touche(*dernier) and touche(c[0] + 2 * dx, c[1] + 2 * dy)}
    if voisines:
        return "poursuite", suite or set(bouts) or voisines
    paires = {c for c in libres if sum(c) % 2 == 0}
    return "chasse", paires or set(libres)


def rejoue(grille, tirs):
    """Contrôle une partie. Rend (erreur ou None, nombre de tirs)."""
    tirs = [t for t in tirs if t != 255]
    if len(set(tirs)) != len(tirs):
        return "case jouée deux fois", len(tirs)
    connu, dernier, touches_ = {}, None, 0
    for n, t in enumerate(tirs):
        c = (t % 10, t // 10)
        if touches_ == 17:
            return "tir après la fin", len(tirs)
        mode, permises = cases_permises(connu, dernier)
        if c not in permises:
            return f"tir {n} en {c} hors règle ({mode})", len(tirs)
        b = grille[t]
        connu[c] = "touche" if b else "eau"
        if b:
            touches_ += 1
            dernier = c
            bateau = [(k % 10, k // 10) for k in range(100) if grille[k] == b]
            if all(connu.get(k) == "touche" for k in bateau):
                connu.update({k: "coule" for k in bateau})
    return None if touches_ == 17 else "partie non finie", len(tirs)


def vue_flotte(flotte, tirs):
    """Écran attendu de « ma flotte », avec les tirs reçus."""
    e, c = map(bytearray, ecran_attendu(flotte))
    grille = grille_attendue(flotte)
    for i, (x, y, v) in enumerate(flotte):
        cases = [(y + k * v) * 10 + x + k * (1 - v) for k in range(TAILLES[i])]
        if all(tirs[k] == 2 for k in cases):
            for k in range(2 * TAILLES[i] - 1):
                c[(4 + 2 * y + k * v) * 40 + 3 + 2 * x + k * (1 - v)] = 7
        else:
            for k in cases:
                if tirs[k] == 2:
                    p = (4 + 2 * (k // 10)) * 40 + 3 + 2 * (k % 10)
                    e[p], c[p] = 106, 7
    for k in range(100):
        if tirs[k] == 1:
            assert grille[k] == 0
            p = (4 + 2 * (k // 10)) * 40 + 3 + 2 * (k % 10)
            e[p], c[p] = 111, 3
    return bytes(e), bytes(c)


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    ok_global = True

    def note(nom, ok, detail=""):
        nonlocal ok_global
        ok_global &= ok
        print("OK   " if ok else "ECHEC", nom, detail)

    lots = [0x1234, 0xBEEF, 0x0001, 0x7A5C]
    vides = [(2, 2), (3, 2), (4, 2), (6, 2), (7, 2), (2, 3), (3, 3), (4, 3)]
    prefixe = touches("R\r") + [(8, 0, 0)]
    with ThreadPoolExecutor(4) as pool:
        sims = [pool.submit(execute, SIMULATION.format(racine=RACINE.as_posix(), graine=g, lot=PARTIES),
                            [(0x5000, PARTIES * 200)], 250_000_000) for g in lots]
        f_vise = pool.submit(joue, prefixe + tir(2, 2) + [(46, 0, 0)], "ordi_vise", sortie, "TEST_FLOTTE = 1", CODE)
        f_msg = pool.submit(joue, prefixe + tir(2, 2) + [(110, 0, 0)], "ordi_tire", sortie, "TEST_FLOTTE = 1", CODE)
        f_retour = pool.submit(joue, prefixe + tir(2, 2) + [(2600, 0, 0)], "ordi_retour", sortie,
                               "TEST_FLOTTE = 1", CODE)
        f_perdu = pool.submit(joue, prefixe + sum((tir(*c) + [(420, 0, 0)] for c in vides), []),
                              "ordi_gagne", sortie, "TEST_FLOTTE = 1\nTEST_STOP = 1", CODE_DEFAITE)
        sims = [f.result()[0] for f in sims]

    parties = [(s[i:i + 100], s[i + 100:i + 200]) for s in sims for i in range(0, len(s), 200)]
    note("flottes valides", all(flotte_valide(g) for g, _ in parties), str(len(parties)))
    bilans = [rejoue(g, t) for g, t in parties]
    fautes = [b[0] for b in bilans if b[0]]
    note("parties conformes aux règles", not fautes, f"{len(parties) - len(fautes)}/{len(parties)} {fautes[:3]}")
    longueurs = sorted(b[1] for b in bilans)
    print("      tirs pour gagner : de", longueurs[0], "à", longueurs[-1], ", médiane", longueurs[len(longueurs) // 2])
    note("parties différentes", len(set(parties)) >= 0.99 * len(parties), str(len(set(parties))))

    v, e, c, t = f_vise.result()
    note("visée : message", message(e) == "L'ORDINATEUR VISE VOTRE FLOTTE", message(e))
    ae, ac = vue_flotte(bateaux(v, 0), v[200:300])
    note("visée : viseur", viseur(t) == (v[0x222], v[0x223]), str(viseur(t)))
    note("visée : écran", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
    note("visée : pas encore de tir", v[200:300] == bytes(100))

    v, e, c, t = f_msg.result()
    tirs = [k for k in range(100) if v[200 + k]]
    note("résultat : un seul tir", len(tirs) == 1, str(tirs))
    if tirs:
        note("résultat : viseur", viseur(t) == (tirs[0] % 10, tirs[0] // 10))
        note("résultat : son", v[0x278] == {1: 2, 2: 3}[v[200 + tirs[0]]], str(v[0x278]))
        nom = f"{chr(65 + tirs[0] // 10)}{tirs[0] % 10 + 1}".ljust(4)
        texte = nom + (": L'ORDINATEUR TIRE A L'EAU" if v[200 + tirs[0]] == 1 else ": L'ORDINATEUR VOUS TOUCHE !")
        note("résultat : message", message(e) == texte, message(e))
    ae, ac = vue_flotte(bateaux(v, 0), v[200:300])
    note("résultat : écran", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)

    v, e, c, t = f_retour.result()
    eau = sum(1 for k in v[200:300] if k == 1)
    note("retour : un seul tir à l'eau, puis la main passe", eau == 1 and t[0] == 1,
         f"{sum(1 for k in v[200:300] if k)} tir(s)")
    ae, ac = map(bytearray, ecran_attendu([]))
    k = (4 + 2 * 2) * 40 + 3 + 2 * 2
    ae[k], ac[k] = 111, 3
    note("retour : viseur", viseur(t) == (2, 2))
    note("retour : son terminé", v[0x279] == 0)
    note("retour : écran des tirs", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
    note("retour : message", message(e) == INVITE, message(e))

    v, e, c, t = f_perdu.result()
    note("défaite : 17 cases touchées", v[0x25A] == 0 and sum(1 for k in v[200:300] if k == 2) == 17)
    note("défaite : écran de fin", v[0x270] == 6)
    note("défaite : flotte adverse intacte", v[100:200] == grille_attendue(FLOTTE))

    code = (RACINE / "ordinateur.asm").read_text(encoding="utf-8")
    choix = code[code.index("ia_choisit:\n"):code.index("ia_tire:\n")]
    note("le choix ne lit pas la flotte du joueur", not re.search(r"FLOTTE|GRILLE|TIRS|bat_|choisit_camp", choix))
    return 0 if ok_global else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
