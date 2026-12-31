"""Construit la version Amstrad : images, sons, textes, programme, disquette et cassette. Demande seulement Python 3.9.

Usage : construit.py
Écrit dans le dossier Amstrad : Sea-Battle.dsk (CPC 6128, ou 464 avec un lecteur), Sea-Battle.cdt (CPC 464)
et SEABAT.BIN, le programme seul avec son en-tête AMSDOS.
"""
import subprocess
import sys
from pathlib import Path

from assemble import Assembleur, Erreur
from cassette import cassette
from disquette import Disquette, entete_amsdos

OUTILS = Path(__file__).resolve().parent
RACINE = OUTILS.parent
GENERE = RACINE / "genere"


def genere():
    GENERE.mkdir(exist_ok=True)
    for nom in ("graphismes", "textes", "sons"):
        if subprocess.run([sys.executable, str(OUTILS / f"genere_{nom}.py"), str(GENERE)]).returncode:
            raise SystemExit(f"ERREUR : genere_{nom}.py a échoué.")


def assemble():
    """Rend l'adresse de départ, le programme et ses symboles."""
    a = Assembleur([], [GENERE])
    try:
        a.lit(RACINE / "bataille_navale.asm")
        debut, octets = a.assemble()
    except Erreur as e:
        raise SystemExit(f"ERREUR {e}")
    return debut, bytes(octets), a.symboles


def main():
    genere()
    debut, programme, symboles = assemble()
    d = Disquette()
    fichier = entete_amsdos("SEABAT.BIN", programme, debut, debut) + programme
    d.fichier("SEABAT.BIN", fichier)
    (RACINE / "SEABAT.BIN").write_bytes(fichier)
    (RACINE / "Sea-Battle.dsk").write_bytes(d.image())
    (RACINE / "Sea-Battle.cdt").write_bytes(cassette("SEABAT", programme, debut, debut))
    libre = 0xA600 - symboles["fin_variables"]
    print(f"programme : {len(programme)} octets, {libre} octets de mémoire libres\nSea-Battle.dsk, Sea-Battle.cdt et SEABAT.BIN : prêts")


if __name__ == "__main__":
    main()
