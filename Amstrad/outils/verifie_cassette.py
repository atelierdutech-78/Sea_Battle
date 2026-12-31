"""Essaie la cassette dans konCePCja, sans fenêtre : le jeu sur un CPC 464, et les records.

Usage : verifie_cassette.py [DOSSIER]
Environ deux minutes : le CPC 464 charge vraiment toute la cassette. DOSSIER reçoit les photos en PNG.
"""
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from cassette import cassette
from construit import RACINE
from pilote import Cpc, controle, echecs
from verifie_jeu import commence, enregistrement, flotte_juste


def partie(nom, gagnee, tirs, minutes, secondes):
    return nom.encode().ljust(8, b"\0") + bytes((gagnee, tirs, minutes, secondes, bool(nom), 0, 0, 0))


def fichier(parties):
    corps = bytes((0, len(parties), len(parties))) + b"".join(parties)
    return b"BNR1" + corps[:3] + bytes((sum(corps) & 255,)) + corps[3:]


def jeu(dossier, _):
    with Cpc(464, dossier and dossier / "464") as c:
        c("wait vbl 150")
        c(f'load "{(RACINE / "Sea-Battle.cdt").as_posix()}"')
        c('input type "|tape~RETURN~run"~RETURN~"')
        c.trames(150)
        c("tape play")
        c.touches("SPACE")
        for _ in range(40):
            c.trames(300)
            if int.from_bytes(c.lit(0x0039, 2), "little") == c.symboles["interruption"]:
                break                                       # le jeu a pris la machine
        controle("464 : le jeu se charge depuis la cassette", c.message("LANGUE_BAS", trames=500) == "LANGUE_BAS", c("tape status"))
        c.photo("langue")
        c.touches("RETURN")
        c.message("TITRE_BAS")
        controle("464 : la bataille commence", commence(c) == "A_VOUS")
        controle("464 : flottes", flotte_juste(c, "camp_joueur") and flotte_juste(c, "camp_ordi"))
        c.photo("bataille")


def records(dossier, temporaire):
    contenu = fichier([partie("NICO", 0, 47, 7, 21), partie("", 1, 38, 12, 5), partie("MARIE", 1, 100, 99, 59)])
    (temporaire / "records.cdt").write_bytes(cassette("BNRECORD.DAT", contenu, 0x4000, 0))
    with Cpc(photos=dossier and dossier / "records") as c:
        c.demarre()
        c(f'load "{(temporaire / "records.cdt").as_posix()}"')
        c.touches("F6", apres=40)
        c.touches("c", apres=40)
        c.touches("DOWN", "DOWN", "RETURN", apres=40)
        c.photo("consigne")
        c("tape play")
        c.touches("RETURN")
        controle("records : lus sur la cassette", c.message("CHARGES", "ABIME", "DISQUE_ERREUR", "ABSENT", trames=3000) == "CHARGES")
        controle("records : contenu", enregistrement(c) == contenu, enregistrement(c).hex())
        c.trames(40)
        c.photo("charges")
        c("tape stop")
        c.touches("s", apres=40)
        c.touches("RETURN", apres=40)
        c.touches("RETURN")
        controle("records : écrits sur la cassette", c.message("SAUVES", "DISQUE_ERREUR", trames=4000) == "SAUVES")
        c.touches("ESC", apres=40)
        controle("records : retour au titre", c.message("TITRE_BAS", trames=300) == "TITRE_BAS")


def main():
    dossier = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t, ThreadPoolExecutor(2) as fils:
        for r in [fils.submit(essai, dossier, Path(t)) for essai in (jeu, records)]:
            r.result()
    raise SystemExit(f"{len(echecs)} échec(s)" if echecs else 0)


if __name__ == "__main__":
    main()
