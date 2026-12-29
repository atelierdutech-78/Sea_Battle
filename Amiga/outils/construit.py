"""Construit la version Amiga : images, sons, textes, programme et disquette. Demande seulement Python 3.9.

Usage : construit.py
Écrit SeaBattle (programme) et Sea-Battle.adf (disquette amorçable) dans le dossier Amiga.
"""
import subprocess
import sys
from pathlib import Path

from assemble import Assembleur, executable
from disquette import Disquette

OUTILS = Path(__file__).resolve().parent
RACINE = OUTILS.parent
GENERE = RACINE / "genere"


def genere():
    GENERE.mkdir(exist_ok=True)
    for nom in ("graphismes", "textes", "sons"):
        if subprocess.run([sys.executable, str(OUTILS / f"genere_{nom}.py"), str(GENERE)]).returncode:
            raise SystemExit(f"ERREUR : genere_{nom}.py a échoué.")


def assemble(source, *definis):
    a = Assembleur(list(definis), [GENERE])
    a.lit(source)
    return a.assemble()


def disquette(programme):
    d = Disquette("Sea Battle")
    s = d.dossier("s")
    d.fichier("startup-sequence", b"SeaBattle\n", s)
    d.fichier("SeaBattle", programme)
    return d.image(bytes(assemble(RACINE / "amorce.asm")[0].octets))


def main():
    genere()
    programme = executable(assemble(RACINE / "bataille_navale.asm"))
    (RACINE / "SeaBattle").write_bytes(programme)
    (RACINE / "Sea-Battle.adf").write_bytes(disquette(programme))
    print(f"SeaBattle : {len(programme)} octets\nSea-Battle.adf : prête")


if __name__ == "__main__":
    main()
