"""Trouve l'émulateur VICE sur Windows, macOS ou Linux.

Ordre : variable VICE (chemin de x64sc), PATH, puis dossiers habituels.
Usage : vice.py PRG     ouvre PRG dans VICE
"""
import glob
import os
import shutil
import subprocess
import sys
from pathlib import Path

DOSSIERS = [r"C:\c64\vice\bin\x64sc.exe", r"C:\Program Files\*VICE*\bin\x64sc.exe",
            "/Applications/[vV][iI][cC][eE]*/bin/x64sc", "/opt/homebrew/bin/x64sc", "/usr/local/bin/x64sc"]


def trouve_vice():
    """Rend le chemin de x64sc, ou arrête le programme avec une explication."""
    choix = os.environ.get("VICE")
    if choix:
        if Path(choix).is_file():
            return choix
        raise SystemExit(f"ERREUR : la variable VICE désigne un fichier absent : {choix}")
    trouves = [shutil.which("x64sc")] + [f for d in DOSSIERS for f in sorted(glob.glob(d), reverse=True)]
    for f in trouves:
        if f:
            return f
    raise SystemExit("ERREUR : VICE est introuvable. Installez-le, ou mettez le chemin de x64sc "
                     "dans la variable VICE. Voir README.md.")


def trouve_chargen():
    """Rend la ROM de caractères du C64 livrée avec VICE."""
    x64sc = Path(trouve_vice()).resolve()
    for d in (x64sc.parent.parent, x64sc.parent.parent / "share/vice"):
        for f in sorted((d / "C64").glob("chargen-901225-01*")):
            return f
    raise SystemExit("ERREUR : ROM chargen-901225-01 introuvable à côté de VICE.")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    if not Path(sys.argv[1]).is_file():
        raise SystemExit(f"ERREUR : {sys.argv[1]} est introuvable. Compilez d'abord le jeu.")
    subprocess.Popen([trouve_vice(), "-autostartprgmode", "1", "-autostart", sys.argv[1]])
