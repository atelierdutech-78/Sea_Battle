"""Teste les records dans VICE : tableau, sauvegarde sur une vraie image de disquette, puis rechargement.

Usage : verifie_records.py [dossier des captures]
Les fichiers sont lus et écrits avec c1541, livré avec VICE.
"""
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from verifie_parties import ligne
from verifie_placement import joue, touches
from verifie_tir import CASES, CODE, OPTIONS, tir
from vice import trouve_vice

C1541 = Path(trouve_vice()).with_name("c1541" + Path(trouve_vice()).suffix)
F2, RET, STOP = "\x89", "\r", "\x03"
DISQUE = (900, 0, 0)                            # le temps d'un accès au lecteur


def partie(nom="", gagnee=1, tirs=20, minutes=1, secondes=2):
    return nom.encode().ljust(8, b"\0") + bytes([gagnee, tirs, minutes, secondes, bool(nom), 0, 0, 0])


def fichier(parties, total=None):
    entete = (total or len(parties)).to_bytes(2, "big") + bytes([len(parties)])
    corps = b"".join(parties)
    return b"BNR1" + entete + bytes([sum(entete + corps) & 255]) + corps


def c1541(*args):
    return subprocess.run([str(C1541), *args], capture_output=True, text=True, errors="replace")


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    ok_global = True

    def note(nom, ok, detail=""):
        nonlocal ok_global
        ok_global &= bool(ok)
        print("OK   " if ok else "ECHEC", nom, detail)

    gagne = touches("\rR\r") + [(8, 0, 0)] + tir(4, 4) + [(90, 0, 0)] \
        + sum((tir(*c) for bateau in CASES for c in bateau), []) + [(10, 0, 0)] + touches(STOP) + [(10, 0, 0)]
    page = touches(F2) + [(10, 0, 0)]
    sauve = touches("S") + [(10, 0, 0)] + touches(RET) + [(10, 0, 0)] + touches(RET) + [DISQUE]
    charge = touches("C") + [(10, 0, 0)] + touches(RET) + [(10, 0, 0)] + touches(RET) + [DISQUE]
    trois = [partie("NICO", 0, 47, 7, 21), partie("", 1, 38, 12, 5), partie("MARIE", 1, 100, 99, 59)]
    beaucoup = [partie("", n % 2, 20 + n, n, n) for n in range(48)]
    abime = bytearray(fichier(trois))
    abime[20] ^= 4
    # Nom : touches, contenu de la disquette avant (None = vide, False = pas de disquette), autres options.
    essais = {
        "vide": (page + touches("S") + [(10, 0, 0)], None, ()),
        "tableau": (gagne + page, None, ()),
        "sauve": (gagne + page + sauve, None, ()),
        "existe": (gagne + page + sauve, fichier(trois), ()),
        "remplace": (gagne + page + sauve + touches(RET) + [DISQUE], fichier(trois), ()),
        "existe_stop": (gagne + page + sauve + touches(STOP) + [(20, 0, 0)], fichier(trois), ()),
        "charge": (page + charge, fichier(trois), ()),
        # Une partie jouée avant CHARGER reste, à la fin. Deux chargements ne la comptent pas deux fois.
        "charge_deux_fois": (gagne + page + charge + charge, fichier(trois), ()),
        "charge_plein": (gagne + page + charge, fichier(beaucoup, 1998), ()),
        "charge_plein_haut": (gagne + page + charge + touches("\x91\x91\x91\x91") + [(10, 0, 0)], fichier(beaucoup, 1998), ()),
        "charge_puis_sauve": (gagne + page + charge + sauve + touches(RET) + [DISQUE], fichier(trois), ()),
        "absent": (page + charge, None, ()),
        "abime": (page + charge, bytes(abime), ()),
        "autre_fichier": (page + charge, b"BONJOUR" * 300, ()),
        "sans_disquette": (page + charge, False, ()),
        "sans_lecteur": (page + touches("C") + [(10, 0, 0)] + touches("\x11\r") + [(10, 0, 0)] + touches(RET) + [DISQUE], None, ()),
        "protegee": (gagne + page + sauve, None, ("-attach8ro",)),
        "lecteurs": (gagne + page + touches("S") + [(10, 0, 0)], None, ()),
        "insere": (gagne + page + touches("S") + [(10, 0, 0)] + touches(RET) + [(10, 0, 0)], None, ()),
        # Après le lecteur, les bords et le jeu marchent de nouveau.
        "titre_apres": (page + charge + touches(RET) + [(20, 0, 0)], fichier(trois), ()),
        "aide_f2": (touches("\x85" + F2) + [(20, 0, 0)], None, ()),
    }

    with tempfile.TemporaryDirectory() as tmp:
        def lance(nom):
            etapes, contenu, options = essais[nom]
            d64 = Path(tmp) / f"{nom}.d64"
            if contenu is not False:
                c1541("-format", "essai,01", "d64", str(d64))
                if contenu is not None:
                    seq = Path(tmp) / f"{nom}.seq"
                    seq.write_bytes(contenu)
                    c1541(str(d64), "-write", str(seq), "bn-records,s")
                options = (*options, "-8", str(d64))
            jeu = joue(etapes, "records_" + nom, sortie, OPTIONS, CODE, False, plus=options)
            lu = Path(tmp) / f"{nom}.lu"
            if contenu is not False:
                c1541(str(d64), "-read", "bn-records,s", str(lu))
            return jeu, lu.read_bytes() if lu.is_file() else None
        with ThreadPoolExecutor(6) as pool:
            jeux = dict(zip(essais, pool.map(lance, essais)))

    ecran = {nom: jeu[0][1] for nom, jeu in jeux.items()}
    disque = {nom: jeu[1] for nom, jeu in jeux.items()}

    def message(nom, attendu):
        note(f"{nom} : message", ligne(ecran[nom], 24) == attendu, ligne(ecran[nom], 24))
    e = ecran["vide"]
    note("vide : tableau", ligne(e, 10).strip() == "AUCUNE PARTIE" and ligne(e, 18) == " 0 PARTIES   0 GAGNEES   0 PERDUES")
    message("vide", "AUCUNE PARTIE")
    e = ecran["tableau"]
    note("tableau : partie", ligne(e, 5)[:33] == "  1  ORDINATEUR  GAGNE       18  " and ligne(e, 5)[33:38] in ("00:13", "00:14"),
         ligne(e, 5))
    note("tableau : totaux et page", ligne(e, 18) == " 1 PARTIES   1 GAGNEES   0 PERDUES" and ligne(e, 20)[28:] == "PAGE 1/1")
    message("tableau", "HAUT, BAS : PAGE   STOP=RETOUR")
    note("lecteurs : choix", [ligne(ecran["lecteurs"], n).strip() for n in (2, 7, 9, 11)]
         == ["SAUVER LES RECORDS", "> DISQUETTE, LECTEUR 8", "DISQUETTE, LECTEUR 9", "RETOUR"])
    note("insère : textes", [ligne(ecran["insere"], n).strip() for n in (7, 9, 12, 14)] == [
         "INSEREZ VOTRE DISQUETTE DE SAUVEGARDE", "DEJA FORMATEE, PAS CELLE DU JEU", "DISQUETTE, LECTEUR 8", "FICHIER : BN-RECORDS"])

    message("sauve", "RECORDS SAUVES")
    s = disque["sauve"] or b""
    juste = len(s) == 24 and s == fichier([partie("", 1, 18, s[18], s[19])]) and s[18] == 0
    note("sauve : fichier", juste, s.hex())
    message("existe", "FICHIER DEJA LA   RETURN=REMPLACER")
    note("existe : rien n'est écrit", disque["existe"] == fichier(trois) and disque["existe_stop"] == fichier(trois))
    message("existe_stop", "HAUT, BAS : PAGE   STOP=RETOUR")
    message("remplace", "RECORDS SAUVES")
    note("remplace : fichier", len(disque["remplace"] or b"") == 24)

    lignes = ["  1  NICO        PERDU       47  07:21", "  2  ORDINATEUR  GAGNE       38  12:05",
              "  3  MARIE       GAGNE      100  99:59"]
    message("charge", "RECORDS CHARGES")
    note("charge : parties", [ligne(ecran["charge"], n) for n in (5, 6, 7, 8)] == [*lignes, ""], ligne(ecran["charge"], 5))
    e = ecran["charge_deux_fois"]
    note("charge deux fois : rien n'est perdu ni doublé", [ligne(e, n) for n in (5, 6, 7)] == lignes
         and ligne(e, 8).startswith("  4  ORDINATEUR  GAGNE       18") and ligne(e, 9) == "")
    e = ecran["charge_plein"]
    note("48 parties : la dernière page", ligne(e, 20)[28:] == "PAGE 4/4" and ligne(e, 16).startswith("999  ORDINATEUR  GAGNE       18")
         and ligne(e, 15).startswith("998  ORDINATEUR  GAGNE       67  47:47") and ligne(e, 18).startswith(" 48 PARTIES"), ligne(e, 16))
    e = ecran["charge_plein_haut"]
    note("48 parties : la première page", ligne(e, 20)[28:] == "PAGE 1/4" and ligne(e, 5) == "952  ORDINATEUR  GAGNE       21  01:01", ligne(e, 5))
    s = disque["charge_puis_sauve"] or b""
    message("charge_puis_sauve", "RECORDS SAUVES")
    note("charge puis sauve : fichier", len(s) == 72 and s == fichier([*trois, s[56:]]), s.hex())

    message("absent", "PAS DE RECORDS SUR CETTE DISQUETTE")
    message("abime", "CE FICHIER EST ABIME")
    message("autre_fichier", "CE FICHIER EST ABIME")
    for nom, statut in (("sans_disquette", "21"), ("sans_lecteur", ""), ("protegee", "26")):
        message(nom, "ERREUR DE DISQUETTE")
        note(f"{nom} : réponse du lecteur", ligne(ecran[nom], 22).strip().startswith(statut), ligne(ecran[nom], 22))
    for nom in ("titre_apres",):
        note(f"{nom} : menu", ligne(ecran[nom], 17).strip() == "F2  RECORDS" and ligne(ecran[nom], 19) == "    > F3  VOUS CONTRE L'ORDINATEUR")
    note("aide, puis F2", ligne(ecran["aide_f2"], 1).strip() == "RECORDS")
    raise SystemExit(0 if ok_global else 1)


if __name__ == "__main__":
    main()
