"""Relie VICE et un Commodore 64 Ultimate par le modem, dans les deux sens.

Usage : essai_vice.py ADRESSE_DU_C64 ADRESSE_DU_PC [vice | c64]
Le dernier mot limite l'essai à un sens : la machine qui appelle.
Le programme en cours sur le C64 s'arrête. Aucun réglage n'est changé.
"""
import re
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

from essai_liaison import C64, PORT_MODEM, POS, TAMPON
from pont_modem import Pont, options_vice, trouve_vice

ICI = Path(__file__).resolve().parent
ASM = ICI.parent / "outils/assemble.py"
PORT_VICE = 25232


def assemble(source, sortie):
    r = subprocess.run([sys.executable, str(ASM), str(source), str(sortie), "all"],
                       capture_output=True, text=True)
    if r.returncode:
        raise SystemExit("ECHEC : assemblage\n" + r.stdout)
    return dict(re.findall(r"^(\w+) = \$([0-9A-F]{4})", r.stdout, re.M))


def lance_vice(prg, moniteur=None):
    args = [trouve_vice(), "-default", "-pal", "-sounddev", "dummy"] + options_vice(PORT_VICE)
    if moniteur:
        args += ["-moncommands", str(moniteur)]
    return subprocess.Popen(args + ["-autostartprgmode", "1", "-autostart", str(prg)],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def programme_appelant(tmp, numero):
    """Programme qui compose numero, envoie 100 lignes et compte les bonnes réponses."""
    source, prg = tmp / "auto.asm", tmp / "auto.prg"
    source.write_text(f'APPEL_AUTO = 1\n!source "{(ICI / "essai_liaison.asm").as_posix()}"\n'
                      f'numero:\n    !text "ATDT{numero}", 13, 0\n', encoding="utf-8")
    return prg, assemble(source, prg)


def bilan(v):
    """v : mémoire à partir de $C080."""
    print(f"      {v[0x0D]} bonnes réponses, {v[0x0E]} mauvaises, erreurs ACIA : {v[3]}")
    return v[0x0D] == 100 and v[0x0E] == 0


def vice_appelle(c, tmp):
    """VICE compose le numéro du C64, qui renvoie les lignes."""
    c.lance(ICI / "essai_liaison.prg")
    time.sleep(4)
    vu = tmp / "vu.bin"
    prg, labels = programme_appelant(tmp, f"{c.adresse}:{PORT_MODEM}")
    mon = tmp / "mon.txt"
    mon.write_text(f'trace exec {labels["auto_fini"]}\n'
                   f'command 1 "bsave \\"{vu.as_posix()}\\" 0 c080 c0ff"\n')
    proc = lance_vice(prg, mon)
    try:
        for _ in range(100):
            time.sleep(0.5)
            if vu.exists() and vu.stat().st_size == 128:
                return bilan(vu.read_bytes())
        print("      pas de fin après 50 s")
        return False
    finally:
        proc.kill()
        proc.wait()


def c64_appelle(c, tmp, pc):
    """Le C64 compose le numéro du pont. VICE décroche et renvoie les lignes."""
    prg, _ = programme_appelant(tmp, f"{pc}:{PORT_MODEM}")
    proc = lance_vice(ICI / "essai_liaison.prg")
    try:
        time.sleep(8)                       # démarrage de VICE et du programme
        c.lance(prg)
        # L'API lit la mémoire rarement : chaque lecture arrête le C64 un instant.
        time.sleep(25)
        for _ in range(4):
            v = c.lit(POS, 0x20)
            if v[0x0F] == 3:
                return bilan(v)
            time.sleep(8)
        print("      pas de fin. Vu par le C64 :", c.lit(TAMPON, 256).rstrip(b"\0")[-60:], v.hex())
        return False
    finally:
        proc.kill()
        proc.wait()


def main():
    c, pc = C64(sys.argv[1]), sys.argv[2]
    pont = Pont(pc, PORT_MODEM, PORT_VICE, autorise=c.adresse,
                journal=lambda *a: print("      [pont]", *a, flush=True))
    actif = True

    def boucle():
        while actif:
            pont.tour()

    fil = threading.Thread(target=boucle, daemon=True)
    fil.start()
    ok = True
    try:
        assemble(ICI / "essai_liaison.asm", ICI / "essai_liaison.prg")
        with tempfile.TemporaryDirectory() as tmp:
            for sens, nom, essai in (("vice", "VICE appelle le C64", lambda: vice_appelle(c, Path(tmp))),
                                     ("c64", "le C64 appelle VICE", lambda: c64_appelle(c, Path(tmp), pc))):
                if len(sys.argv) > 3 and sys.argv[3] != sens:
                    continue
                bon = essai()
                ok &= bon
                print("OK   " if bon else "ECHEC", nom, flush=True)
                time.sleep(2)
        print("      fin d'appel, vu par le C64 :", c.lit(TAMPON, 256).rstrip(b"\0")[-30:])
    finally:
        actif = False
        fil.join(2)
        pont.ferme()
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
