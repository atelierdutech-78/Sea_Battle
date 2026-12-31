"""Joue des parties complètes dans konCePCja, sans fenêtre : pages, victoire, défaite, réglages, records sur disquette.

Usage : verifie_jeu.py [DOSSIER]
DOSSIER reçoit les photos en PNG.
"""
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from construit import RACINE
from disquette import lit_fichier
from pilote import Cpc, controle, echecs

TAILLES = (5, 4, 3, 3, 2)


def flotte_juste(c, camp):
    """Cinq bateaux entiers, alignés, sans chevauchement, et en accord avec leurs tables."""
    f = c.lit(camp, 221)
    cases = {}
    for n, t in enumerate(TAILLES):
        x, y, s = f[200 + n], f[205 + n], f[210 + n]
        for k in range(t):
            p = (x + k * (1 - s), y + k * s)
            if max(p) > 9 or p in cases:
                return False
            cases[p] = n + 1
    return all(f[y * 10 + x] == cases.get((x, y), 0) for y in range(10) for x in range(10))


def tire(c, x, y):
    ligne = "ABCDEFGHIJ"[y]
    c.touches("SHIFT+" + ligne if ligne in "AD" else ligne.lower(), "1234567890"[x], "RETURN", apres=4)


def commence(c):
    """Du titre au premier tour du joueur, avec une flotte au hasard."""
    c.touches("F2", apres=30)
    c.message("PLACE_PA")
    c.photo("placement")
    c.touches("r")
    c.message("PRETE")
    c.photo("flotte")
    c.touches("RETURN")
    return c.message("A_VOUS")


def cases(c, pleines):
    f = c.lit("camp_ordi", 200)
    return [(n % 10, n // 10) for n in range(100) if bool(f[n]) == pleines and not f[100 + n]]


def enregistrement(c):
    n = c.lit("rec_image", 8)[6]
    return c.lit(c.symboles["rec_image"], 8 + 16 * n)


def gagne(dossier, temporaire):
    with Cpc(photos=dossier and dossier / "gagne") as c:
        disque = temporaire / "jeu.dsk"
        shutil.copy(RACINE / "Sea-Battle.dsk", disque)
        controle("le jeu démarre depuis la disquette", c.demarre(disque) == "TITRE_BAS")
        c.trames(20)
        c.photo("titre")
        for touche, nom in (("F1", "aide"), ("F5", "reglages"), ("F6", "records"), ("F3", "reseau")):
            c.touches(touche, apres=40)
            c.photo(nom)
            c.touches("ESC", apres=40)
            controle(f"page {nom} : retour au titre", c.message("TITRE_BAS", trames=200) == "TITRE_BAS")
        controle("la bataille commence", commence(c) == "A_VOUS")
        controle("flotte du joueur", flotte_juste(c, "camp_joueur"))
        controle("flotte de l'ordinateur", flotte_juste(c, "camp_ordi"))
        x, y = cases(c, False)[0]
        tire(c, x, y)
        controle("tir à l'eau : l'ordinateur joue", c.message("VISE") == "VISE")
        c.photo("ordinateur")
        controle("l'ordinateur rend la main", c.message("A_VOUS", trames=8000) == "A_VOUS")
        controle("l'ordinateur a tiré", sum(map(bool, c.lit("camp_joueur", 200)[100:])) >= 1)
        c.touches("SPACE", apres=20)
        c.photo("ma_flotte")
        c.touches("SPACE", apres=20)
        buts = cases(c, True)
        for n, but in enumerate(buts):
            if n == 8:                                      # les réglages pendant la bataille
                avant = c.lit(0xC000, 0x4000)
                c.photo("bataille")
                c.touches("F5", apres=40)
                c.photo("reglages_bataille")
                c.touches("DOWN", "DOWN", "RETURN", apres=10)
                controle("réglage de la mer", c.lit("sans_mer") == 1)
                c.touches("RETURN", "ESC", apres=60)
                controle("la bataille revient à l'identique", c.lit(0xC000, 0x4000) == avant)
            tire(c, *but)
            c.message("COULE_PA", "COULE_CR", "COULE_SM", "COULE_TO", "TOUCHE")
            c.trames(40)
            controle(f"tir {n + 1} au but", c.lit(c.symboles["camp_ordi"] + 220) == 16 - n)
        controle("écran de victoire", c.message("FIN") == "FIN" and c.lit("fin_camp") == 1)
        c.trames(40)
        c.photo("gagne")
        c.touches("SPACE", apres=30)
        c.photo("autre_flotte")
        r = enregistrement(c)
        controle("record de la victoire", len(r) == 24 and r[16:18] == bytes((1, 18)), r.hex())
        c.touches("ESC", apres=40)
        c.touches("F6", apres=40)
        c.photo("tableau")
        # La page de chargement d'un fichier absent, puis la sauvegarde.
        c.touches("c", apres=30)
        c.photo("choix")
        c.touches("RETURN", apres=30)
        c.photo("inserez")
        c.touches("RETURN")
        controle("chargement : pas de fichier", c.message("ABSENT", trames=1500) == "ABSENT")
        c.touches("s", "RETURN", "RETURN", apres=30)
        controle("sauvegarde sur disquette", c.message("SAUVES", "DISQUE_ERREUR", trames=3000) == "SAUVES")
        c.trames(60)
        c.photo("sauve")
        controle("les effets et la musique reprennent", c.lit("son_joue") == 2)
        c("disk save A " + f'"{(temporaire / "lu.dsk").resolve().as_posix()}"')
        f = lit_fichier((temporaire / "lu.dsk").read_bytes(), "BNRECORD.DAT") or b""
        r = enregistrement(c)
        controle("fichier des records", f[128:128 + len(r)] == r and sum(r[4:7] + r[8:]) & 255 == r[7], f[:160].hex())
        c.touches("s", "RETURN", "RETURN", apres=30)
        controle("un fichier est déjà là", c.message("EXISTE", "DISQUE_ERREUR", trames=3000) == "EXISTE")
        c.photo("existe")
        c.touches("RETURN")
        controle("remplacement du fichier", c.message("SAUVES", "DISQUE_ERREUR", trames=3000) == "SAUVES")
        c.touches("c", "RETURN", "RETURN", apres=30)
        controle("chargement", c.message("CHARGES", "ABIME", "DISQUE_ERREUR", "ABSENT", trames=3000) == "CHARGES")
        controle("mêmes records après le chargement", enregistrement(c)[4:7] == r[4:7] and enregistrement(c)[8:] == r[8:])
        c.trames(40)
        c.photo("charge")
        c.touches("ESC", apres=40)
        controle("retour au titre", c.message("TITRE_BAS", trames=300) == "TITRE_BAS")


def perd(dossier, _):
    with Cpc(photos=dossier and dossier / "perd") as c:
        c.demarre()
        c.touches("F5", "DOWN", "DOWN", "DOWN", "RETURN", "ESC", apres=30)     # sans animation des tirs
        controle("réglage des tirs", c.lit("sans_tir") == 1)
        commence(c)
        tours, juste = 0, True
        while c.lit(c.symboles["camp_joueur"] + 220) and tours < 83:
            tire(c, *cases(c, False)[0])
            tours += 1
            if c.message("A_VOUS", "FIN", trames=20000) == "FIN":
                break
        controle("l'ordinateur gagne", c.lit("fin_camp") == 0 and c.message("FIN") == "FIN", f"{tours} tours")
        t = c.lit("camp_joueur", 200)
        controle("l'ordinateur a touché les 17 cases", all(t[100 + n] == 2 for n in range(100) if t[n]) and juste)
        c.trames(40)
        c.photo("perdu")
        c.touches("RETURN", apres=60)
        controle("nouvelle partie", c.message("PLACE_PA") == "PLACE_PA")


def main():
    dossier = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t, ThreadPoolExecutor(2) as fils:
        for r in [fils.submit(essai, dossier, Path(t)) for essai in (gagne, perd)]:
            r.result()
    raise SystemExit(f"{len(echecs)} échec(s)" if echecs else 0)


if __name__ == "__main__":
    main()
