"""Calcule les images de la version Amstrad. Aucun fichier d'image n'est lu.

Usage : genere_graphismes.py DOSSIER [APERCU.png]
Écrit graphismes.asm, cases.bin et titre.rle. Avec APERCU.png, montre aussi le résultat.
Tout est en mode 0 : 160 x 200, 16 encres, un point fait deux fois sa hauteur.
Les couleurs portent leur numéro du BASIC, de 0 à 26.
"""
import math
import random
import struct
import sys
import zlib
from pathlib import Path


MATERIEL = [20, 4, 21, 28, 24, 29, 12, 5, 13, 22, 6, 23, 30, 0, 31, 14, 7, 15, 18, 2, 19, 26, 25, 27, 10, 3, 11]
CASE_L, CASE_H = 8, 16                                      # points d'une case
MENU_Y = 134                                                # première ligne du menu du titre
TITRE_H = 130                                               # lignes de l'image du titre
# Encre de chaque stylo. Le stylo 0 est le fond de la page, transparent dans les cases.
JEU = [1, 24, 20, 26, 1, 2, 11, 13, 14, 3, 6, 15, 15, 24, 10, 0]
TITRE = [0, 24, 15, 26, 1, 2, 11, 13, 14, 3, 6, 25, 16, 4, 10, 0]
NOIR, GRIS, BLANC, BLEUTE = 15, 7, 3, 8
# Couleur du ciel du titre : lignes, encre. Le bas du ciel est à l'horizon.
CIEL = [(14, 0), (2, 1), (2, 0), (12, 1), (2, 4), (2, 1), (10, 4), (2, 7), (2, 4), (9, 7), (2, 6), (2, 7), (8, 6), (2, 15), (2, 6), (7, 15),
        (2, 24), (2, 15), (6, 24)]
HORIZON = sum(n for n, _ in CIEL)


def octets(points):
    """Deux points par octet, dans l'ordre de bits du mode 0."""
    s = bytearray()
    for g, d in zip(points[::2], points[1::2]):
        o = 0
        for p, decale in ((g, 1), (d, 0)):
            o |= ((p & 1) << 6 | (p >> 1 & 1) << 2 | (p >> 2 & 1) << 4 | (p >> 3 & 1)) << decale
        s.append(o)
    return bytes(s)


# --- Bateaux vus de dessus. u = longueur, v = largeur, en lignes d'écran, v = 0 au milieu. ---
def coque(u, v, long, demi, pointe, arriere):
    """Distance au bord : positive dedans."""
    large = demi
    if u > long - pointe:
        large = demi * math.sqrt(max(0, 1 - ((u - long + pointe) / pointe) ** 2))
    if u < arriere:
        large = demi * (.62 + .38 * u / arriere)
    return min(large - abs(v), u, long - u)


def rect(u, v, u0, u1, v0, v1):
    return u0 <= u < u1 and v0 <= v < v1


def porte_avions(u, v):
    b = coque(u, v, 76, 6.6, 9, 5)
    if b < 0:
        return 0
    if b < 1:
        return NOIR
    if rect(u, v, 34, 48, 3, 5.7):
        return BLANC if rect(u, v, 36, 46, 4, 5) else NOIR
    if abs(v + .5) < .6 and 6 < u < 70:
        return 1 if int(u) // 4 % 2 else GRIS
    if rect(u, v, 12, 20, 2, 5) or rect(u, v, 54, 62, -5, -2):
        return BLEUTE
    return BLANC if v < -4.4 else GRIS


def croiseur(u, v):
    b = coque(u, v, 60, 5.2, 20, 6)
    if b < 0:
        return 0
    if b < 1:
        return NOIR
    for centre in (12, 43):
        d = math.hypot(u - centre, v)
        if d < 2.6:
            return BLANC
        if d < 3.7 or (abs(v) < .9 and 0 < (u - centre) * (1 if centre > 30 else -1) < 8):
            return NOIR
    if rect(u, v, 20, 35, -3, 3):
        return NOIR if rect(u, v, 23, 26, -1.5, 1.5) else BLANC if v < 1 else GRIS
    return GRIS if v < 2 else BLEUTE


def sous_marin(u, v):
    b = min(3.9 * math.sqrt(max(0, 1 - ((u - 23) / 23) ** 2)) - abs(v) + .4, u, 46 - u)
    if rect(u, v, 2, 5, -4, 4):
        return NOIR
    if b < 0:
        return 0
    if b < .9:
        return NOIR
    if rect(u, v, 23, 32, -1.8, 1.8):
        return NOIR if rect(u, v, 26, 29, -1, 1) else BLANC
    return BLEUTE if v > -1.5 else GRIS


def torpilleur(u, v):
    b = coque(u, v, 30, 4.2, 13, 3)
    if b < 0:
        return 0
    if b < 1:
        return NOIR
    if rect(u, v, 10, 17, -2, 2):
        return BLANC
    if math.hypot(u - 21, v) < 2:
        return NOIR
    if rect(u, v, 3, 8, -1, 1):
        return 9
    return GRIS if v < 1 else BLEUTE


FORMES = [(porte_avions, 5), (croiseur, 4), (sous_marin, 3), (torpilleur, 2)]


def bateau(f, cases, vertical):
    """Cases du bateau, de gauche à droite ou de haut en bas."""
    marge = 2
    if vertical:                                            # la proue est en bas, comme elle est à droite
        return [[[f((k * 16 + y + .5) - marge, (x + .5) * 2 - 8) for x in range(CASE_L)] for y in range(CASE_H)] for k in range(cases)]
    return [[[f((k * CASE_L + x + .5) * 2 - marge, y + .5 - 8) for x in range(CASE_L)] for y in range(CASE_H)] for k in range(cases)]


def dessin(texte):
    """Une case en lettres : . transparent, puis chaque stylo en hexadécimal."""
    lignes = [l.strip() for l in texte.split()]
    vides = CASE_H - len(lignes)
    lignes = ["." * 8] * (vides // 2) + lignes + ["." * 8] * (vides - vides // 2)
    assert all(len(l) == 8 for l in lignes) and len(lignes) == CASE_H, texte
    return [[0 if c == "." else int(c, 16) for c in l] for l in lignes]


def mer():
    """La vague occupe les stylos 5 et 6 : leurs encres changent pendant l'animation."""
    c = [[4] * CASE_L for _ in range(CASE_H)]
    for y, x, s in ((3, 2, "5665"), (4, 1, "55"), (4, 5, "55"), (9, 4, "655"), (10, 2, "65"), (10, 7, "6"), (13, 1, "566"), (14, 4, "55")):
        for n, p in enumerate(s):
            c[y][(x + n)] = int(p)
    for y in range(CASE_H):
        c[y][0] = 14
    c[0] = [14] * CASE_L
    return c


GERBE = ["""...33... ..3..3.. ...33...""",
         """...3.... ..323... .32223.. ..323... .3...3..""",
         """...3.... .3.3.3.. ..323... 3.323.3. .32223.. ..323... .32223.. 3..2..3.""",
         """.3...3.. ...3.... 3..2..3. .3.3.3.. ........ .2.3.2.. 2.....2. .2.2.2..""",
         """3.....3. ........ .2...2.. 2..2..2. .2...2.. ..222..."""]
EXPLOSION = ["""...33... ..3113.. ...33...""",
             """...1.... ..131... .13331.. ..131... ...1....""",
             """.b..b... ..b11b.. .b1331b. b133331b .b1331b. ..b11b.. .b..b...""",
             """b...b..b ..abb... .ab11ba. ab1331ba .b1331b. ab1111ba .abbbba. b.a..a.b ...b....""",
             """..9..9.. 9.aaaa.. ..abbba. .aab1ba9 9ab11ba. .aabba9. 9.aaaa.. ..9..9.9""",
             """...9.... .9.f.9.. ..9aa9f. .f9ba9.. 9.9aa9.9 .f9999.. ..f.f9.. .9......"""]
FLAMME = """....d... ...d.... ...cd... ..dcd.d. ..dccd.. .dcddcd. .cddcdc. .cd1dcc. ..c11c.. .fcccff. ..ffff.."""
RATE = """..2222.. .2....2. 2..33..2 2.3..3.2 2.3..3.2 2..33..2 .2....2. ..2222.."""
VISEUR = "\n".join(["33....33", "3f....f3", "3......3", "3......3"] + ["........"] * 3 + ["...33...", "...33..."]
                   + ["........"] * 3 + ["3......3", "3......3", "3f....f3", "33....33"])


def cases():
    """Liste (nom, points) des cases, dans l'ordre du fichier."""
    s = [("MER", mer())]
    for vertical in (False, True):
        for f, n in FORMES:
            s += [(f"{'V' if vertical else 'H'}{n}" if not k else "", c) for k, c in enumerate(bateau(f, n, vertical))]
    s += [("RATE", dessin(RATE)), ("FLAMME", dessin(FLAMME)), ("GERBE", dessin(GERBE[0]))] + [("", dessin(g)) for g in GERBE[1:]]
    s += [("EXPLOSION", dessin(EXPLOSION[0]))]
    s += [("", dessin(e)) for e in EXPLOSION[1:]]
    return s + [("VISEUR", dessin(VISEUR))]


# --- Image du titre ---
def titre():
    h = random.Random(7)
    e = [[0] * 160 for _ in range(TITRE_H)]

    def boite(x0, y0, x1, y1, p):
        for y in range(max(0, y0), min(TITRE_H, y1)):
            for x in range(max(0, x0), min(160, x1)):
                e[y][x] = p
    for _ in range(26):                                     # étoiles
        e[h.randrange(0, 34)][h.randrange(160)] = h.choice((3, 7, 8))
    for y in range(HORIZON - 26, HORIZON):                  # soleil
        for x in range(160):
            if math.hypot((x - 118) * 2, y - HORIZON + 2) < 25:
                e[y][x] = 11 if (HORIZON - y) % 5 or y < HORIZON - 16 else 1
    for y in range(HORIZON, TITRE_H):                       # mer
        p = (y - HORIZON) / (TITRE_H - HORIZON)
        for x in range(160):
            v = math.sin(x / (2 + 5 * p) + 3 * math.sin(y * 1.7)) + h.uniform(-.7, .7)
            e[y][x] = 6 if v > 1.25 else 5 if v > .55 else 4
            if abs(x - 118) < 9 + 14 * p and v > .1 and y % 3:
                e[y][x] = 11 if v > .9 else 1 if v > .5 else 2
    # Cuirassé de profil, la proue à gauche. Flottaison en HORIZON + 12.
    f = HORIZON + 12
    for y in range(f - 13, f):
        t = (y - f + 13) / 13
        gauche, droite = round(8 + 9 * t), round(103 - 3 * t)
        for x in range(gauche, droite):
            haut = f - 13 + (4 if x > 40 else round(4 * (x - 8) / 32)) - 1
            if y >= haut:
                e[y][x] = 9 if y >= f - 2 else BLANC if y == haut else GRIS if y < f - 6 else BLEUTE
    for x in range(20, 98, 5):
        e[f - 5][x] = NOIR
    boite(46, f - 19, 80, f - 9, GRIS)
    boite(46, f - 19, 80, f - 18, BLANC)
    boite(50, f - 28, 62, f - 19, BLEUTE)
    boite(50, f - 28, 62, f - 27, BLANC)
    for x in range(51, 61, 2):
        boite(x, f - 25, x + 1, f - 23, 1)
    boite(53, f - 34, 59, f - 28, GRIS)
    boite(55, f - 44, 56, f - 34, NOIR)
    boite(52, f - 40, 59, f - 39, NOIR)
    boite(67, f - 29, 73, f - 19, GRIS)                     # cheminée
    boite(67, f - 29, 73, f - 26, 10)
    boite(76, f - 26, 77, f - 19, NOIR)
    for x, sens, y in ((36, -1, f - 11), (42, -1, f - 16), (88, 1, f - 11)):   # tourelles
        boite(x - 4, y - 4, x + 4, y + 2, GRIS)
        boite(x - 4, y - 4, x + 4, y - 3, BLANC)
        for n in range(10):
            xx = x + sens * (4 + n)
            for dy in (0, 1):
                e[y - 3 - n // 3 + dy][xx] = NOIR if dy else BLEUTE
    for n in range(30):                                     # fumée
        x, y, r = 71 + n * 1.7, f - 32 - 7 * math.sin(n / 11), 1.5 + n / 9
        for yy in range(int(y - r), int(y + r) + 1):
            for xx in range(int(x - r), int(x + r) + 1):
                if 0 <= xx < 160 and math.hypot(xx - x, (yy - y)) < r and h.random() < .8 - n / 45:
                    e[yy][xx] = 13 if h.random() < .6 else BLEUTE
    for x in range(12, 106):                                # écume
        for y in range(f - 1, f + 2):
            if h.random() < .62:
                e[y][x] = BLANC if h.random() < .6 else 6
    return e


# --- Rasters. Un évènement : ligne d'écran, stylo, encre ; ou ligne, None, mode. ---
INTERRUPTIONS = (-78, -26, 26, 78, 130, 182)                # ligne qui suit chaque interruption, avec R7 = 29


def rasters_titre():
    s, y = [], 0
    for n, encre in CIEL:
        s.append((y, 0, encre))
        y += n
    s += [(-2, None, 0), (HORIZON, 0, 0), (TITRE_H + 2, None, 1)]
    return s


# Pages coupées : les rangées 0 et 1, titre et sous-titre, sont montrées aux lignes -32 et -16, dans la bordure.
# La rangée 24, le message, est montrée à la ligne 200, après une rangée vide.
# Les tranches 1 et 5 règlent l'écran à ces lignes, pendant trois lignes. None = au début. Voir systeme.asm.
COUPES = {1: (None, -8, 17), 5: (189, 202, 210)}
FOND = 1                                                    # bleu de l'Amstrad, donné par la palette


def rasters_page():
    return []


def rasters_jeu():
    return [(27, None, 0), (189, None, 1)]


def tranches(nom, evenements, coupe=False):
    s, blocs = [], []
    evenements = sorted(evenements, key=lambda e: e[0])
    for k, y0 in enumerate(INTERRUPTIONS):
        fin = INTERRUPTIONS[k + 1] if k < 5 else 234
        reglages = COUPES.get(k, ()) if coupe else ()
        bloc, avant = ([0, 255], y0 + 4) if None in reglages else ([], y0 + 1)
        prevus = evenements + [(y, 0, FOND) for y in reglages if y is not None and y not in [e[0] for e in evenements]]
        # Une tranche ne change rien avant sa troisième ligne : l'évènement va alors à la tranche précédente.
        for y, stylo, v in [e for e in sorted(prevus, key=lambda e: e[0]) if y0 + 2 <= e[0] < fin + 2]:
            assert y > avant, (nom, y, avant)
            bloc += [y - avant, stylo if stylo is not None else 0x8C | v, MATERIEL[v] | 64 if stylo is not None else 0x8C | v]
            avant = y
            if y in reglages:
                bloc += [0, 255]
                avant += 3
        blocs.append(bloc)
        s.append(f"raster_{nom}_{k}: db " + ",".join(map(str, bloc + [0, 0])))
    return [f"    db {int(coupe)}", f"rasters_{nom}: dw " + ",".join(f"raster_{nom}_{k}" for k in range(6))] + s


def rle(donnees):
    """n < 128 : n + 1 octets à copier ; sinon l'octet suivant est répété n - 125 fois (3 à 129, 255 = fin)."""
    s, n, libres = bytearray(), 0, bytearray()

    def vide():
        while libres:
            s.append(len(libres[:128]) - 1)
            s.extend(libres[:128])
            del libres[:128]
    while n < len(donnees):
        m = n
        while m < len(donnees) and donnees[m] == donnees[n] and m - n < 129:
            m += 1
        if m - n >= 3:
            vide()
            s += bytes([m - n + 125, donnees[n]])
            n = m
        else:
            libres.append(donnees[n])
            n += 1
    vide()
    return bytes(s) + b"\xff"


# --- Petite police de 3 points sur 5, pour le tableau de bord ---
PETITE = {
    "A": "757 55", "B": "656 56", "C": "744 47", "D": "655 56", "E": "746 47", "F": "746 44", "G": "745 57", "H": "557 55", "I": "722 27",
    "J": "311 57", "K": "556 55", "L": "444 47", "M": "577 55", "N": "755 55", "O": "755 57", "P": "757 44", "Q": "755 71", "R": "756 55",
    "S": "747 17", "T": "722 22", "U": "555 57", "V": "555 52", "W": "555 75", "X": "552 55", "Y": "557 22", "Z": "712 47", "0": "755 57",
    "1": "262 27", "2": "717 47", "3": "717 17", "4": "557 11", "5": "746 16", "6": "747 57", "7": "711 22", "8": "757 57", "9": "757 17",
    " ": "000 00", "-": "007 00", "=": "070 70", "'": "220 00", ".": "000 02", ":": "020 20", "!": "222 02", "/": "112 44", "+": "027 20",
}


def petite(c):
    """Huit lignes de 3 bits : une ligne vide, puis sept lignes de lettre."""
    r = [int(x) for x in PETITE[c].replace(" ", "")]
    return [0, r[0], r[1], r[1], r[2], r[3], r[3], r[4]]


def png(nom, pixels):
    h, l = len(pixels), len(pixels[0])
    niveaux = (0, 128, 255)
    brut = b"".join(b"\0" + b"".join(bytes((niveaux[c // 3 % 3], niveaux[c // 9], niveaux[c % 3])) for c in r) for r in pixels)

    def bloc(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    Path(nom).write_bytes(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">2I5B", l, h, 8, 2, 0, 0, 0)) + bloc(b"IDAT", zlib.compress(brut)) + bloc(b"IEND", b""))


def apercu(nom, image, liste):
    lignes, y = [], 0
    for n, encre in CIEL + [(TITRE_H - HORIZON, 0)]:
        for _ in range(n):
            lignes.append([encre if not p else TITRE[p] for p in image[y] for _ in (0, 1)])
            y += 1
    fond = [[JEU[p] for p in r] for r in liste[0][1]]
    for debut in range(0, len(liste), 20):
        for r in range(CASE_H):
            ligne = [JEU[p] if p else fond[r][x] for _, c in liste[debut:debut + 20] for x, p in enumerate(c[r]) for _ in (0, 1)]
            lignes.append((ligne + [0] * 320)[:320])
    png(nom, [[p for p in r for _ in (0, 1, 2)] for r in lignes for _ in (0, 1, 2)])


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    dossier = Path(sys.argv[1])
    liste, image = cases(), titre()
    (dossier / "cases.bin").write_bytes(b"".join(octets(r) for _, c in liste for r in c))
    compresse = rle(b"".join(octets(r) for r in image))
    (dossier / "titre.rle").write_bytes(compresse)
    s = ["; Fichier produit par outils/genere_graphismes.py. Ne pas le modifier à la main.", "", f"TITRE_H equ {TITRE_H}", f"HORIZON equ {HORIZON}", f"MENU_TITRE_Y equ {MENU_Y}",
         "; Numéro de chaque case dans cases.bin"]
    s += [f"CASE_{nom} equ {n}" for n, (nom, _) in enumerate(liste) if nom]
    s += [f"NB_GERBE equ {len(GERBE)}", f"NB_EXPLOSION equ {len(EXPLOSION)}"]
    for nom, encres in (("jeu", JEU), ("titre", TITRE)):
        s.append(f"palette_{nom}: db " + ",".join(str(MATERIEL[c] | 64) for c in encres))
    s += ["; Changements d'encre et de mode pendant l'affichage. Une tranche commence à chaque interruption :",
          "; lignes à attendre, octet, octet. 0 = fin"]
    s += tranches("titre", rasters_titre()) + tranches("page", rasters_page(), True) + tranches("jeu", rasters_jeu(), True)
    s += ["; Petite police : code, puis huit lignes de 3 bits. 0 = fin", "petite_police:"]
    s += [f"    db {ord(c)}," + ",".join(map(str, petite(c))) for c in PETITE] + ["    db 0"]
    (dossier / "graphismes.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")
    print(f"images : {len(liste)} cases, titre {len(compresse)} octets")
    if len(sys.argv) > 2:
        apercu(sys.argv[2], image, liste)


if __name__ == "__main__":
    main()
