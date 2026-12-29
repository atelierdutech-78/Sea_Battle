"""Fait jouer la version Amiga toute seule dans FS-UAE, puis contrôle les règles et photographie les écrans.

Usage : verifie_jeu.py [DOSSIER]
DOSSIER reçoit les photos en PNG. Chaque contrôle affiche OK ou ECHEC.
"""
import struct
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from assemble import executable
from construit import GENERE, RACINE, assemble, genere
from fsuae import options, trouve_fsuae
from genere_graphismes import png

TAILLES = [5, 4, 3, 3, 2]
ECRAN, COP, SPRITE = 51200, 5000, 88
PHOTO = ECRAN + COP + 3 * SPRITE + 4
HAUT, BAS, DROITE, GAUCHE, RET, ESPACE, ESC, F1, F4, F5 = 0x4C, 0x4D, 0x4E, 0x4F, 0x44, 0x40, 0x45, 0x50, 0x53, 0x54
A, B, C, D, E, J, R, SHIFT = 0x20, 0x35, 0x33, 0x22, 0x12, 0x26, 0x13, 0x80
PHOTO_ICI, FIN = 0xF1, 0xFF


def attend(n):
    return [0xF0, n]


def souris(x, y):
    return [0xF2, x >> 8, x & 255, y]


def photo_dans(n):
    return [0xF5, n]


# Flotte de l'ordinateur pendant l'essai : A1 à A5, C1 à F1, C3 à C5, E5 à G5, J9 et J10.
def tir(ligne, colonne):
    return [ligne | (SHIFT if ligne in (A, D) else 0), 10 if colonne == 10 else colonne, RET]


SCENARIO = [
    ("langue", [BAS, PHOTO_ICI, HAUT, HAUT, BAS, RET]),
    ("titre", [*attend(20), PHOTO_ICI]),
    ("reglages", [F5, RET, PHOTO_ICI, BAS, RET, BAS, RET, BAS, RET, *attend(20), PHOTO_ICI, RET, HAUT, RET, HAUT, RET, HAUT, RET, ESC]),
    ("aide", [F1, PHOTO_ICI, RET]),
    ("placement", [0x51, BAS, DROITE, PHOTO_ICI]),
    ("placement_refus", [RET, HAUT, PHOTO_ICI]),
    ("placement_pret", [BAS, BAS, RET, ESPACE, SHIFT | A, 9, RET, J, 1, ESPACE, RET, C, 8, RET, E, 5, RET, PHOTO_ICI, RET]),
    ("viseur", [PHOTO_ICI]),
    ("reglages_jeu", [F5, PHOTO_ICI, ESC, PHOTO_ICI]),
    ("explosion", [*photo_dans(38), *tir(A, 1)]),
    ("touche", [PHOTO_ICI]),
    ("souris", [*souris(26 + 19 * 8, 36 + 19 * 9), PHOTO_ICI, 0xF3]),
    ("compteurs", [0xF6, 256 - 40, 256 - 76, PHOTO_ICI]),    # deux cases à gauche, quatre cases plus haut
    ("coule", [*tir(J, 10), PHOTO_ICI]),
    ("ma_flotte", [0xF4, PHOTO_ICI, 0xF4]),
    ("deja", [*tir(J, 10), PHOTO_ICI]),
    ("gerbe", [*photo_dans(20), *tir(B, 7)]),
    ("tour_suivant", [PHOTO_ICI, ESPACE, PHOTO_ICI, ESPACE]),
    ("gagne", [k for l, c in [(A, 2), (A, 3), (A, 4), (A, 5), (C, 1), (D, 1), (E, 1), (0x23, 1), (C, 3), (C, 4), (C, 5), (E, 5),
                              (0x23, 5), (0x24, 5)] for k in tir(l, c)] + [*attend(90), PHOTO_ICI, ESPACE, PHOTO_ICI]),
    ("retour", [ESC, *attend(20), PHOTO_ICI, ESC]),
]


def programme_essai(commandes):
    (GENERE / "essai.bin").write_bytes(bytes(commandes))
    return executable(assemble(RACINE / "bataille_navale.asm", "TEST"))


def lance(programme, modele="A1200", delai=50, plus=("--warp_mode=1",), disque_dur=None):
    """Lance le programme dans FS-UAE. plus : autres options. Rend (contenu de essai.out, le jeu a rendu la main).
    disque_dur : fichiers à mettre sur le disque dur ; reçoit BN-RECORDS à la fin."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        dossier = Path(t) / "disque"
        (dossier / "s").mkdir(parents=True)
        (dossier / "s/startup-sequence").write_text("SeaBattle\necho fini >SYS:fini\n", newline="\n")
        (dossier / "SeaBattle").write_bytes(programme)
        for nom, contenu in (disque_dur or {}).items():
            (dossier / nom).write_bytes(contenu)
        p = subprocess.Popen([trouve_fsuae(), *options(modele), f"--base_dir={t}/base", f"--hard_drive_0={dossier}",
                              "--fast_memory=8192", "--volume=0", "--automatic_input_grab=0", *plus],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            fin = time.time() + delai
            while not (dossier / "fini").exists() and time.time() < fin and p.poll() is None:
                time.sleep(.2)
            sortie = dossier / "essai.out"
            if disque_dur is not None and (dossier / "BN-RECORDS").is_file():
                disque_dur["BN-RECORDS"] = (dossier / "BN-RECORDS").read_bytes()
            return sortie.read_bytes() if sortie.is_file() else b"", (dossier / "fini").exists()
        finally:
            p.kill()
            p.wait()


echecs = 0


def controle(nom, bon, detail=""):
    global echecs
    echecs += not bon
    print(f"{'OK   ' if bon else 'ECHEC'} {nom} {detail}")


def developpe(photo):
    """Refait l'image comme le feraient le copper, les plans et les sprites. Rend des couleurs de 12 bits."""
    ecran, cop, sprites = photo[:ECRAN], photo[ECRAN:ECRAN + COP], photo[ECRAN + COP:]
    reg, i, lignes = {}, 0, []

    def avance(jusqua):
        while len(lignes) < jusqua:
            y = len(lignes)
            pal, l = [reg.get(0x180 + 2 * c, 0) for c in range(32)], []
            retard = reg.get(0x102, 0) & 15
            rangee = [int.from_bytes(ecran[y * 200 + p * 40:y * 200 + p * 40 + 40], "big") >> retard for p in range(5)]
            for x in range(320):
                l.append(pal[sum((rangee[p] >> (319 - x) & 1) << p for p in range(5))])
            for n, base in ((2, 20), (1, 20), (0, 16)):
                s = struct.unpack(">44H", sprites[n * SPRITE:n * SPRITE + SPRITE])
                y0, y1 = s[0] >> 8 | (s[1] & 4) << 6, s[1] >> 8 | (s[1] & 2) << 7
                x0 = ((s[0] & 255) << 1 | s[1] & 1) - 128
                k = y + 44 - y0
                if 0 <= k < y1 - y0 and 2 * k + 3 < 44:
                    for b in range(16):
                        c = (s[2 + 2 * k] >> (15 - b) & 1) | (s[3 + 2 * k] >> (15 - b) & 1) << 1
                        if c and 0 <= x0 + b < 320:
                            l[x0 + b] = pal[base + c]
            lignes.append(l)
    passe = 0
    while i < COP:
        a, b = struct.unpack_from(">2H", cop, i)
        i += 4
        if a & 1:
            if a == 0xFFFF:
                break
            if a == 0xFFDF:
                passe = 256
                continue
            avance((a >> 8) + passe - 44)
        else:
            reg[a] = b
    avance(256)
    return lignes


def verifie_regles(s):
    controle("taille du résultat", len(s) == 1000 * 100 + 400 * 200, str(len(s)))

    def flotte_juste(g):
        for n, t in enumerate(TAILLES, 1):
            c = [i for i in range(100) if g[i] == n]
            if len(c) != t:
                return False
            ligne = len({i // 10 for i in c}) == 1 and c[-1] - c[0] == t - 1
            colonne = len({i % 10 for i in c}) == 1 and c[-1] - c[0] == 10 * (t - 1)
            if not (ligne or colonne):
                return False
        return sum(map(bool, g)) == 17
    flottes = [s[i:i + 100] for i in range(0, 100000, 100)]
    controle("1000 flottes au hasard, toutes justes", all(map(flotte_juste, flottes)))
    controle("flottes différentes", len(set(flottes)) == 1000)
    occupe = [sum(f[i] > 0 for f in flottes) for i in range(100)]
    controle("toutes les cases servent", min(occupe) > 40, f"de {min(occupe)} à {max(occupe)} fois")
    coups, juste = [], True
    for p in range(100000, len(s), 200):
        g, ordre = s[p:p + 100], s[p + 100:p + 200]
        tirs = sorted(o for o in ordre if o)
        juste &= flotte_juste(g) and tirs == list(range(1, len(tirs) + 1))
        juste &= all(ordre[i] for i in range(100) if g[i]) and max((o, i) for i, o in enumerate(ordre) if g[i])[0] == len(tirs)
        coups.append(len(tirs))
    controle("400 parties : jamais deux tirs sur une case, fin au 17e coup au but", juste)
    controle("l'ordinateur joue bien", 35 < sum(coups) / len(coups) < 60, f"{sum(coups) / len(coups):.1f} tirs en moyenne, de {min(coups)} à {max(coups)}")


def scenario(etapes=SCENARIO):
    """Rend les noms des photos et toutes les commandes."""
    noms, commandes = [], []
    for nom, c in etapes:
        k, n = 0, 0
        while k < len(c):
            if c[k] in (0xF1, 0xF5):
                n += 1
                noms.append(nom if n == 1 else f"{nom}_{n}")
            k += {0xF0: 2, 0xF2: 4, 0xF5: 2, 0xF6: 3, 0xF7: 2}.get(c[k], 1)
        commandes += c
    return noms, commandes + [FIN]


def verifie_ecrans(s, noms, dossier):
    controle("toutes les photos sont là", len(s) == PHOTO * len(noms), f"{len(s) / PHOTO:g} sur {len(noms)}")
    if len(s) < PHOTO * len(noms):
        return

    def lit(nom):
        n = noms.index(nom)
        p = s[n * PHOTO:n * PHOTO + PHOTO]
        x, y = p[ECRAN + COP + 1], p[ECRAN + COP]
        vx, vy = p[ECRAN + COP + SPRITE + 1], p[ECRAN + COP + SPRITE]
        return 2 * x - 128, y - 44, (2 * vx - 128 - 16) // 19, (vy - 44 - 26) // 19, int.from_bytes(p[-4:], "big") >> 7
    controle("musique du titre : quatre voies jouent", lit("titre")[4] == 15, f"{lit('titre')[4]:04b}")
    controle("musique coupée dans les réglages", lit("reglages_2")[4] == 0, f"{lit('reglages_2')[4]:04b}")
    controle("effet du tir : deux voies jouent", lit("explosion")[4] & 3 == 3, f"{lit('explosion')[4]:04b}")
    controle("fanfare : trois voies jouent", lit("gagne")[4] & 7 == 7, f"{lit('gagne')[4]:04b}")
    controle("le viseur suit la souris", lit("souris")[2:4] == (8, 9), str(lit("souris")[:4]))
    controle("les compteurs de la souris déplacent le pointeur", lit("compteurs")[2:4] == (6, 5), str(lit("compteurs")[:4]))
    if dossier:
        dossier.mkdir(parents=True, exist_ok=True)
        for n, nom in enumerate(noms[:len(s) // PHOTO]):
            png(dossier / f"{n:02}_{nom}.png", developpe(s[n * PHOTO:n * PHOTO + PHOTO]), lambda c, y: c)
        print(f"Photos : {dossier}")


def main():
    genere()
    noms, commandes = scenario()
    programmes = [programme_essai([0xFE, 0xFF]), programme_essai(commandes)]
    with ThreadPoolExecutor() as fils:                      # les deux essais en même temps
        (regles, fin_1), (ecrans, fin_2) = fils.map(lance, programmes)
    controle("le jeu rend la main au système", fin_1 and fin_2)
    if regles:
        verifie_regles(regles)
    verifie_ecrans(ecrans, noms, Path(sys.argv[1]) if len(sys.argv) > 1 else None)
    raise SystemExit(1 if echecs or not regles else 0)


if __name__ == "__main__":
    main()
