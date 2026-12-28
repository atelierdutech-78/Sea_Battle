"""Enregistre les sons du jeu dans VICE et mesure le signal.

Usage : verifie_son.py [dossier des enregistrements]
"""
import array
import sys
import tempfile
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from verifie_ordinateur import CODE_DEFAITE
from verifie_placement import joue, touches
from verifie_tir import CASES, CODE, OPTIONS, tir

ATTENTE = 150               # interruptions à 60 Hz après l'action


def volumes(fichier):
    """Écart type du signal par tranche de 50 ms, du début à la fin."""
    with wave.open(str(fichier)) as w:
        n, voies = w.getframerate() // 20, w.getnchannels()
        ech = array.array("h", w.readframes(w.getnframes()))[::voies]
    r = []
    for i in range(0, len(ech) - n, n):
        t = ech[i:i + n]
        m = sum(t) / n
        r.append((sum((v - m) ** 2 for v in t) / n) ** 0.5)
    return r


def salves(v):
    """Sons séparés par 0,3 s de silence : (durée en s, volume maximal)."""
    r, courant, vide = [], [], 0
    for x in v + [0] * 6:
        if x > 60:
            courant += [0] * vide * bool(courant) + [x]
            vide = 0
        else:
            vide += 1
            if vide == 6 and courant:
                r.append((len(courant) / 20, max(courant)))
                courant = []
    return r


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    prefixe = touches("R\r") + [(60, 0, 0)]
    fin = [(ATTENTE, 0, 0)]
    toutes = [c for b in CASES for c in b]
    essais = {
        "silence": [(200, 0, 0)],
        "pose": touches("\r") + fin,
        "refus": touches("\r") + [(60, 0, 0)] + touches("\r") + fin,
        "eau": prefixe + tir(2, 2) + [(60, 0, 0)],
        "touche": prefixe + tir(0, 0) + fin,
        "coule": prefixe + tir(0, 9) + tir(1, 9) + fin,
        "gagne": prefixe + sum((tir(*c) for c in toutes[:-1]), []) + [(120, 0, 0)] + tir(*toutes[-1]) + fin,
    }
    perdu = prefixe + tir(2, 2) + [(420, 0, 0)] + tir(3, 2) + [(420, 0, 0)]
    with ThreadPoolExecutor(8) as pool:
        jeux = {n: pool.submit(joue, s, f"son_{n}", sortie, OPTIONS, CODE, True, sortie / f"{n}.wav")
                for n, s in essais.items()}
        jeux["perdu"] = pool.submit(joue, perdu, "son_perdu", sortie, "TEST_FLOTTE = 1\nTEST_STOP = 1",
                                    CODE_DEFAITE, True, sortie / "perdu.wav")
        jeux = {n: f.result() for n, f in jeux.items()}
    # Durée attendue du dernier son, en secondes, relâchement compris.
    durees = {"silence": None, "pose": (0.1, 0.5), "refus": (0.1, 0.6), "eau": (0.3, 1.5), "touche": (0.2, 1.5),
              "coule": (0.8, 2.2), "gagne": (1.2, 2.5), "perdu": (2.3, 3.3)}     # « coulé » se colle à « perdu »
    numeros = {"pose": 0, "refus": 1, "eau": 2, "touche": 3, "coule": 4, "gagne": 5, "perdu": 6}
    ok = True
    for nom in jeux:
        v = volumes(sortie / f"{nom}.wav")
        s = salves(v[20:])                  # première seconde : clic au démarrage de VICE
        if durees[nom] is None:
            bon, detail = not s, "aucun son"
        else:
            duree, fort = s[-1] if s else (0, 0)
            bon = durees[nom][0] <= duree <= durees[nom][1] and fort > 300 and max(v[-5:]) < 60
            detail = f"{len(s)} son(s), le dernier dure {duree:.2f} s, volume {fort:.0f}"
            bon = bon and jeux[nom][0][0x278] == numeros[nom]
        bon = bon and jeux[nom][0][0x279] == 0
        ok &= bon
        print("OK   " if bon else "ECHEC", nom, ":", detail)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
