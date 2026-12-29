"""Trouve l'émulateur FS-UAE et ouvre le jeu dedans.

Usage : fsuae.py [DISQUETTE.adf]
Ordre : variable FSUAE (chemin de fs-uae), PATH, puis dossiers habituels.
Machine : Amiga 500, 512 Ko de mémoire chip et 512 Ko d'extension. La variable KICKSTART peut donner
une ROM ; sinon FS-UAE prend la sienne, ou la ROM libre AROS qu'il contient.
"""
import glob
import os
import shutil
import subprocess
import sys
from pathlib import Path

DOSSIERS = [str(Path.home() / "AppData/Local/Programs/FS-UAE/**/fs-uae.exe"), r"C:\Program Files*\FS-UAE\**\fs-uae.exe",
            "/Applications/FS-UAE*.app/Contents/MacOS/fs-uae", "/opt/homebrew/bin/fs-uae", "/usr/local/bin/fs-uae"]


def trouve_fsuae():
    choix = os.environ.get("FSUAE")
    if choix:
        if Path(choix).is_file():
            return choix
        raise SystemExit(f"ERREUR : la variable FSUAE désigne un fichier absent : {choix}")
    trouves = [shutil.which("fs-uae")] + [f for d in DOSSIERS for f in sorted(glob.glob(d, recursive=True))]
    for f in trouves:
        if f:
            return f
    raise SystemExit("ERREUR : FS-UAE est introuvable. Installez-le depuis https://fs-uae.net/, "
                     "ou mettez son chemin dans la variable FSUAE.")


def options(modele="A500"):
    o = [f"--amiga_model={modele}", "--fullscreen=0", "--floppy_drive_speed=800"]     # disquette 8 fois plus rapide
    if os.environ.get("KICKSTART"):
        o.append(f"--kickstart_file={os.environ['KICKSTART']}")
    return o


def disque():
    """La disquette du premier argument, ou celle du jeu."""
    chemin = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "Sea-Battle.adf")
    if not chemin.is_file():
        raise SystemExit(f"ERREUR : {chemin} est introuvable. Compilez d'abord le jeu.")
    return chemin


if __name__ == "__main__":
    subprocess.Popen([trouve_fsuae(), *options(), "--joystick_port_0=mouse", f"--floppy_drive_0={disque()}"])
