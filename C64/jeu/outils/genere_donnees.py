"""Extrait de BATAILLE_NAVALE_C64.md les caractères et l'écran, et écrit donnees_ecran.asm."""
import re
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent


def lire_spec():
    md = (RACINE / "BATAILLE_NAVALE_C64.md").read_text(encoding="utf-8")
    cars = [(int(c), nom, [int(v) for v in octets.split(",")])
            for c, nom, octets in re.findall(r"^\| (\d+) \| `(\w+)` \| ([\d,]+) \|$", md, re.M)]
    annexe = md[md.index("## Annexe"):]
    blocs = [[[int(v) for v in ligne.split(",")] for ligne in b.split()]
             for b in re.findall(r"```\n([\d,\n]+)```", annexe)]
    assert len(cars) == 29 and all(len(o) == 8 for _, _, o in cars)
    assert len(blocs) == 2
    assert all(len(b) == 25 and all(len(l) == 40 for l in b) for b in blocs)
    return cars, blocs[0], blocs[1]


def main():
    cars, ecran, couleurs = lire_spec()
    s = ["; Fichier produit par outils/genere_donnees.py. Ne pas le modifier à la main.", "",
         f"NB_CARS = {len(cars)}", "", "; Code écran de chaque caractère redéfini",
         "car_codes:", "    !byte " + ",".join(str(c) for c, _, _ in cars), "",
         "; 8 octets par caractère, dans le même ordre", "car_octets:"]
    s += [f"    !byte {','.join(map(str, o))} ; {c} {nom}" for c, nom, o in cars]
    for titre, nom, bloc in (("Codes écran", "ecran_codes", ecran), ("Couleurs", "ecran_couleurs", couleurs)):
        s += ["", f"; {titre} : 25 lignes de 40", f"{nom}:"]
        s += ["    !byte " + ",".join(map(str, l)) for l in bloc]
    (RACINE / "donnees_ecran.asm").write_text("\n".join(s) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
