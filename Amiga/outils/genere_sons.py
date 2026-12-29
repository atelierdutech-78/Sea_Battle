"""Calcule les échantillons, les effets et la musique du titre de la version Amiga.

Usage : genere_sons.py DOSSIER
Écrit sons.raw (échantillons signés de 8 bits) et sons.asm. Aucun fichier de son n'est lu.
La période 428 donne 8287 échantillons par seconde : les instruments y jouent un do.
"""
import math
import random
import sys
from pathlib import Path

TAUX = 3546895 / 428
NOTES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def note(n):
    """C1 à B3 : numéro de 0 à 35."""
    return NOTES.index(n[:-1]) + 12 * (int(n[-1]) - 1)


def echantillon(duree, f, seuil=1.0):
    nb = int(duree * TAUX) & ~1
    s = [f(i / TAUX, i) for i in range(nb)]
    haut = max(map(abs, s))
    fondu = min(200, nb)
    return bytes(max(-127, min(127, round(v / haut * 127 * seuil * min(1, (nb - i) / fondu)))) & 255 for i, v in enumerate(s))


def filtre(r, k):
    """Bruit filtré : k(t) entre 0 et 1, plus petit = plus sourd."""
    etat = [0.0, 0.0]

    def f(t):
        c = k(t)
        etat[0] += c * (r.uniform(-1, 1) - etat[0])
        etat[1] += c * (etat[0] - etat[1])
        return etat[1] / math.sqrt(c)
    return f


def sons():
    r = random.Random(5)
    b1, b2, b3 = filtre(r, lambda t: .75 * math.exp(-4.5 * t) + .06), filtre(r, lambda t: .3 + .3 * t), \
        filtre(r, lambda t: .6 * math.exp(-2.2 * t) + .05)
    pi2 = 2 * math.pi
    onde = TAUX / 32                                        # 32 échantillons par période

    def carre(t, i, large):
        return 1 if i % 32 < large else -1
    return {
        "explosion": echantillon(.95, lambda t, i: math.tanh(3 * b1(t) * math.exp(-3.2 * t) + math.sin(pi2 * (70 * t - 25 * t * t)) * .9 * math.exp(-5 * t))),
        "plouf": echantillon(.75, lambda t, i: b2(t) * (math.exp(-7 * t) + .8 * math.exp(-((t - .27) / .11) ** 2))
                             + .5 * math.sin(pi2 * (240 * t - 190 * t * t)) * math.exp(-11 * t)),
        "naufrage": echantillon(1.6, lambda t, i: math.tanh(2.6 * b3(t) * (math.exp(-2.4 * t) + .7 * math.exp(-((t - .5) / .16) ** 2)))
                                + .3 * math.sin(pi2 * (420 * t - 120 * t * t)) * min(1, 3 * t) * math.exp(-1.6 * t)),
        "cuivre": echantillon(.62, lambda t, i: (sum(math.sin(pi2 * onde * h * t) / h * min(1, 25 * t / h) * math.exp(-t * (1.6 + h * .9)) for h in range(1, 9)))),
        "basse": echantillon(.42, lambda t, i: (sum(math.sin(pi2 * onde / 2 * h * t) / h ** 1.2 * math.exp(-t * (3 + 2.4 * h)) for h in range(1, 7)))),
        "arpege": echantillon(.16, lambda t, i: carre(t, i, 10) * math.exp(-15 * t), .7),
        "caisse": echantillon(.16, lambda t, i: r.uniform(-1, 1) * math.exp(-26 * t) + .6 * math.sin(pi2 * 190 * t) * math.exp(-30 * t)),
        "grosse": echantillon(.18, lambda t, i: math.sin(pi2 * (125 * t - 260 * t * t)) * math.exp(-13 * t)),
    }


# Musique du titre : 8 mesures de 16 pas. Chaque élément : note et durée en pas, "-" = silence.
PAS = 6                                                     # trames par pas
CHANT = """D2:6 A2:2 D3:4 C3:2 A#2:2  A2:8 F2:4 G2:4  A#2:6 A2:2 G2:4 F2:4  A2:12 -:4
D2:6 A2:2 D3:4 E3:2 F3:2  E3:6 D3:2 C3:8  D3:4 C3:4 A#2:4 A2:4  D2:12 -:4"""
ACCORDS = ["D2 F2 A2", "D2 F2 A2", "G1 A#1 D2", "A1 C#2 E2", "D2 F2 A2", "C2 E2 G2", "A#1 D2 F2", "D2 F2 A2"]
BASSES = ["D1", "D1", "G1", "A1", "D1", "C1", "A#1", "D1"]


def voix(evenements, boucle=False):
    """(trames, instrument, volume, note). Un instrument vide laisse finir le précédent."""
    s = [f"\tdc.b\t{t},{'I_' + i.upper() if i else 0},{v},{n}" for t, i, v, n in evenements]
    return s + [f"\tdc.b\t0,{1 if boucle else 0},0,0"]


def musique():
    chant = []
    for e in CHANT.split():
        n, d = e.split(":")
        chant.append((int(d) * PAS, "" if n == "-" else "cuivre", 44, 0 if n == "-" else note(n)))
    arpege, basse, rythme = [], [], []
    for m in range(8):
        notes = [note(n) + 12 for n in ACCORDS[m].split()]
        for p in range(16):
            arpege.append((PAS, "arpege", 22 if p % 4 else 30, notes[(0, 1, 2, 1)[p % 4]]))
        b = note(BASSES[m])
        for d, n in ((4, b), (2, b), (2, b + 12), (4, b), (2, b + 12), (2, b + 7)):
            basse.append((d * PAS, "basse", 54, n))
        for p, i in enumerate(("grosse", "", "caisse", "", "grosse", "grosse", "caisse", "caisse" if m % 4 == 3 else "")):
            rythme.append((2 * PAS, i, 40 if i == "grosse" else 22, 12))
    assert len({sum(e[0] for e in v) for v in (chant, arpege, basse, rythme)}) == 1
    return chant, basse, arpege, rythme


def melodie(texte, instrument, volume):
    return [(int(d), "" if n == "-" else instrument, volume, 0 if n == "-" else note(n))
            for n, d in (e.split(":") for e in texte.split())]


# Effets : une à trois voix. Les voies 0 et 3 sortent à gauche, 1 et 2 à droite.
EFFETS = {
    "POSE": [[(3, "grosse", 60, 12)], melodie("G2:5 D3:5", "arpege", 50)],
    "REFUS": [melodie("C1:7 C1:7", "arpege", 64), melodie("C#1:7 C#1:7", "arpege", 64)],
    "EAU": [[(40, "plouf", 60, 12)], [(40, "plouf", 60, 11)]],
    "TOUCHE": [[(50, "explosion", 64, 12)], [(50, "explosion", 64, 9)]],
    "COULE": [[(80, "naufrage", 64, 12)], [(12, "explosion", 64, 7), (70, "naufrage", 64, 9)]],
    "GAGNE": [melodie("C2:8 E2:8 G2:8 C3:16 G2:8 C3:40", "cuivre", 60), melodie("E2:8 G2:8 C3:8 E3:16 C3:8 E3:40", "cuivre", 44),
              melodie("C1:24 C1:24 C1:40", "basse", 64)],
    "PERDU": [melodie("G2:14 D#2:14 C2:40", "cuivre", 58), melodie("D#2:14 C2:14 G1:40", "cuivre", 44), melodie("C1:28 C1:40", "basse", 64)],
}


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    bloc, s = b"", ["; Fichier produit par outils/genere_sons.py. Ne pas le modifier à la main.", ""]
    tables = []
    for n, (nom, e) in enumerate(sons().items(), 1):
        s.append(f"I_{nom.upper()}\tequ\t{n}")
        tables.append(f"\tdc.l\techantillons+{len(bloc)}\n\tdc.w\t{len(e) // 2}")
        bloc += e
    s += [f"SON_{nom}\tequ\t{16 * n}" for n, nom in enumerate(EFFETS)]
    s += ["", "\tsection\tdonnees,data", "; Adresse et longueur en mots de chaque instrument", "instruments:"] + tables
    s += ["; Périodes de C1 à B3", "periodes:"]
    s += ["\tdc.w\t" + ",".join(str(round(856 / 2 ** ((o * 12 + n) / 12))) for n in range(12)) for o in range(3)]
    s += ["; Quatre voix par effet, 0 = voix libre", "effets:"]
    for nom, v in EFFETS.items():
        s.append("\tdc.l\t" + ",".join(f"effet_{nom.lower()}_{k}" if k < len(v) else "0" for k in range(4)))
    s.append("musique_titre:\tdc.l\t" + ",".join(f"musique_{k}" for k in range(4)))
    s.append("; Notes : trames, instrument, volume, note. 0,0 = fin ; 0,1 = recommence")
    for nom, v in EFFETS.items():
        for k, e in enumerate(v):
            s += [f"effet_{nom.lower()}_{k}:"] + voix(e)
    for k, e in enumerate(musique()):
        s += [f"musique_{k}:"] + voix(e, True)
    s += ["", "\tsection\techant,data_c", "silence:\tdc.l\t0", "echantillons:\tincbin\tsons.raw", "\teven"]
    dossier = Path(sys.argv[1])
    (dossier / "sons.raw").write_bytes(bloc)
    (dossier / "sons.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")
    print(f"sons : {len(bloc)} octets")


if __name__ == "__main__":
    main()
