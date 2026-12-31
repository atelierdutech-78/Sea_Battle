"""Calcule la musique du titre et les effets pour le circuit sonore AY-3-8912.

Usage : genere_sons.py DOSSIER
Écrit sons.asm. La musique est celle de la version Amiga, sur trois voies : la batterie remplace des notes de l'arpège.
"""
import importlib.util
import math
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location("sons_amiga", Path(__file__).resolve().parents[2] / "Amiga/outils/genere_sons.py")
amiga = importlib.util.module_from_spec(spec)
spec.loader.exec_module(amiga)

SON, BRUIT, GLISSE = 0x20, 0x10, 0x40


def note(n):
    """Numéro depuis C2. C1 dans la musique de l'Amiga sonne comme C3."""
    return amiga.note(n) + 12


def tenue(n, haut, bas, vibre=False):
    """n trames, volume de haut à bas."""
    r = []
    for k in range(n):
        v = round(haut + (bas - haut) * k / max(1, n - 1))
        r.append((SON | GLISSE | v, (1, 0, 255, 0)[k % 4]) if vibre and k > 8 else (SON | v, 0))
    return r


def souffle(n, haut, debut, fin, courbe=1.0):
    """Bruit : volume qui descend, hauteur de debut à fin."""
    return [(BRUIT | round(haut * (1 - k / n) ** courbe), round(debut + (fin - debut) * k / n)) for k in range(n)]


# Une trame : drapeaux et volume, puis hauteur du bruit ou glissement de la note.
INSTRUMENTS = {
    "cuivre": [(SON | 9, 0), (SON | 13, 0), (SON | 14, 0)] + tenue(44, 13, 5, True),
    "basse": [(SON | 14, 0), (SON | 13, 0)] + tenue(20, 12, 4),
    "arpege": tenue(6, 10, 3),
    "doux": tenue(6, 8, 2),
    "caisse": [(BRUIT | SON | 13, 6), (BRUIT | 12, 8), (BRUIT | 9, 10), (BRUIT | 6, 12), (BRUIT | 3, 14)],
    "grosse": [(SON | GLISSE | v, 60) for v in (14, 14, 12, 9, 5)],
    "bip": tenue(5, 14, 8),
    "explosion": [(BRUIT | 15, 4), (BRUIT | 15, 12)] + souffle(46, 15, 14, 31, 1.3),
    "grave": [(SON | GLISSE | max(0, 15 - k // 3), 24) for k in range(45)],
    "plouf": souffle(10, 11, 2, 8) + [(BRUIT | round(12 * math.sin(math.pi * k / 26)), 12 - k // 4) for k in range(26)],
    "goutte": [(SON | GLISSE | max(0, 13 - k), 14) for k in range(14)],
    "naufrage": souffle(24, 15, 8, 31) + souffle(56, 14, 20, 31, 1.2),
    "sirene": [(SON | GLISSE | max(3, 13 - k // 8), 5) for k in range(80)],
}
NOMS = {n: k for k, n in enumerate(INSTRUMENTS, 1)}


def voix(evenements, boucle=False):
    s = [f"    db {d},{NOMS[i] if i else 0},{n}" for d, i, n in evenements]
    return s + [f"    db 0,{int(boucle)}"]


def musique():
    chant, basse, arpege, rythme = amiga.musique()
    v1 = [(d, i, n + 12 if i else 0) for d, i, _, n in chant]
    v2 = [(d, i, n) for d, i, _, n in basse]
    batterie, t = {}, 0
    for d, i, _, _ in rythme:
        if i:
            batterie[t] = i
        t += d
    v3, t = [], 0
    for d, i, v, n in arpege:
        v3.append((d, batterie[t], 12) if t in batterie else (d, i if v > 25 else "doux", n + 12))
        t += d
    assert sum(e[0] for e in v1) == sum(e[0] for e in v2) == sum(e[0] for e in v3)
    return v1, v2, v3


def melodie(texte, instrument):
    return [(int(d), "" if n == "-" else instrument, 0 if n == "-" else note(n)) for n, d in (e.split(":") for e in texte.split())]


EFFETS = {
    "POSE": [melodie("G2:5 D3:5", "bip")],
    "REFUS": [melodie("C1:7 C1:7", "bip"), melodie("C#1:7 C#1:7", "bip")],
    "EAU": [[(40, "plouf", 0)], [(14, "goutte", 40)]],
    "TOUCHE": [[(50, "explosion", 0)], [(46, "grave", 12)]],
    "COULE": [[(82, "naufrage", 0)], [(80, "sirene", 36)], [(46, "grave", 8)]],
    "GAGNE": [melodie("C2:8 E2:8 G2:8 C3:16 G2:8 C3:46", "cuivre"), melodie("E2:8 G2:8 C3:8 E3:16 C3:8 E3:46", "cuivre"),
              [(24, "basse", 12), (24, "basse", 12), (46, "basse", 12)]],
    "PERDU": [melodie("G2:14 D#2:14 C2:46", "cuivre"), melodie("D#2:14 C2:14 G1:46", "cuivre"), [(28, "basse", 12), (46, "basse", 0)]],
}


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    s = ["; Fichier produit par outils/genere_sons.py. Ne pas le modifier à la main.", ""]
    s += [f"SON_{nom} equ {n}" for n, nom in enumerate(EFFETS)]
    s += ["; Périodes de C2 à B6", "periodes:"]
    s += ["    dw " + ",".join(str(round(62500 / (65.406 * 2 ** (o + n / 12)))) for n in range(12)) for o in range(5)]
    s += ["; Trois voies par effet, 0 = voie libre", "effets:"]
    for nom, v in EFFETS.items():
        s.append("    dw " + ",".join(f"effet_{nom.lower()}_{k}" if k < len(v) else "0" for k in range(3)))
    s += ["musique_titre: dw musique_0,musique_1,musique_2", "; Notes : trames, instrument, hauteur. 0,0 = fin ; 0,1 = recommence"]
    for nom, v in EFFETS.items():
        for k, e in enumerate(v):
            s += [f"effet_{nom.lower()}_{k}:"] + voix(e)
    for k, e in enumerate(musique()):
        s += [f"musique_{k}:"] + voix(e, True)
    s += ["; Instruments : drapeaux et volume, hauteur du bruit ou glissement. 128 = fin", "instruments: dw " + ",".join(f"i_{n}" for n in INSTRUMENTS)]
    for nom, trames in INSTRUMENTS.items():
        s.append(f"i_{nom}: db " + ",".join(f"{a},{b}" for a, b in trames) + ",128")
    (Path(sys.argv[1]) / "sons.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")
    print(f"sons : {len(EFFETS)} effets, {len(INSTRUMENTS)} instruments")


if __name__ == "__main__":
    main()
