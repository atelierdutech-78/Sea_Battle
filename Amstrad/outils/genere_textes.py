"""Textes de la version Amstrad : ceux de l'Amiga, avec les touches et les disques du CPC.

Usage : genere_textes.py DOSSIER
Lit C64/outils/langues.py et Amiga/outils/genere_textes.py, puis écrit textes.asm.
Les textes sont compressés : un code de 128 à 255 remplace deux codes, eux-mêmes parfois compressés.
Les accents sont retirés dans toutes les langues. Codes : 32 à 95, comme en ASCII.
"""
import importlib.util
import sys
import unicodedata
from collections import Counter
from pathlib import Path

DEPOT = Path(__file__).resolve().parents[2]
MAXIMUM = 40


def charge(chemin, nom):
    spec = importlib.util.spec_from_file_location(nom, chemin)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


amiga = charge(DEPOT / "Amiga/outils/genere_textes.py", "textes_amiga")
langues = amiga.langues
RETIRES = {"AIDE_SOURIS", "AIDE_GAUCHE", "AIDE_DROIT", "DISQUE_DF0", "DISQUE_DF1", "DISQUE_DUR", "TITRE"}
# Anglais, français, espagnol, portugais, italien.
PROPRES = {
    "TITRE": ("SEA BATTLE", "LA BATAILLE NAVALE", "BATALLA NAVAL", "BATALHA NAVAL", "BATTAGLIA NAVALE"),
    "TITRE_BAS": ("JOYSTICK OR CURSOR KEYS, RETURN", "JOYSTICK OU CURSEURS, RETURN", "JOYSTICK O CURSOR, RETURN",
                  "JOYSTICK OU CURSOR, RETURN", "JOYSTICK O CURSORI, RETURN"),
    "LANGUE_BAS": ("JOYSTICK OR CURSOR KEYS, RETURN",) * 5,
    "MENU_BAS": ("CURSOR KEYS, RETURN   ESC=TITLE", "CURSEURS, RETURN   ESC=TITRE", "CURSOR, RETURN   ESC=INICIO",
                 "CURSOR, RETURN   ESC=INÍCIO", "CURSORI, RETURN   ESC=TITOLO"),
    "MODEM": ("NO MODEM: SERIAL INTERFACE REQUIRED", "PAS DE MODEM : INTERFACE SÉRIE REQUISE", "SIN MÓDEM: FALTA INTERFAZ SERIE",
              "SEM MODEM: FALTA INTERFACE SÉRIE", "NESSUN MODEM: SERVE INTERFACCIA SERIALE"),
    "MENU_AIDE": ("HELP", "AIDE", "AYUDA", "AJUDA", "AIUTO"),
    "AIDE_JOYSTICK": ("JOYSTICK",) * 5,
    "DISQUE_A": ("DISC A:", "DISQUETTE A:", "DISQUETE A:", "DISQUETE A:", "DISCHETTO A:"),
    "DISQUE_B": ("DISC B:", "DISQUETTE B:", "DISQUETE B:", "DISQUETE B:", "DISCHETTO B:"),
    "CASSETTE": ("CASSETTE", "CASSETTE", "CASETE", "CASSETE", "CASSETTA"),
    "ENREGISTRE": ("INSERT A TAPE, PRESS REC AND PLAY", "CASSETTE PRÊTE, APPUYEZ SUR REC ET PLAY", "PON UNA CINTA, PULSA REC Y PLAY",
                   "PONHA UMA FITA, CARREGUE REC E PLAY", "INSERISCI UNA CASSETTA, PREMI REC E PLAY"),
    "LECTURE": ("REWIND THE TAPE, PRESS PLAY", "REMBOBINEZ LA CASSETTE, APPUYEZ SUR PLAY", "REBOBINA LA CINTA, PULSA PLAY",
                "REBOBINE A FITA, CARREGUE PLAY", "RIAVVOLGI LA CASSETTA, PREMI PLAY"),
    "FICHIER": ("FILE: BNRECORD.DAT", "FICHIER : BNRECORD.DAT", "ARCHIVO: BNRECORD.DAT", "ARQUIVO: BNRECORD.DAT", "FILE: BNRECORD.DAT"),
    "DISQUE_ERREUR": ("DISC OR TAPE ERROR", "ERREUR DE DISQUE OU DE CASSETTE", "ERROR DE DISCO O DE CINTA", "ERRO DE DISCO OU DE FITA",
                      "ERRORE DEL DISCO O DELLA CASSETTA"),
    "ABSENT": ("NO RECORDS FILE HERE", "PAS DE FICHIER DE RECORDS ICI", "NO HAY ARCHIVO DE RECORDS AQUÍ", "SEM ARQUIVO DE RECORDES AQUI",
               "NESSUN FILE DEI RECORD QUI"),
}
# Textes du tableau de bord : 16 caractères de la petite police.
PANNEAU = {"LEGENDE_PA", "LEGENDE_CR", "LEGENDE_SM", "LEGENDE_TO", "LEGENDE_EAU", "LEGENDE_TOUCHE", "LEGENDE_STOP", "LEGENDE_REGLAGES"}


def table():
    communs = {cle: textes for cle, _, *textes in langues.TEXTES}
    cles = [c for c in amiga.CLES + [c for c in amiga.PROPRES if c not in amiga.CLES] if c not in RETIRES]
    t = {}
    for cle in cles + [c for c in PROPRES if c not in cles]:
        t[cle] = [sans_accent(x) for x in (PROPRES[cle] if cle in PROPRES else amiga.adapte(cle, communs.get(cle)))]
        for texte in t[cle]:
            assert len(texte) <= (13 if cle in ("LEGENDE_EAU", "LEGENDE_TOUCHE") else 16 if cle in PANNEAU else MAXIMUM), (cle, texte, len(texte))
    return t


def sans_accent(texte):
    return "".join(c for c in unicodedata.normalize("NFD", texte) if not unicodedata.combining(c))


def code(texte):
    s = [ord(c) for c in texte]
    assert all(32 <= o < 96 for o in s), texte
    return s


def compresse(textes):
    """Remplace 128 fois la paire la plus fréquente. Rend les paires et les textes."""
    paires = []
    while len(paires) < 128:
        nb = Counter()
        for t in textes:
            n = 0
            while n < len(t) - 1:
                nb[t[n], t[n + 1]] += 1
                n += 2 if t[n] == t[n + 1] and n + 2 < len(t) and t[n + 2] == t[n] else 1
        paire, fois = max(nb.items(), key=lambda i: (i[1], i[0]))
        if fois < 4:
            break
        nouveau = 128 + len(paires)
        paires.append(paire)
        for k, t in enumerate(textes):
            s, n = [], 0
            while n < len(t):
                if tuple(t[n:n + 2]) == paire:
                    s.append(nouveau)
                    n += 2
                else:
                    s.append(t[n])
                    n += 1
            textes[k] = s
    return paires, textes


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    t = table()
    # Un même texte n'est écrit qu'une fois.
    uniques = sorted({texte for textes in t.values() for texte in textes})
    clair = sum(len(u) + 1 for u in uniques)
    paires, codes = compresse([code(u) for u in uniques])
    s = ["; Fichier produit par outils/genere_textes.py. Ne pas le modifier à la main.", "", f"NB_LANGUES equ {len(langues.LANGUES)}",
         f"LANGUE_DEPART equ {langues.DEPART}", "", "; Numéro de chaque texte"]
    s += [f"T_{cle} equ {n}" for n, cle in enumerate(t)]
    assert len(t) < 255
    s += ["", "langues: dw " + ",".join(f"langue_{l.lower()}" for l in langues.LANGUES)]
    for n, l in enumerate(langues.LANGUES):
        s.append(f"langue_{l.lower()}:")
        mots = [f"t{uniques.index(textes[n])}" for textes in t.values()]
        s += ["    dw " + ",".join(mots[k:k + 16]) for k in range(0, len(mots), 16)]
    s += ["; Paires : codes 128 et suivants", "paires:"] + [f"    db {a},{b}" for a, b in paires]
    s += [f"t{n}: db " + ",".join(map(str, c + [0])) for n, c in enumerate(codes)]
    s += ["; Grands titres : deux mots par langue", "logos: dw " + ",".join(f"logo_{l.lower()}" for l in langues.LANGUES)]
    lettres = sorted({c for m in langues.MOTS.values() for mot in m for c in mot})
    for l in langues.LANGUES:
        s.append(f"logo_{l.lower()}: db " + ",".join(",".join(str(lettres.index(c)) for c in mot) + ",255" for mot in langues.MOTS[l]))
    s += ["; Lettres du grand titre : largeur, puis six lignes, bit 7 à gauche", "lettres_logo:"]
    for c in lettres:
        r = langues.LETTRES[c].split()
        s.append(f"    db {len(r[0])}," + ",".join("%" + x.replace("#", "1").replace(".", "0").ljust(8, "0") for x in r))
    (Path(sys.argv[1]) / "textes.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")
    print(f"textes : {len(t)} par langue, {clair} octets, {sum(len(c) + 1 for c in codes) + 256} après compression")


if __name__ == "__main__":
    main()
