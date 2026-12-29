"""Dessine toutes les images de la version Amiga : décors, bateaux, explosions, logo, pointeurs.

Usage : genere_graphismes.py DOSSIER [APERCU]
Écrit dans DOSSIER les images compressées (ByteRun1, comme un fichier ILBM) et graphismes.asm.
APERCU reçoit en plus des fichiers PNG à regarder. Aucun fichier d'image n'est lu : tout est calculé.
"""
import math
import random
import struct
import sys
import zlib
from pathlib import Path

LARGEUR, HAUTEUR, PLANS = 320, 256, 5
CASE = 19                       # côté d'une case du plateau, en points
PLATEAU_X, PLATEAU_Y = 16, 26   # coin de la première case
HORIZON = 150                   # ligne de l'horizon de l'écran titre
VAGUES = 14                     # lignes du reflet, ondulées par le copper

# 32 couleurs de 12 bits. 0 et 28 changent à chaque ligne : le copper les écrit.
PALETTE = [
    0x013, 0xFFF, 0x001, 0x223, 0x446, 0x668, 0x99B, 0xDDE,  # fond, blanc, noir, acier
    0x149, 0x15A, 0x26B, 0x37C, 0x7CF, 0x3CE, 0x04A, 0x012,  # mer (cycle), écume, cyan, grille, ombre
    0x431, 0xD22, 0x111, 0xFCA, 0x700, 0xF42, 0xFFB, 0x410,  # brun, pointeur, rouge sombre, viseur
    0xF60, 0xFB0, 0xFE7, 0xA60, 0xCCC, 0x358, 0x58B, 0x135,  # feu, or, chrome, panneaux
]
NOIR, BLANC, ECUME, GRILLE, OMBRE = 2, 1, 12, 14, 15
PANNEAU, PANNEAU_CLAIR, PANNEAU_SOMBRE = 29, 30, 31
CHROME = 28
ACIER = [3, 4, 5, 6, 7]
RAMPES = {"n": ACIER, "o": [16, 27, 25, 26, 1], "r": [20, 20, 17, 24, 19], "c": [2, 18, 16, 3, 4]}
PALETTE_JEU = PALETTE[:8] + [0x026, 0x027, 0x037, 0x038] + PALETTE[12:14] + [0x25A] + PALETTE[15:]    # mer plus calme
PALETTE_TITRE = PALETTE[:8] + [0x149, 0x149, 0x15A, 0x15A] + PALETTE[12:]    # deux bleus seulement
BATEAUX = [("pa", 5), ("cr", 4), ("sm", 3), ("to", 2)]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


class Toile:
    """Dessin à 4 x 4 échantillons par point. Un échantillon : None, teinte de 0 à 1, ou 100 + couleur."""
    N = 4

    def __init__(self, l, h):
        self.l, self.h = l, h
        self.e = [[None] * (l * self.N) for _ in range(h * self.N)]

    def forme(self, dedans, v, boite):
        n = self.N
        x0, y0, x1, y1 = boite
        for j in range(max(0, int(y0 * n)), min(self.h * n, int(y1 * n) + 1)):
            y = (j + .5) / n
            for i in range(max(0, int(x0 * n)), min(self.l * n, int(x1 * n) + 1)):
                x = (i + .5) / n
                if dedans(x, y):
                    self.e[j][i] = v(x, y) if callable(v) else v

    def poly(self, pts, v):
        def dedans(x, y):
            r = False
            for (xa, ya), (xb, yb) in zip(pts, pts[1:] + pts[:1]):
                if (ya > y) != (yb > y) and x < (xb - xa) * (y - ya) / (yb - ya) + xa:
                    r = not r
            return r
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        self.forme(dedans, v, (min(xs), min(ys), max(xs), max(ys)))

    def rect(self, x0, y0, x1, y1, v):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], v)

    def disque(self, cx, cy, r, v, ry=None):
        ry = ry or r
        self.forme(lambda x, y: ((x - cx) / r) ** 2 + ((y - cy) / ry) ** 2 <= 1, v, (cx - r, cy - ry, cx + r, cy + ry))

    def trait(self, x0, y0, x1, y1, e, v):
        self.forme(lambda x, y: distance(x, y, x0, y0, x1, y1) <= e / 2, v,
                   (min(x0, x1) - e, min(y0, y1) - e, max(x0, x1) + e, max(y0, y1) + e))

    def points(self, rampe=ACIER, trame=.0):
        """Réduit à un numéro de couleur par point, ou None."""
        n, sortie = self.N, []
        for y in range(self.h):
            ligne = []
            for x in range(self.l):
                bloc = [e for r in self.e[y * n:y * n + n] for e in r[x * n:x * n + n] if e is not None]
                if len(bloc) * 2 < n * n:
                    ligne.append(None)
                    continue
                fixes = [e for e in bloc if e >= 100]
                if len(fixes) * 2 >= len(bloc):
                    ligne.append(max(set(fixes), key=fixes.count) - 100)
                    continue
                teintes = [e for e in bloc if e < 100]
                t = sum(teintes) / len(teintes) * len(rampe) + (BAYER[y & 3][x & 3] / 16 - .47) * trame
                ligne.append(rampe[max(0, min(len(rampe) - 1, int(t)))])
            sortie.append(ligne)
        return sortie


def distance(x, y, x0, y0, x1, y1):
    dx, dy = x1 - x0, y1 - y0
    k = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy or 1)))
    return math.hypot(x - x0 - k * dx, y - y0 - k * dy)


# ---------------------------------------------
# Bateaux vus du dessus, proue à gauche. u = côté d'une case.
# ---------------------------------------------
def coque(t, x0, x1, cy, b, proue, poupe, v):
    pts = []
    for k in range(9):
        pts.append((x0 + proue * k / 8, cy - b * math.sin(math.pi / 2 * k / 8) ** .8))
    for k in range(5):
        pts.append((x1 - poupe + poupe * k / 4, cy - b * (1 - .55 * (k / 4) ** 2)))
    t.poly(pts + [(x, 2 * cy - y) for x, y in reversed(pts)], v)


def tourelle(t, x, cy, u, sens, r=.15):
    t.disque(x + .03 * u, cy + .06 * u, r * u * 1.1, .12)
    for d in (-.055, .055):
        t.trait(x, cy + d * u, x + sens * .36 * u, cy + d * u, .055 * u, .12)
    t.disque(x, cy, r * u, .75)
    t.rect(x - r * u * .5, cy - r * u * .55, x + r * u * .4, cy + r * u * .1, .97)


def bloc(t, x0, y0, x1, y1, u, v):
    t.rect(x0 + .06 * u, y0 + .08 * u, x1 + .09 * u, y1 + .1 * u, .08)
    t.rect(x0, y0, x1, y1, v)
    t.rect(x0, y0, x1, y0 + .07 * u, min(.99, v + .3))


def avion(t, x, y, u):
    t.trait(x - .13 * u, y, x + .13 * u, y, .08 * u, .95)
    t.trait(x - .02 * u, y - .13 * u, x - .02 * u, y + .13 * u, .07 * u, .95)


def bateau_dessus(cle, cases, u):
    l, c = round(cases * u), u / 2
    t = Toile(l, u)
    a, z = .07 * u, l - .07 * u
    if cle == "pa":
        for ecart, v in ((0, .1), (.05, .8), (.1, .32)):
            t.poly([(a + ecart * u, c - .22 * u), (a + (.5 + ecart) * u, c - (.42 - ecart) * u), (z - ecart * u, c - (.42 - ecart) * u),
                    (z - ecart * u, c + (.36 - ecart) * u), (a + (.8 + ecart) * u, c + (.42 - ecart) * u), (a + ecart * u, c + .2 * u)], v)
        for k in range(int(cases * 2.2)):
            t.rect(a + (.35 + k * .42) * u, c - .06 * u, a + (.58 + k * .42) * u, c + .01 * u, .99)
        t.trait(a + .5 * u, c - .3 * u, z - .2 * u, c - .3 * u, .05 * u, .62)
        for x in (1.05, 3.6):
            t.rect(x * u, c - .26 * u, (x + .42) * u, c - .1 * u, .5)
        bloc(t, 2.05 * u, c + .12 * u, 2.85 * u, c + .34 * u, u, .68)
        t.disque(2.55 * u, c + .22 * u, .08 * u, .1)
        t.disque(2.25 * u, c + .22 * u, .06 * u, .99)
        for x, y in ((3.2, .2), (3.55, .24), (3.9, .2), (4.3, -.2), (4.6, .2), (1.35, .22)):
            avion(t, x * u, c + y * u, u)
    elif cle == "sm":
        for ecart, v in ((0, .1), (.06, .42)):
            coque(t, a + ecart * u, z - (.12 + ecart) * u, c, (.25 - ecart) * u, .8 * u, 1.3 * u, v)
        t.trait(a + .5 * u, c - .1 * u, z - .8 * u, c - .1 * u, .07 * u, .85)
        t.trait(z - .28 * u, c - .28 * u, z - .28 * u, c + .28 * u, .1 * u, .5)
        t.trait(z - .4 * u, c, z - .05 * u, c, .08 * u, .3)
        t.disque(1.34 * u, c + .05 * u, .34 * u, .1, .17 * u)
        t.disque(1.3 * u, c, .32 * u, .72, .14 * u)
        t.disque(1.22 * u, c - .02 * u, .1 * u, .99, .06 * u)
        t.disque(.55 * u, c, .06 * u, .15)
    else:
        b = .37 if cle == "cr" else .32
        for ecart, v in ((0, .1), (.05, .82), (.11, .5)):
            coque(t, a + ecart * 2 * u, z - ecart * u, c, (b - ecart) * u, (1.2 if cle == "cr" else .9) * u, .35 * u, v)
        if cle == "cr":
            tourelle(t, .82 * u, c, u, -1)
            tourelle(t, 1.24 * u, c, u, -1)
            bloc(t, 1.5 * u, c - .2 * u, 2.05 * u, c + .18 * u, u, .7)
            bloc(t, 1.6 * u, c - .11 * u, 1.85 * u, c + .09 * u, u, .92)
            t.disque(2.24 * u, c, .13 * u, .8)
            t.disque(2.24 * u, c, .08 * u, .03)
            bloc(t, 2.45 * u, c - .15 * u, 2.8 * u, c + .13 * u, u, .7)
            for y in (-.24, .22):
                t.disque(2.3 * u, c + y * u, .05 * u, .95)
                t.disque(1.4 * u, c + y * u, .04 * u, .95)
            tourelle(t, 3.15 * u, c, u, 1)
        else:
            tourelle(t, .62 * u, c, u, -1, .12)
            bloc(t, .82 * u, c - .14 * u, 1.12 * u, c + .12 * u, u, .85)
            t.disque(1.29 * u, c, .11 * u, .8)
            t.disque(1.29 * u, c, .06 * u, .03)
            tourelle(t, 1.55 * u, c, u, 1, .1)
    return t


def epave(points, cle):
    """Bateau coulé : coque noircie, trous et braises."""
    r = random.Random(cle)
    h, l = len(points), len(points[0])
    foyers = [((k + .5) * l / max(1, round(l / 15)) + r.uniform(-3, 3), h / 2 + r.uniform(-2, 2))
              for k in range(max(1, round(l / 15)))]
    for y in range(h):
        for x in range(l):
            if points[y][x] is None:
                continue
            d = min(math.hypot(x - a, (y - b) * 1.1) for a, b in foyers) + r.uniform(-1.3, 1.3)
            if d < 4.6:
                points[y][x] = 26 if d < .9 else 25 if d < 2 else 24 if d < 3.1 else 20
    return points


def transpose(points):
    return [list(l) for l in zip(*points)]


# ---------------------------------------------
# Impacts et animations
# ---------------------------------------------
def flamme():
    t = Toile(CASE, CASE)
    t.disque(9.5, 13.5, 6.3, 118, 3.3)
    for e, c, b in ((6, 120, 17), (4.6, 124, 16.6), (3.1, 125, 16), (1.6, 126, 15.4)):
        t.poly([(9.5 - e, b - e * .7), (9.5 - e * .75, b - e * 1.5), (9.5 - e * .55, b - e * 1.2), (9.2, b - e * 2.7),
                (9.5 + e * .35, b - e * 1.6), (9.5 + e * .7, b - e * 1.9), (9.5 + e, b - e * .8), (9.5 + e * .6, b), (9.5 - e * .6, b)], c)
    return t.points()


def rond():
    t = Toile(CASE, CASE)
    for rx, ry, c in ((7.6, 5.2, 112), (6.3, 4, None), (4.4, 2.9, 101), (3, 1.8, None), (1.4, 1, 112)):
        t.disque(9.5, 9.8, rx, c, ry)
    for x, y in ((9.5, 3.4), (4.4, 5.2), (14.6, 5.2)):
        t.disque(x, y, .9, 101)
    return t.points()


def bruit(r, n=8):
    g = [[r.random() for _ in range(n)] for _ in range(n)]

    def f(x, y):
        i, j = int(x // 1) % n, int(y // 1) % n
        a, b = x % 1, y % 1
        return ((g[j][i] * (1 - a) + g[j][(i + 1) % n] * a) * (1 - b)
                + (g[(j + 1) % n][i] * (1 - a) + g[(j + 1) % n][(i + 1) % n] * a) * b)
    return f


def explosion(k, nb):
    f = bruit(random.Random(7))
    t, p = k / (nb - 1), []
    rayon = 5 + 10.5 * min(1, t * 1.7) ** .6
    couleurs = [1, 26, 25, 24, 17, 20, 16, 18]
    for y in range(32):
        ligne = []
        for x in range(32):
            d = math.hypot(x - 15.5, y - 15.5 + 4 * t)
            force = (rayon - d) / rayon + (f(x / 4 + 9, y / 4 + 5 * t) - .5) * (.7 + .5 * t)
            if force <= .06 or t > .6 and f(x / 2.2, y / 2.2 + 3) < (t - .6) * 1.7:
                ligne.append(None)
            else:
                n = (1 - min(1, force * 1.35)) * 4 + t * 5.6
                ligne.append(couleurs[max(0, min(7, int(n)))])
        p.append(ligne)
    return p


def gerbe(k, nb):
    r, t = random.Random(3), k / (nb - 1)
    toile = Toile(32, 32)
    a = 4 + 10 * t
    toile.disque(16, 25, a, 112, a * .42)
    toile.disque(16, 25, a - 1.6, None, a * .42 - 1.1)
    h = 21 * math.sin(math.pi * min(1, .22 + t * .85))
    if h > 2:
        e = 4.5 * (1 - t * .6)
        toile.poly([(16 - e, 25), (16 - e * .5, 25 - h * .6), (16, 25 - h), (16 + e * .5, 25 - h * .6), (16 + e, 25)], 113)
        toile.poly([(16 - e * .6, 25), (16 - e * .2, 25 - h * .6), (16, 25 - h * .9), (16 + e * .3, 25)], 101)
    for _ in range(11):
        v, s = r.uniform(-11, 11), r.uniform(12, 25)
        x, y = 16 + v * t, 25 - s * math.sin(math.pi * min(1, .15 + t * .9))
        toile.disque(x, y, 1.1 - .4 * t, 101 if r.random() < .5 else 112)
    return toile.points()


# ---------------------------------------------
# Lettres du logo : traits épais, biseau et relief
# ---------------------------------------------
LETTRES = {
    "A": [[(0, 1), (0, .3), (.28, 0), (.72, 0), (1, .3), (1, 1)], [(0, .62), (1, .62)]],
    "B": [[(0, 0), (0, 1), (.75, 1), (1, .82), (1, .66), (.8, .5), (0, .5)], [(0, 0), (.72, 0), (.94, .16), (.94, .34), (.8, .5)]],
    "E": [[(1, 0), (0, 0), (0, 1), (1, 1)], [(0, .5), (.8, .5)]],
    "G": [[(1, .2), (.75, 0), (.25, 0), (0, .24), (0, .76), (.25, 1), (.75, 1), (1, .8), (1, .56), (.58, .56)]],
    "H": [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, .5), (1, .5)]],
    "I": [[(0, 0), (0, 1)]],
    "L": [[(0, 0), (0, 1), (1, 1)]],
    "N": [[(0, 1), (0, 0), (1, 1), (1, 0)]],
    "S": [[(1, .16), (.8, 0), (.2, 0), (0, .16), (0, .34), (.2, .5), (.8, .5), (1, .66), (1, .84), (.8, 1), (.2, 1), (0, .84)]],
    "T": [[(0, 0), (1, 0)], [(.5, 0), (.5, 1)]],
    "V": [[(0, 0), (.5, 1), (1, 0)]],
}
LETTRE_L, LETTRE_H, EPAIS, RELIEF = 19, 23, 7.6, 3
HAUT_LETTRE = 35


def lettre(c):
    """Rend (points, avance)."""
    larg = 0 if c == "I" else LETTRE_L
    segments = [(a, b) for chemin in LETTRES[c] for a, b in zip(chemin, chemin[1:])]
    marge = EPAIS / 2 + .6

    def dist(x, y):
        return min(distance(x, y, a[0] * larg + marge, a[1] * LETTRE_H + marge, b[0] * larg + marge, b[1] * LETTRE_H + marge)
                   for a, b in segments)
    p = [[None] * 32 for _ in range(HAUT_LETTRE)]
    for y in range(HAUT_LETTRE):
        for x in range(32):
            px, py = x + .5, y + .5
            for k in range(RELIEF, 0, -1):
                if dist(px - k, py - k) <= EPAIS / 2:
                    p[y][x] = {3: NOIR, 2: 31, 1: 29}[k]
            d = dist(px, py)
            if d <= EPAIS / 2:
                p[y][x] = CHROME
                if d > EPAIS / 2 - 1.15:
                    clair = dist(px - 1, py - 1) > dist(px + 1, py + 1)
                    p[y][x] = BLANC if clair else 4
    return p, round(larg + EPAIS + RELIEF)


# ---------------------------------------------
# Décors
# ---------------------------------------------
def image(c=0):
    return [[c] * LARGEUR for _ in range(HAUTEUR)]


def pose(img, points, x0, y0):
    for y, ligne in enumerate(points):
        for x, c in enumerate(ligne):
            if c is not None and 0 <= x0 + x < LARGEUR and 0 <= y0 + y < HAUTEUR:
                img[y0 + y][x0 + x] = c


def cadre(img, x0, y0, x1, y1, fond, creux=False, vis=True):
    """Panneau en relief, bornes comprises."""
    clair, sombre = (OMBRE, PANNEAU_CLAIR) if creux else (PANNEAU_CLAIR, OMBRE)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            c = fond
            if y == y0 or x == x0:
                c = clair
            elif y == y1 or x == x1:
                c = sombre
            elif not creux and (y == y0 + 1 or x == x0 + 1):
                c = PANNEAU
            img[y][x] = c
    if vis:
        for x, y in ((x0 + 4, y0 + 4), (x1 - 5, y0 + 4), (x0 + 4, y1 - 5), (x1 - 5, y1 - 5)):
            pose(img, [[30, 6], [6, 2]], x, y)


def mer(x, y):
    v = (math.sin(x * .21 + math.sin(y * .13) * 2.1) + math.sin(y * .37 + math.sin(x * .09) * 2.6)
         + math.sin((x + y) * .11) * .8 + math.sin((x - 1.7 * y) * .17) * .7)
    return 8 + int((v + 3.5) / 7 * 8) % 4


def decor_jeu():
    img = image()
    cadre(img, 0, 0, 319, 13, PANNEAU_SOMBRE, vis=False)
    n = 10 * CASE
    x0, y0 = PLATEAU_X - 1, PLATEAU_Y - 1
    for k, c in ((3, 3), (2, 6), (1, 4)):
        for a in range(-k, n + k + 1):
            for x, y, cc in ((x0 + a, y0 - k, c + 1), (x0 - k, y0 + a, c + 1), (x0 + a, y0 + n + k, max(2, c - 2)), (x0 + n + k, y0 + a, max(2, c - 2))):
                img[y][x] = cc
    for y in range(n + 1):
        for x in range(n + 1):
            img[y0 + y][x0 + x] = GRILLE if x % CASE == 0 or y % CASE == 0 else mer(x, y)
    cadre(img, 211, 17, 319, 221, PANNEAU_SOMBRE)
    cadre(img, 0, 224, 319, 251, PANNEAU_SOMBRE, creux=True, vis=False)
    return img


def decor_aide():
    img = image()
    cadre(img, 0, 0, 319, 221, PANNEAU_SOMBRE)
    cadre(img, 0, 224, 319, 251, PANNEAU_SOMBRE, creux=True, vis=False)
    return img


def cuirasse():
    """Cuirassé vu de côté, proue à gauche, 240 x 66. La ligne de flottaison est en bas."""
    t = Toile(240, 66)
    ombre = lambda haut, bas, a, b: (lambda x, y: a + (b - a) * (y - haut) / (bas - haut))
    t.trait(112, 0, 112, 20, 1, .5)
    t.trait(106, 5, 118, 5, .8, .5)
    t.trait(160, 8, 160, 40, 1, .5)
    t.trait(155, 14, 165, 14, .8, .5)
    t.trait(112, 3, 160, 10, .4, .3)
    t.trait(112, 3, 30, 42, .4, .3)
    # Tourelles : fût, canons, puis toit
    for x, y, s in ((58, 42, -1), (80, 35, -1), (180, 42, 1)):
        t.rect(x - 7, y, x + 7, y + 9, .28)
        for d in (0, 2):
            t.trait(x + s * 8, y - 4 + d, x + s * 33, y - 9 + d, 1.4, .75 - .2 * d)
        t.poly([(x - s * 11, y + 1), (x - s * 11, y - 6), (x + s * 5, y - 7), (x + s * 12, y - 3), (x + s * 12, y + 1)],
               ombre(y - 7, y + 1, .85, .3))
    # Château, tour et cheminées
    t.rect(92, 33, 168, 48, ombre(33, 48, .7, .35))
    t.rect(97, 25, 128, 34, ombre(25, 34, .8, .45))
    t.poly([(103, 25), (105, 12), (119, 12), (121, 25)], ombre(12, 25, .85, .5))
    t.rect(101, 9, 123, 13, .8)
    t.rect(107, 6, 117, 9, .62)
    for x in (134, 148):
        t.poly([(x - 5, 34), (x - 3, 16), (x + 6, 16), (x + 5, 34)], lambda a, b, x=x: .85 - abs(a - x + 1) * .1)
        t.rect(x - 3.4, 15, x + 6.4, 18, .05)
    for x in range(98, 166, 8):
        t.disque(x, 39, 1.8, .15)
        t.trait(x, 39, x - 7, 37, 1, .8)
    for x in range(104, 121, 4):
        t.rect(x, 15, x + 2, 17, 125)
    for x in range(100, 126, 5):
        t.rect(x, 28, x + 2, 30, 125)
    # Coque
    t.poly([(2, 41), (40, 45), (120, 47), (200, 47), (234, 45), (229, 66), (18, 66)], ombre(41, 66, .72, .12))
    t.trait(3, 41.6, 40, 45.4, 1, .95)
    t.trait(40, 45.4, 234, 45.8, 1, .95)
    for x in range(34, 220, 9):
        t.disque(x, 52, .8, 125 if x % 4 else .05)
    t.rect(15, 63, 230, 66, 120)
    t.trait(18, 49, 21, 56, 1.4, .1)
    return t.points(trame=.9)


def decor_titre():
    r = random.Random(11)
    img = image()
    for _ in range(90):                                     # étoiles
        y = int(r.random() ** 1.6 * 100)
        img[y][r.randrange(LARGEUR)] = r.choice((1, 6, 12, 5))
    sx, sr = 254, 30                                        # soleil
    for y in range(HORIZON - sr, HORIZON):
        for x in range(sx - sr, sx + sr + 1):
            if math.hypot(x - sx, y - HORIZON + 2) <= sr:
                n = (y - HORIZON + sr) / sr * 2.6 + BAYER[y & 3][x & 3] / 16 - .3
                img[y][x] = [26, 25, 24, 24][max(0, min(3, int(n)))]
    for _ in range(26):                                     # nuages fins près de l'horizon
        y, x, l = r.randrange(100, HORIZON - 5), r.randrange(LARGEUR), r.randrange(18, 80)
        for k in range(l):
            bord = min(k, l - k) / l
            for d in range(2):
                if BAYER[(y + d) & 3][(x + k) & 3] / 16 < bord * (3 - 1.6 * d) and x + k < LARGEUR:
                    img[y + d][x + k] = 20 if d else 27
    navire = cuirasse()
    haut = len(navire)
    pose(img, navire, 34, HORIZON - haut)
    for y in range(1, HAUTEUR - HORIZON):                   # reflets de la mer : traits plus longs vers le bas
        p = y / (HAUTEUR - HORIZON)
        x = -r.randrange(20)
        while x < LARGEUR:
            l = int(2 + r.random() * (3 + 22 * p))
            soleil = abs(x + l / 2 - sx) < 9 + 34 * p * r.random()
            if r.random() < (.55 if soleil else .15 - .05 * p):
                c = r.choice((24, 25, 24, 27)) if soleil and r.random() < .8 else 8 + (x // 7 + y) % 4
                for k in range(max(0, x), min(LARGEUR, x + l)):
                    img[HORIZON + y - 1][k] = c
            x += l + int(r.random() * (4 + 26 * p))
    for y in range(VAGUES):                                 # reflet du navire
        for x, c in enumerate(navire[haut - 1 - min(haut - 1, int(y * 2.6))]):
            if c is not None and (x // 3 + y * 5) % 7:
                img[HORIZON + y][34 + x] = {1: 5, 7: 5, 6: 4, 5: 4, 4: 3, 25: 24}.get(c, 2 if c == 3 else c)
    cadre(img, 0, 236, 319, 253, PANNEAU_SOMBRE, creux=True, vis=False)
    return img


def degrade(arrets):
    """Couleurs 12 bits de chaque ligne, avec diffusion de l'erreur entre les lignes."""
    sortie, reste = [], [0, 0, 0]
    for y in range(HAUTEUR):
        (ya, a), (yb, b) = next(((p, q) for p, q in zip(arrets, arrets[1:]) if p[0] <= y < q[0]), (arrets[-1],) * 2)
        k = (y - ya) / (yb - ya or 1)
        v = 0
        for n in range(3):
            s = 8 - 4 * n
            voulu = ((a >> s) & 15) * (1 - k) + ((b >> s) & 15) * k + reste[n]
            pris = max(0, min(15, round(voulu)))
            reste[n] = voulu - pris
            v |= pris << s
        sortie.append(v)
    return sortie


CIEL = degrade([(0, 0x003), (40, 0x015), (80, 0x337), (112, 0x847), (134, 0xD64), (150, 0xFA5), (151, 0x025), (255, 0x025)])    # mer unie
ABYSSE = degrade([(0, 0x025), (128, 0x013), (255, 0x001)])


def chromes():
    """Couleur 28 : bleu clair uni sur chaque mot du logo."""
    t = [0xCCC] * HAUTEUR
    for debut in (LOGO_Y, LOGO_Y + 38):
        t[debut:debut + 36] = [0x7CF] * 36
    return t


LOGO_Y = 7


def onde(valeurs, pas):
    """Va de la première valeur à la dernière, puis revient, en douceur."""
    return [valeurs[round((len(valeurs) - 1) * (1 - math.cos(2 * math.pi * k / pas)) / 2)] for k in range(pas)]


# Une composante change d'un seul degré entre deux valeurs voisines : le passage ne se voit pas.
MER_TITRE = onde([0x148, 0x149, 0x159, 0x15A, 0x16A], 32)
MER_JEU = onde([0x026, 0x027, 0x037, 0x038], 32)
SINUS = onde([0x00, 0x11, 0x22, 0x33], 64)                  # décalage de chaque ligne du reflet
VISEUR = ["111100......001111", "133300......003331", "13..............31", "13..............31", "00..............00",
          "00..............00", "..................", "..................", "........22........", "........22........",
          "..................", "..................", "00..............00", "00..............00", "13..............31",
          "13..............31", "133300......003331", "111100......001111"]
POINTEUR = ["11..............", "1331............", "13331...........", ".133331.........", ".13333331.......", "..133331........",
            "..133331........", "...13.1331......", "...1...1331.....", "........1331....", ".........131....", "..........1....."]


def sprite(lignes, debut=0):
    """Mots d'un sprite de 16 points : contrôle, image, fin."""
    s = [0, 0]
    for l in lignes:
        l = (l + "." * 32)[debut:debut + 16]
        s += [sum((ch not in ".0" and int(ch) >> p & 1) << (15 - n) for n, ch in enumerate(l)) for p in (0, 1)]
    return s + [0, 0]


# ---------------------------------------------
# Fichiers
# ---------------------------------------------
def plans(points, mots, masque=False):
    """Lignes entrelacées : les 5 plans de la ligne 0, puis ceux de la ligne 1."""
    s = bytearray()
    for ligne in points:
        for p in range(PLANS):
            n = 0
            for c in ligne:
                n = n << 1 | (c is not None and (1 if masque else c >> p & 1))
            s += (n << (16 * mots - len(ligne))).to_bytes(2 * mots, "big")
    return bytes(s)


def compresse(s):
    """ByteRun1 : n de 0 à 127 = n + 1 octets tels quels, de -1 à -127 = octet répété 1 - n fois."""
    sortie, brut, i = bytearray(), bytearray(), 0

    def vide():
        for k in range(0, len(brut), 128):
            sortie.append(len(brut[k:k + 128]) - 1)
            sortie.extend(brut[k:k + 128])
        brut.clear()
    while i < len(s):
        n = 1
        while n < 128 and i + n < len(s) and s[i + n] == s[i]:
            n += 1
        if n >= 3:
            vide()
            sortie += bytes((257 - n, s[i]))
        else:
            brut += s[i:i + n]
        i += n
    vide()
    return bytes(sortie)


def png(chemin, img, couleur, zoom=2):
    """Écrit un PNG. couleur(c, y) rend une couleur de 12 bits."""
    brut = b""
    for y, ligne in enumerate(img):
        l = b"".join(bytes((v >> 8 & 15) * 17 if k == 0 else (v >> 4 & 15) * 17 if k == 1 else (v & 15) * 17 for k in range(3)) * zoom
                     for v in (couleur(c, y) for c in ligne))
        brut += (b"\0" + l) * zoom
    bloc = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    Path(chemin).write_bytes(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", len(img[0]) * zoom, len(img) * zoom, 8, 2, 0, 0, 0))
                             + bloc(b"IDAT", zlib.compress(brut, 9)) + bloc(b"IEND", b""))


def dessine_bobs():
    """Rend nom : (points, nom du masque), et l'avance de chaque lettre. Sert aussi au thème Amiga de la version PC."""
    bobs, avances = {}, []
    for cle, cases in BATEAUX:
        for taille, u in (("", CASE), ("p", 14)):
            t = bateau_dessus(cle, cases, u)
            for v in "norc" if not taille else "nc":
                p = t.points(RAMPES[v])
                if v == "c":
                    p = epave(p, cle)
                bobs[f"{cle}{taille}_{v}h"] = p, f"{cle}{taille}_nh"
                if not taille:
                    bobs[f"{cle}_{v}v"] = transpose(p), f"{cle}_nv"
    for nom, f, nb in (("explo", explosion, 7), ("gerbe", gerbe, 6)):
        for k in range(nb):
            bobs[f"{nom}{k}"] = f(k, nb), None
    bobs["flamme"], bobs["rond"] = (flamme(), None), (rond(), None)
    for c in LETTRES:
        p, avance = lettre(c)
        bobs[f"lettre_{c.lower()}"] = p, None
        avances.append(avance)
    return bobs, avances


def main():
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    dossier = Path(sys.argv[1])
    dossier.mkdir(exist_ok=True)
    bobs, avances = dessine_bobs()
    bloc, places, asm = bytearray(), {}, []
    for nom, (p, _) in bobs.items():
        mots = (len(p[0]) + 15) // 16 + 1                   # un mot de plus pour le décalage
        places[nom] = len(bloc), mots
        bloc += plans(p, mots)
    masques = {}
    for nom, (p, source) in bobs.items():
        if source in (None, nom):
            masques[nom] = len(bloc)
            bloc += plans(p, places[nom][1], True)
    asm += ["; Fichier produit par outils/genere_graphismes.py. Ne pas le modifier à la main.", "",
            f"CASE\tequ\t{CASE}", f"PLATEAU_X\tequ\t{PLATEAU_X}", f"PLATEAU_Y\tequ\t{PLATEAU_Y}", f"LOGO_Y\tequ\t{LOGO_Y}",
            f"HORIZON\tequ\t{HORIZON}", f"VAGUES\tequ\t{VAGUES}", f"TAILLE_IMAGES\tequ\t{len(bloc)}", "", "\tsection\tdonnees,data", "",
            "; Bobs : mots par ligne, hauteur, puis place de l'image et du masque dans images"]
    for nom, (p, source) in bobs.items():
        asm += [f"bob_{nom}:\tdc.w\t{places[nom][1]},{len(p)}", f"\tdc.l\t{places[nom][0]},{masques[source or nom]}"]
    for v in "norc":
        for sens in "hv":
            asm += [f"bobs_{v}{sens}:\tdc.l\t" + ",".join(f"bob_{c}_{v}{sens}" for c in ("pa", "cr", "sm", "sm", "to"))]
    for v in "nc":
        asm += [f"bobs_p{v}:\tdc.l\t" + ",".join(f"bob_{c}p_{v}h" for c in ("pa", "cr", "sm", "sm", "to"))]
    asm += [f"anim_explo:\tdc.l\t{','.join(f'bob_explo{k}' for k in range(7))},0",
            f"anim_gerbe:\tdc.l\t{','.join(f'bob_gerbe{k}' for k in range(6))},0",
            "; Logo : lettre, avance en points, bob. 0 = fin", "lettres:"]
    asm += [f"\tdc.w\t'{c}',{a}\n\tdc.l\tbob_lettre_{c.lower()}" for c, a in zip(LETTRES, avances)] + ["\tdc.w\t0", ""]
    decors = {"titre": decor_titre(), "jeu": decor_jeu(), "aide": decor_aide()}
    tables = {"palette_titre": PALETTE_TITRE, "palette_jeu": PALETTE_JEU, "ciel": CIEL, "abysse": ABYSSE, "mer_titre": MER_TITRE, "mer_jeu": MER_JEU, "chrome": chromes(), "gris": [0xCCC] * HAUTEUR}
    for nom, t in tables.items():
        asm += [f"{nom}:"] + ["\tdc.w\t" + ",".join(f"${v:03x}" for v in t[k:k + 16]) for k in range(0, len(t), 16)]
    asm += ["sinus:\tdc.b\t" + ",".join(f"${v:02x}" for v in SINUS)]
    asm += ["", "\tsection\tsprites,data_c"]
    for nom, lignes, debut in (("pointeur", POINTEUR, 0), ("viseur_g", VISEUR, 0), ("viseur_d", VISEUR, 16)):
        s = sprite(lignes, debut)
        asm += [f"spr_{nom}:"] + [f"\tdc.w\t${a:04x},${b:04x}" for a, b in zip(s[::2], s[1::2])]
    asm += ["spr_vide:\tdc.w\t0,0", f"POINTEUR_H\tequ\t{len(POINTEUR)}", f"VISEUR_H\tequ\t{len(VISEUR)}", ""]
    (dossier / "graphismes.asm").write_text("\n".join(asm), encoding="utf-8", newline="\n")
    fichiers = {"images": bytes(bloc)} | {n: plans(i, LARGEUR // 16) for n, i in decors.items()}
    for nom, s in fichiers.items():
        (dossier / f"{nom}.rle").write_bytes(compresse(s))
        print(f"{nom} : {len(s)} octets, {(dossier / f'{nom}.rle').stat().st_size} compressés")

    if len(sys.argv) == 3:
        apercu = Path(sys.argv[2])
        planche, x, y, h = image(8), 2, 2, 0
        planche += image(8)
        for nom, (p, _) in bobs.items():
            if x + len(p[0]) > 318:
                x, y, h = 2, y + h + 2, 0
            for j, l in enumerate(p):
                for i, c in enumerate(l):
                    if c is not None and y + j < len(planche):
                        planche[y + j][x + i] = c
            x, h = x + len(p[0]) + 2, max(h, len(p))
        png(apercu / "bobs.png", planche, lambda c, y: PALETTE[c])
        for nom, img in decors.items():
            fond = CIEL if nom == "titre" else ABYSSE
            png(apercu / f"{nom}.png", img, lambda c, y: fond[y] if c == 0 else (PALETTE_TITRE if nom == "titre" else PALETTE_JEU)[c])


if __name__ == "__main__":
    main()
