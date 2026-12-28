"""Teste l'étape 3 dans VICE : tir du joueur, touché, coulé, « recommence », vues.

Usage : verifie_tir.py [dossier des captures]
La flotte de l'ordinateur est imposée et il passe son tour. Celle du joueur est tirée au hasard.
"""
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from verifie_placement import (BAS, DROITE, FEU, HAUT, TAILLES, bateaux, ecran_attendu,
                               grille_attendue, joue, message, touches, viseur)

FLOTTE = [(0, 0, 0), (9, 0, 1), (2, 5, 0), (5, 6, 1), (0, 9, 0)]
OPTIONS = "TEST_FLOTTE = 1\nORDI_PASSE = 1"
CODE = f"""
test_flotte:
    lda #CAMP_ORDI
    jsr ouvre_camp
test_bateau:
    ldx num
    lda test_x,x
    sta pos_x
    lda test_y,x
    sta pos_y
    lda test_dir,x
    sta dir
    jsr pose_bateau
    lda num
    cmp #NB_BATEAUX
    bne test_bateau
    lda #4                  ; remet le viseur au centre
    sta pos_x
    sta pos_y
    rts
test_x:
    !byte {",".join(str(b[0]) for b in FLOTTE)}
test_y:
    !byte {",".join(str(b[1]) for b in FLOTTE)}
test_dir:
    !byte {",".join(str(b[2]) for b in FLOTTE)}
"""
INVITE = "A VOUS   RET=TIRER   ESP=MA FLOTTE"
CASES = [[(x + k * (1 - v), y + k * v) for k in range(n)] for (x, y, v), n in zip(FLOTTE, TAILLES)]


def tir(x, y):
    # Lettres avec SHIFT : A et D seuls déplacent le viseur.
    # Laisse 6 trames de plus après RETURN, car le plateau est redessiné.
    return touches(f"{chr(193 + y)}{(x + 1) % 10}\r") + [(8, 0, 0)]


def attendu(tirs):
    """Modèle du jeu : tirs reçus, cases restantes et écran."""
    grille = bytearray(100)
    for x, y in tirs:
        grille[y * 10 + x] = 2 if any((x, y) in c for c in CASES) else 1
    reste = [sum((x, y) not in tirs for x, y in c) for c in CASES]
    e, c = map(bytearray, ecran_attendu([]))
    for (x, y) in tirs:
        k = (4 + 2 * y) * 40 + 3 + 2 * x
        e[k], c[k] = (106, 7) if grille[y * 10 + x] == 2 else (111, 3)
    for i, b in enumerate(FLOTTE):
        if reste[i] == 0:                   # bateau coulé : dessiné entier, en jaune
            be, bc = ecran_attendu(FLOTTE[:i + 1])
            ve, _ = ecran_attendu(FLOTTE[:i])
            for k in range(960):
                if be[k] != ve[k]:
                    e[k], c[k] = be[k], 7
    return bytes(grille), reste, bytes(e), bytes(c)


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    ok_global = True

    def note(nom, ok, detail=""):
        nonlocal ok_global
        ok_global &= ok
        print("OK   " if ok else "ECHEC", nom, detail)

    toutes = [c for bateau in CASES for c in bateau]
    pause = [(100, 0, 0)]
    # nom : saisie, tirs attendus, viseur, message, tours passés à l'ordinateur
    essais = {
        "eau_msg": (tir(2, 2), [(2, 2)], None, "A L'EAU ! L'ORDINATEUR JOUE", 0),
        "eau": (tir(2, 2) + pause, [(2, 2)], (2, 2), INVITE, 1),
        "touche": (tir(0, 0), [(0, 0)], (0, 0), "TOUCHE ! VOUS REJOUEZ", 0),
        "deja_touche": (tir(0, 0) + touches("\r"), [(0, 0)], (0, 0), "CASE DEJA JOUEE", 0),
        "deja_eau": (tir(2, 2) + pause + touches("\r"), [(2, 2)], (2, 2), "CASE DEJA JOUEE", 1),
        "coule": (tir(0, 9) + tir(1, 9), CASES[4], (1, 9), "TORPILLEUR COULE ! VOUS REJOUEZ", 0),
        "melange": (tir(2, 5) + tir(3, 5) + tir(4, 5) + tir(5, 7) + tir(9, 9) + pause + tir(9, 3),
                    CASES[2] + [(5, 7), (9, 9), (9, 3)], (9, 3), "TOUCHE ! VOUS REJOUEZ", 1),
        "vue_retour": (tir(0, 0) + touches("  "), [(0, 0)], (0, 0), INVITE, 0),
        "joystick": ([(4, DROITE, 0), (4, 0, 0), (4, BAS, 0), (4, 0, 0), (4, BAS, 0), (4, 0, 0),
                      (4, FEU, 0), (20, 0, 0)], [(5, 6)], (5, 6), "TOUCHE ! VOUS REJOUEZ", 0),
        "wasd": (touches("DDASSSW\r") + [(12, 0, 0)], [(5, 6)], (5, 6), "TOUCHE ! VOUS REJOUEZ", 0),
        "bord": ([(150, DROITE, 0), (4, 0, 0), (150, BAS, 0), (4, 0, 0)], [], (9, 9), INVITE, 0),
        "seize": (sum((tir(*c) for c in toutes[:16]), []), toutes[:16], toutes[15],
                  "TOUCHE ! VOUS REJOUEZ", 0),
    }
    vues = {
        "vue_clavier": touches(" "),
        "vue_joystick": [(4, FEU, 0), (40, FEU | HAUT, 0), (4, FEU, 0), (8, 0, 0)],
        "vue_sans_tir": touches(" \r"),
    }
    saisies = {n: e[0] for n, e in essais.items()} | vues
    with ThreadPoolExecutor(4) as pool:
        jeux = {n: pool.submit(joue, touches("R\r") + [(8, 0, 0)] + s, n, sortie, OPTIONS, CODE)
                for n, s in saisies.items()}
        jeux = {n: f.result() for n, f in jeux.items()}

    sons = {"eau_msg": 2, "touche": 3, "deja_touche": 1, "deja_eau": 1, "coule": 4, "melange": 3, "joystick": 3}
    for nom, son in sons.items():
        note(f"{nom} : son", jeux[nom][0][0x278] == son)
    for nom, (_, tirs, vise, texte, tours) in essais.items():
        v, e, c, t = jeux[nom]
        grille, reste, ae, ac = attendu(tirs)
        note(f"{nom} : viseur", viseur(t) == vise, str(viseur(t)))
        note(f"{nom} : tirs", v[300:400] == grille and v[200:300] == bytes(100))
        note(f"{nom} : cases restantes", list(v[0x255:0x25A]) == reste and v[0x25F] == sum(reste)
             and list(v[0x250:0x255]) == TAILLES and v[0x25A] == 17, f"{v[0x25F]}")
        note(f"{nom} : écran", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
        note(f"{nom} : message", message(e) == texte, message(e))
        note(f"{nom} : tours de l'ordinateur", t[0] == tours, str(t[0]))
        note(f"{nom} : flotte adverse intacte", v[100:200] == grille_attendue(FLOTTE))
    for nom in vues:
        v, e, c, t = jeux[nom]
        ae, ac = ecran_attendu(bateaux(v, 0))
        note(f"{nom} : viseur caché", viseur(t) is None)
        note(f"{nom} : écran", e[:960] == ae and bytes(k & 15 for k in c[:960]) == ac)
        note(f"{nom} : message", message(e) == "MA FLOTTE   ESP=RETOUR AUX TIRS", message(e))
        note(f"{nom} : aucun tir", v[200:400] == bytes(200))
    return 0 if ok_global else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
