"""Teste les records de la version Amiga dans FS-UAE : tableau, sauvegarde et rechargement, sur disquette et disque dur.

Usage : verifie_records.py [DOSSIER]
DOSSIER reçoit les photos en PNG. Les disquettes sont de vraies images ADF, relues après l'essai.
"""
import struct
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import verifie_jeu as v
from construit import genere
from disquette import RACINE as BLOC_RACINE, Disquette, hache
from genere_graphismes import png
from verifie_jeu import A, B, BAS, C, D, E, ESC, ESPACE, HAUT, J, PHOTO, PHOTO_ICI, RET, attend, controle, souris, tir

F6, S, F, G, L = 0x55, 0x21, 0x23, 0x24, 0x28
NOM = "BN-RECORDS"
FLOTTE = [(A, 1), (A, 2), (A, 3), (A, 4), (A, 5), (C, 1), (D, 1), (E, 1), (F, 1), (C, 3), (C, 4), (C, 5), (E, 5), (F, 5), (G, 5),
          (J, 9), (J, 10)]
# Une partie gagnée en 17 tirs, puis le titre.
GAGNE = [RET, 0x13, RET, *(k for c in FLOTTE for k in tir(*c)), *attend(60), ESC, *attend(10)]
FIN = [ESC, *attend(10), ESC]                               # du tableau au titre, puis au système


def partie(nom="", gagnee=1, tirs=20, minutes=1, secondes=2):
    return nom.encode().ljust(8, b"\0") + bytes([gagnee, tirs, minutes, secondes, bool(nom), 0, 0, 0])


def fichier(parties, total=None):
    entete = (total or len(parties)).to_bytes(2, "big") + bytes([len(parties)])
    corps = b"".join(parties)
    return b"BNR1" + entete + bytes([sum(entete + corps) & 255]) + corps


def adf(contenu=None):
    d = Disquette("Sauvegarde")
    if contenu:
        d.fichier(NOM, contenu)
    image = bytearray(d.image(b""))
    image[4:12] = bytes(8)                                  # pas amorçable
    return bytes(image)


def lit_adf(image):
    """Rend le fichier des records, ou None. Contrôle aussi que le plan des blocs est valide."""
    def mot(bloc, place):
        return struct.unpack_from(">I", image, 512 * bloc + place)[0]
    assert mot(BLOC_RACINE, 312) == 0xFFFFFFFF, "disquette non validée"
    n = mot(BLOC_RACINE, 24 + 4 * hache(NOM))
    while n and image[512 * n + 433:512 * n + 433 + image[512 * n + 432]] != NOM.encode():
        n = mot(n, 496)
    if not n:
        return None
    blocs = [mot(n, 24 + 4 * (71 - k)) for k in range(mot(n, 8))]
    sortie = b"".join(image[512 * b + 24:512 * b + 24 + mot(b, 12)] for b in blocs)
    assert len(sortie) == mot(n, 324)
    return sortie


TROIS = [partie("NICO", 0, 47, 7, 21), partie("", 1, 38, 12, 5), partie("MARIE", 1, 100, 99, 59)]
PLEIN = [partie("", n % 2, 20 + n, n, n) for n in range(48)]
ABIME = bytearray(fichier(TROIS))
ABIME[20] ^= 4
# Nom : commandes, disquette de DF0: (None = lecteur vide), fichiers du disque dur, autres options.
ESSAIS = {
    "dur": ([F6, PHOTO_ICI, S, PHOTO_ICI, ESC, *attend(10), *GAGNE, F6, S, PHOTO_ICI, BAS, BAS, RET, PHOTO_ICI,
             C, BAS, BAS, RET, PHOTO_ICI, *FIN], None, {}, ()),
    "neuve": ([*GAGNE, F6, C, RET, RET, PHOTO_ICI, S, RET, PHOTO_ICI, RET, PHOTO_ICI, *FIN], adf(), {}, ()),
    # Une partie jouée avant CHARGER reste, à la fin. Puis SAUVER remplace le fichier après un accord.
    "ajoute": ([*GAGNE, F6, C, RET, RET, PHOTO_ICI, C, RET, RET, PHOTO_ICI, S, RET, RET, PHOTO_ICI, RET, PHOTO_ICI, *FIN],
               adf(fichier(TROIS)), {}, ()),
    "annule": ([*GAGNE, F6, S, RET, RET, ESC, PHOTO_ICI, *FIN], adf(fichier(TROIS)), {}, ()),
    "plein": ([*GAGNE, F6, L, BAS, BAS, RET, PHOTO_ICI, HAUT, HAUT, HAUT, HAUT, PHOTO_ICI, BAS,
               *souris(240, 191), 0xF3, PHOTO_ICI, *souris(130, 191), 0xF3, PHOTO_ICI, ESC, *FIN], None,
              {NOM: fichier(PLEIN, 1998)}, ()),
    "abime": ([F6, C, RET, RET, PHOTO_ICI, C, BAS, RET, RET, PHOTO_ICI, C, BAS, BAS, RET, PHOTO_ICI, *FIN], adf(bytes(ABIME)), {}, ()),
}


def essaie(nom, programme, dossier):
    _, image, dur, plus = ESSAIS[nom]
    dur = dict(dur)
    options = ["--warp_mode=1", *plus]
    chemin = dossier / f"{nom}.adf"
    if image:
        chemin.write_bytes(image)
        options += [f"--floppy_drive_0={chemin}", "--writable_floppy_images=1"]
    s, fini = v.lance(programme, delai=55, plus=options, disque_dur=dur)
    return s, fini, chemin.read_bytes() if image else None, dur.get(NOM)


def main():
    genere()
    programmes = {nom: v.programme_essai([RET, *attend(20), *e[0], 0xFF]) for nom, e in ESSAIS.items()}
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t, ThreadPoolExecutor(6) as fils:
        r = dict(zip(ESSAIS, fils.map(lambda n: essaie(n, programmes[n], Path(t)), ESSAIS)))
    for nom, (commandes, *_) in ESSAIS.items():
        s, fini, _, _ = r[nom]
        photos = commandes.count(PHOTO_ICI)
        controle(f"{nom} : le jeu rend la main au système", fini)
        controle(f"{nom} : toutes les photos sont là", len(s) == PHOTO * photos, f"{len(s) / PHOTO:g} sur {photos}")
        if len(sys.argv) > 1:
            Path(sys.argv[1]).mkdir(parents=True, exist_ok=True)
            for k in range(len(s) // PHOTO):
                png(Path(sys.argv[1]) / f"{nom}_{k + 1}.png", v.developpe(s[k * PHOTO:k * PHOTO + PHOTO]), lambda c, y: c)

    def seule(s):
        """Une seule partie contre l'ordinateur, gagnée en 17 tirs."""
        return bool(s) and len(s) == 24 and s == fichier([partie("", 1, 17, s[18], s[19])]) and s[18] == 0 and s[19] > 0
    s = r["dur"][3]
    controle("disque dur : fichier", seule(s), (s or b"").hex())
    for nom, juste in (("neuve", seule), ("ajoute", lambda s: s and len(s) == 72 and s == fichier([*TROIS, s[56:]]) and s[65] == 17),
                       ("annule", lambda s: s == fichier(TROIS))):
        try:
            s = lit_adf(r[nom][2])
            controle(f"{nom} : fichier de la disquette", juste(s), (s or b"").hex())
        except AssertionError as e:
            controle(f"{nom} : fichier de la disquette", False, str(e))
    controle("fichier du disque dur inchangé après CHARGER", r["plein"][3] == fichier(PLEIN, 1998))
    raise SystemExit(1 if v.echecs else 0)


if __name__ == "__main__":
    main()
