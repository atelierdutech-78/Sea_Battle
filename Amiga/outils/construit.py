"""Construit la version Amiga : images, sons, textes, programme et disquette. Demande seulement Python 3.9.

Usage : construit.py
Écrit SeaBattle (programme) et Sea-Battle.adf (disquette amorçable) dans le dossier Amiga.
"""
import struct
import subprocess
import sys
from pathlib import Path

from assemble import Assembleur, executable
from disquette import Disquette

OUTILS = Path(__file__).resolve().parent
RACINE = OUTILS.parent
GENERE = RACINE / "genere"
ICONES = RACINE.parent / "icons/amiga"


def genere():
    GENERE.mkdir(exist_ok=True)
    for nom in ("graphismes", "textes", "sons"):
        if subprocess.run([sys.executable, str(OUTILS / f"genere_{nom}.py"), str(GENERE)]).returncode:
            raise SystemExit(f"ERREUR : genere_{nom}.py a échoué.")


def assemble(source, *definis):
    a = Assembleur(list(definis), [GENERE])
    a.lit(source)
    return a.assemble()


def icone(disque=False):
    """Icône du jeu, ou de la disquette : image de Workbench 1.3, puis image en couleurs, lue par Workbench 3.5 et suivants."""
    ancienne = (ICONES / "workbench13/SeaBattle.info").read_bytes()
    couleurs = (ICONES / "SeaBattle.info").read_bytes()
    couleurs = couleurs[couleurs.index(b"FORM"):]
    if not disque:
        return ancienne + couleurs
    entete, images = bytearray(ancienne[:78]), ancienne[78:]
    entete[48] = 1                                          # do_Type : WBDISK
    struct.pack_into(">I", entete, 50, 1)                   # do_DefaultTool présent
    struct.pack_into(">I", entete, 66, 1)                   # do_DrawerData présent
    # DrawerData : fenêtre ouverte par un double-clic (place, taille, drapeaux, limites, écran du Workbench).
    fenetre = struct.pack(">4H2B7I5H2I", 60, 40, 320, 110, 255, 255, 0, 0x0200007F, 0, 0, 0, 0, 0, 90, 40, 65535, 65535, 1, 0, 0)
    outil = b"SYS:System/DiskCopy\0"
    return bytes(entete) + fenetre + images + struct.pack(">I", len(outil)) + outil + couleurs


def disquette(programme):
    d = Disquette("Sea Battle")
    s = d.dossier("s")
    d.fichier("startup-sequence", b"SeaBattle\n", s)
    d.fichier("SeaBattle", programme)
    d.fichier("SeaBattle.info", icone())
    d.fichier("Disk.info", icone(disque=True))
    return d.image(bytes(assemble(RACINE / "amorce.asm")[0].octets))


def main():
    genere()
    programme = executable(assemble(RACINE / "bataille_navale.asm"))
    (RACINE / "SeaBattle").write_bytes(programme)
    (RACINE / "Sea-Battle.adf").write_bytes(disquette(programme))
    print(f"SeaBattle : {len(programme)} octets\nSea-Battle.adf : prête")


if __name__ == "__main__":
    main()
