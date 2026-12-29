"""Teste l'étape 5 dans VICE : écran titre, écran de fin, nouvelle partie.

Usage : verifie_parties.py [dossier des captures]
"""
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from langues import code_ecran
from verifie_ordinateur import CODE_DEFAITE, vue_flotte
from verifie_placement import BAS, FEU, HAUT, bateaux, ecran_attendu, flotte_valide, joue, message, touches, viseur
from verifie_tir import CASES, CODE, FLOTTE, OPTIONS, attendu, tir

TOUTES = [c for bateau in CASES for c in bateau]
FIN = "RET=NOUVELLE PARTIE   ESP=AUTRE FLOTTE"
PLACEMENT = "PORTE-AVION RET=OK ESP=TOURNER R=HASARD"

# Toutes les cases vides de l'ordinateur sont déjà jouées : la victoire arrive au 100e tir.
CODE_CENT = CODE.replace("test_flotte:", """test_flotte:
    jsr test_imposee
    ldx #99
cent_case:
    lda FLOTTE_O,x
    bne cent_suite
    lda #1
    sta TIRS_O,x
cent_suite:
    dex
    bpl cent_case
    rts
test_imposee:""")


def ligne(ecran, n):
    return "".join(chr(v + 64) if 1 <= v <= 26 else chr(v) for v in ecran[n * 40:n * 40 + 40]).rstrip()


def couleurs_texte(ecran, couleurs, n):
    return {couleurs[k] & 15 for k in range(n * 40, n * 40 + 40) if ecran[k] != 32}


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    ok_global = True

    def note(nom, ok, detail=""):
        nonlocal ok_global
        ok_global &= ok
        print("OK   " if ok else "ECHEC", nom, detail)

    prefixe = touches("R\r") + [(8, 0, 0)]
    gagne = prefixe + sum((tir(*c) for c in TOUTES), []) + [(10, 0, 0)]
    feu = [(4, FEU, 0), (12, 0, 0)]
    perdu = prefixe + sum((tir(*c) + [(420, 0, 0)] for c in
                           [(2, 2), (3, 2), (4, 2), (6, 2), (7, 2), (2, 3), (3, 3), (4, 3)]), [])
    rejoue = [(12, 0, 0)] + prefixe
    imposee = "TEST_FLOTTE = 1\nTEST_STOP = 1"
    essais = {
        "titre": ([(30, 0, 0)], "", "", False),
        "titre_autres_touches": (touches("R A1") + [(4, BAS, 0), (4, 0, 0), (4, HAUT, 0), (4, 0, 0)], "", "", False),
        "titre_bas": ([(4, BAS, 0), (4, 0, 0)], "", "", False),
        "titre_zs": (touches("WWSSSW") + [(8, 0, 0)], "", "", False),
        "f1": (touches("\x85") + [(20, 0, 0)], "", "", False),
        "f1_retour": (touches("\x85\r") + [(20, 0, 0)], "", "", False),
        "f1_f5": (touches("\x85\x87") + [(60, 0, 0)], "", "", False),
        "f3": (touches("\x86") + [(12, 0, 0)], "", "", False),
        "f3_placement": (touches("\x86\x85\x86\x87\x88") + [(12, 0, 0)], "", "", False),
        "f5": (touches("\x87\x85\x86\x88") + [(60, 0, 0)], "", "", False),
        "f7": (touches("\x88\x91\r") + [(12, 0, 0)], "", "", False),
        "titre_fin": ([(4, BAS, 0), (4, 0, 0)] * 4, "", "", False),
        "menu_reseau": (touches("\x11\r") + [(60, 0, 0)], "", "", False),
        "menu_saisie": (touches("\x11\r\x11\x11\x11\r" + "\x14" * 7 + "NIC.O9") + [(8, 0, 0)], "", "", False),
        # Page des langues depuis le titre : français, puis espagnol. Le nom de départ est traduit.
        "langue_menu": (touches("\x11\x11\r\x11\r\x11\r") + [(60, 0, 0)], "", "", False),
        "langue_it": (touches("\x88" + "\x11" * 3 + "\r\x87") + [(60, 0, 0)], "", "", False),
        # Un nom tapé reste le même. STOP garde la langue en cours.
        "langue_nom": (touches("\x11\r\x11\x11\x11\r" + "\x14" * 7 + "NICO\r\x03\x11\x11\r\x11\x11\r\x11\x11\r\x91\x03\x11\r")
                       + [(60, 0, 0)], "", "", False),
        "menu_retour": (touches("\x11\r" + "\x11" * 5 + "\r") + [(8, 0, 0)], "", "", False),
        "stop_placement": (touches("\rC4\r\x03") + [(8, 0, 0)], "", "", False),
        "stop_tir": (prefixe + touches("\x03") + [(8, 0, 0)], OPTIONS, CODE),
        "stop_puis_partie": (prefixe + tir(2, 2) + [(90, 0, 0)] + touches("\x03") + [(12, 0, 0)] + touches("\r") + rejoue
                             + tir(0, 0), OPTIONS, CODE),
        "titre_feu": (feu, "", "", False),
        "gagne": (gagne, OPTIONS, CODE),
        "gagne_19": (prefixe + tir(2, 2) + [(90, 0, 0)] + tir(3, 3) + [(90, 0, 0)] + gagne[len(prefixe):],
                     OPTIONS, CODE),
        "gagne_100": (gagne, OPTIONS, CODE_CENT),
        "gagne_vue": (gagne + touches(" ") + [(8, 0, 0)], OPTIONS, CODE),
        "gagne_vue_deux_fois": (gagne + touches(" ") + [(8, 0, 0)] + touches(" ") + [(8, 0, 0)], OPTIONS, CODE),
        "rejoue_placement": (gagne + touches("\r") + [(12, 0, 0)], OPTIONS, CODE),
        "rejoue_feu": (gagne + feu, OPTIONS, CODE),
        "rejoue_tir": (gagne + touches("\r") + rejoue + tir(0, 0), OPTIONS, CODE),
        "rejoue_gagne": (gagne + touches("\r") + [(12, 0, 0)] + gagne, OPTIONS, CODE),
        "perdu": (perdu, imposee, CODE_DEFAITE),
        "perdu_rejoue": (perdu + feu, imposee, CODE_DEFAITE),
    }
    with ThreadPoolExecutor(5) as pool:
        jeux = {n: pool.submit(joue, e[0], n, sortie, *e[1:]) for n, e in essais.items()}
        jeux = {n: f.result() for n, f in jeux.items()}

    for nom in ("titre", "titre_autres_touches", "menu_retour", "stop_placement", "stop_tir"):
        _, e, c, _ = jeux[nom]
        note(f"{nom} : textes", (ligne(e, 15).strip(), ligne(e, 24).strip()) ==
             ("F1  AIDE", "HAUT/W, BAS/S : CHOISIR  RET, FEU : OK")
             and ligne(e, 16) == "" and ligne(e, 17).strip() == "F2  RECORDS"
             and ligne(e, 19) == "    > F3  VOUS CONTRE L'ORDINATEUR"
             and ligne(e, 21).strip() == "F5  DEUX JOUEURS EN RESEAU"
             and bytes(e[23 * 40 + 6:23 * 40 + 27]) == code_ecran("F7  LANGUE : FRANÇAIS"))
        note(f"{nom} : viseur caché", viseur(jeux[nom][3]) is None)
        note(f"{nom} : lettres du titre", all(v == 32 for n in (0, 1, 5, 9, 10, 11) for v in e[n * 40:n * 40 + 40])
             and all(ligne(e, n).strip() and couleurs_texte(e, c, n) == {7} for n in (2, 3, 4, 6, 7, 8)))
        note(f"{nom} : bateaux", bytes(e[12 * 40 + 3:12 * 40 + 12]) == bytes((71, 72, 72, 76, 72, 72, 72, 72, 70))
             and [k for k in range(40) if e[12 * 40 + k] != 32] == [*range(3, 12), *range(15, 22), *range(25, 30), *range(33, 36)]
             and couleurs_texte(e, c, 12) == {15})

    e = jeux["titre_bas"][1]
    note("titre_bas : seconde entrée", (ligne(e, 19).strip(), ligne(e, 21).strip()) ==
         ("F3  VOUS CONTRE L'ORDINATEUR", "> F5  DEUX JOUEURS EN RESEAU"))
    note("titre_fin : dernière entrée", ligne(jeux["titre_fin"][1], 23).startswith("    > F7  LANGUE :"))
    note("titre_zs : W et S", ligne(jeux["titre_zs"][1], 19).startswith("    > F3"), ligne(jeux["titre_zs"][1], 19))
    e = jeux["f1"][1]
    note("f1 : page d'aide", (ligne(e, 1).strip(), ligne(e, 24)) == ("CLAVIER", "RETURN : RETOUR AU TITRE"))
    note("f1_retour : titre", ligne(jeux["f1_retour"][1], 19).startswith("    > F3"))
    for nom in ("f1_f5", "f5"):
        note(f"{nom} : menu réseau", ligne(jeux[nom][1], 2).strip() == "DEUX JOUEURS EN RESEAU"
             and ligne(jeux[nom][1], 6).startswith("   > JOUER"))
    note("f7 : anglais", ligne(jeux["f7"][1], 19).strip() == "> F3  YOU VS THE COMPUTER", ligne(jeux["f7"][1], 19))
    e = jeux["menu_reseau"][1]
    note("menu_reseau : textes", ligne(e, 6) == "   > JOUER AVEC UN JOUEUR AU HASARD"
         and ligne(e, 12) == "     NOM :  JOUEUR" and ligne(e, 14) == "     SERV : 192.168.1.20:6464", ligne(e, 14))
    for nom, titre, joueur in (("langue_menu", "DOS JUGADORES EN RED", "NICK:  JUGADOR"),
                               ("langue_it", "DUE GIOCATORI IN RETE", "NOME:  MARINAIO"),
                               ("langue_nom", "DOIS JOGADORES EM REDE", "NOME:  NICO")):
        e = jeux[nom][1]
        note(f"{nom} : menu réseau traduit", (ligne(e, 2).strip(), ligne(e, 12).strip()) == (titre, joueur),
             f"{ligne(e, 2).strip()}, {ligne(e, 12).strip()}")
    e = jeux["menu_saisie"][1]
    note("menu_saisie : nom sans point", ligne(e, 12) == "   > NOM :  NICO9" and e[12 * 40 + 17] == 160, ligne(e, 12))

    def placement(nom):
        v, e, c, t = jeux[nom]
        ae, ac = ecran_attendu([], ((0, 0, 0), 7))
        note(f"{nom} : viseur caché", viseur(t) is None)
        note(f"{nom} : écran de placement neuf", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
        note(f"{nom} : message", message(e) == PLACEMENT, message(e))
        note(f"{nom} : flotte du joueur vide", v[:100] == bytes(100) and v[0x270] == 0)

    for nom in ("titre_feu", "f3", "f3_placement", "rejoue_placement", "rejoue_feu", "perdu_rejoue"):
        placement(nom)

    def fin(nom, titre, camp):
        v, e, c, t = jeux[nom]
        note(f"{nom} : viseur caché", viseur(t) is None)
        note(f"{nom} : son", v[0x278] == (5 if titre.startswith("GAGNE") else 6))
        flotte, tirs = (FLOTTE, v[300:400]) if camp else (bateaux(v, 0), v[200:300])
        ae, ac = vue_flotte(flotte, tirs)
        note(f"{nom} : titre", ligne(e, 1).strip() == titre and couleurs_texte(e, c, 1) == {6}, ligne(e, 1).strip())
        vue = "FLOTTE DE L'ORDINATEUR" if camp else "VOTRE FLOTTE"
        note(f"{nom} : vue", ligne(e, 0).strip() == vue and couleurs_texte(e, c, 0) == {1}, ligne(e, 0).strip())
        note(f"{nom} : plateau", e[80:960] == ae[80:] and bytes(k & 15 for k in c[80:960]) == ac[80:])
        note(f"{nom} : message", message(e) == FIN, message(e))

    fin("gagne", "GAGNE ! TIRS : 17", 1)
    fin("gagne_19", "GAGNE ! TIRS : 19", 1)
    fin("gagne_100", "GAGNE ! TIRS : 100", 1)
    fin("gagne_vue", "GAGNE ! TIRS : 17", 0)
    fin("gagne_vue_deux_fois", "GAGNE ! TIRS : 17", 1)
    fin("rejoue_gagne", "GAGNE ! TIRS : 17", 1)
    v = jeux["perdu"][0]
    fin("perdu", f"PERDU ! TIRS RECUS : {100 - v[200:300].count(0)}", 1)
    note("perdu : 17 touches", v[200:300].count(2) == 17 and v[0x25F] == 17)

    v = jeux["stop_puis_partie"][0]
    note("stop_puis_partie : partie neuve", v[300:400] == attendu([(0, 0)])[0] and v[0x25F] == 16)
    v, e, c, _ = jeux["rejoue_tir"]
    grille, reste, ae, ac = attendu([(0, 0)])
    note("rejoue_tir : viseur", viseur(jeux["rejoue_tir"][3]) == (0, 0))
    note("rejoue_tir : tirs de la partie précédente effacés", v[300:400] == grille and v[200:300] == bytes(100))
    note("rejoue_tir : compteurs neufs", list(v[0x255:0x25A]) == reste and v[0x25F] == 16 and v[0x25A] == 17)
    note("rejoue_tir : mémoire de l'ordinateur vide", v[0x300:0x390] == bytes(144) and v[0x26B] == 0)
    note("rejoue_tir : écran", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
    note("rejoue_tir : flotte du joueur valide", flotte_valide(v[:100]))
    return 0 if ok_global else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
