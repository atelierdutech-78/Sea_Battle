"""Joue des scénarios sur la version C64 dans VICE et garde les écrans obtenus.

Usage : capture_c64.py [dossier des captures d'image [écran ...]]
Écrit tests/ecrans_c64/*.txt : les touches, puis 25 lignes de codes écran et
25 lignes de couleurs. Le test tests/ecrans.rs joue les mêmes touches sur la version PC.
À relancer seulement si un écran de la version C64 change.
"""
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ICI.parent / "C64/outils"))
from verifie_placement import joue, touches, touches_langue
from verifie_tir import CASES, CODE, OPTIONS

# Cinq bateaux horizontaux, en colonne 1. Lettres avec SHIFT : A et D seuls déplacent.
FLOTTE = "".join(f"{chr(193 + y)}1\r" for y in range(5))
PARTIE = "\r" + FLOTTE + "\r"


def tir(x, y):
    return f"{chr(193 + y)}{(x + 1) % 10}\r"


ESSAIS = {
    "titre": "",
    "titre_bas": "\x11",
    "titre_langue": "\x11\x11",
    "aide": "\x85",
    "aide_f5": "\x85\x87",
    "titre_f3": "\x86",
    "records": "\x89",
    "menu_reseau": "\x11\r",
    "adresse_longue": "\x11\r" + "\x11" * 4 + "\r" + "\x14" * 17 + "BATAILLE.NAVALE.SERVEUR.EXEMPLE.INTERNET.FR:646ZZ",
    "adresse_effacee": "\x11\r" + "\x11" * 4 + "\r" + "1234567890" + "\x14" * 4,
    "placement": "\r",
    "placement_tourne": "\rC4 ",
    "placement_refus": "\rC4 \r\r",
    "placement_pret": "\r" + FLOTTE,
    "tir_invite": PARTIE,
    "tir_eau": PARTIE + tir(4, 4),
    "tir_touche": PARTIE + tir(4, 4) + tir(5, 6),
    "tir_deja": PARTIE + tir(5, 6) + tir(5, 6),
    "tir_coule": PARTIE + "".join(tir(*c) for c in CASES[4]) + tir(9, 9),
    "ma_flotte": PARTIE + " ",
    "gagne": PARTIE + tir(4, 4) + "".join(tir(*c) for b in CASES for c in b),
    "gagne_vue": PARTIE + "".join(tir(*c) for b in CASES for c in b) + " ",
}
# Les mêmes écrans dans les autres langues : tous les genres de textes y passent.
TRADUITS = ["titre", "aide", "records", "menu_reseau", "placement", "placement_refus", "placement_pret", "tir_invite", "tir_eau",
            "tir_touche", "tir_deja", "tir_coule", "ma_flotte", "gagne", "gagne_vue"]


def etapes(texte):
    r = []
    for c in texte:
        r += touches(c)
        if c == "\r":
            r.append((90, 0, 0))            # laisse passer la pause d'un tir à l'eau
    return r


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    essais = {nom: (t, "FR") for nom, t in ESSAIS.items()} | {"langue": ("", None), "langue_bas": ("\x11", None)}
    essais |= {f"{l.lower()}_{nom}": (ESSAIS[nom], l) for l in ("EN", "ES", "PT", "IT") for nom in TRADUITS}
    if len(sys.argv) > 2:
        essais = {nom: essais[nom] for nom in sys.argv[2:]}
    with ThreadPoolExecutor(6) as pool:
        lots = {nom: pool.submit(joue, etapes(t), nom, sortie, OPTIONS, CODE, False, None, l)
                for nom, (t, l) in essais.items()}
    for nom, lot in lots.items():
        _, codes, couleurs, vic = lot.result()
        t, langue = essais[nom]
        t = touches_langue(langue) + "\r" + t if langue else t
        lignes = ["touches " + " ".join(f"{ord(c):02x}" for c in t),
                  f"viseur {vic[1 + 0x15] & 1} {vic[1]} {vic[2]}"]
        lignes += [codes[n:n + 40].hex() for n in range(0, 1000, 40)]
        lignes += ["".join(f"{c & 15:x}" for c in couleurs[n:n + 40]) for n in range(0, 1000, 40)]
        (ICI / "tests/ecrans_c64" / f"{nom}.txt").write_bytes(("\n".join(lignes) + "\n").encode())
        print(nom)


if __name__ == "__main__":
    main()
