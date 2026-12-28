"""Lance bataille_navale.prg dans VICE et compare la mémoire avec BATAILLE_NAVALE_C64.md.

Usage : verifie_ecran.py [dossier de la capture]
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from genere_donnees import RACINE, lire_spec
from vice import trouve_chargen, trouve_vice

ZONES = [("ram", 0x0400, 1000), ("ram", 0x3800, 2048), ("io", 0xD800, 1000), ("io", 0xD000, 0x30)]


def assemble(prg):
    """Assemble le source et renvoie les adresses des repères ecran_pret et titre_pret."""
    r = subprocess.run([sys.executable, str(RACINE / "outils/assemble.py"),
                        str(RACINE / "bataille_navale.asm"), str(prg), "all"],
                       capture_output=True, text=True)
    m = dict(re.findall(r"^(\w+) = \$([0-9A-F]{4})", r.stdout, re.M))
    if r.returncode or not {"ecran_pret", "titre_pret"} <= m.keys():
        raise SystemExit("ECHEC : assemblage\n" + r.stdout + r.stderr)
    return m["ecran_pret"], m["titre_pret"]


def main():
    cars, ecran, couleurs = lire_spec()
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    capture = sortie / "ecran_vice.png"
    capture.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        prg = tmp / "bataille_navale.prg"
        adresse, titre = assemble(prg)
        # Un point de trace par commande : VICE les exécute dans l'ordre.
        commandes = []
        for i, (banque, debut, taille) in enumerate(ZONES):
            commandes += [f"bank {banque}",
                          f'bsave \\"{(tmp / f"z{i}.bin").as_posix()}\\" 0 {debut:04x} {debut + taille - 1:04x}']
        script = [f"trace exec {adresse}" for _ in commandes]
        script += [f'command {n} "{c}"' for n, c in enumerate(commandes, 1)]
        # Écran titre : RETURN déposé dans la file des touches.
        n = len(commandes)
        script += [f"trace exec {titre}"] * 2
        script += [f'command {n + 1} "> 0277 0d"', f'command {n + 2} "> 00c6 01"']
        (tmp / "mon.txt").write_text("\n".join(script) + "\n")
        r = subprocess.run([
            trouve_vice(), "-default", "-pal", "-warp", "-sounddev", "dummy",
            "-moncommands", str(tmp / "mon.txt"), "-limitcycles", "12000000",
            "-exitscreenshot", capture.as_posix(),
            "-autostartprgmode", "1", "-autostart", str(prg)],
            capture_output=True, text=True, errors="replace", timeout=50)
        try:
            vu = [(tmp / f"z{i}.bin").read_bytes() for i in range(len(ZONES))]
        except FileNotFoundError as e:
            raise SystemExit(f"ECHEC : {e}\n{r.stdout[-1500:]}")

    vu_ecran, vu_cars, vu_coul, vic = vu
    attendu_cars = bytearray(trouve_chargen().read_bytes()[:2048])
    for code, _, octets in cars:
        attendu_cars[code * 8:code * 8 + 8] = bytes(octets)
        attendu_cars[(code + 128) * 8:(code + 128) * 8 + 8] = bytes(o ^ 255 for o in octets)
    controles = {
        "codes écran (1000)": vu_ecran == bytes(v for l in ecran for v in l),
        "couleurs (1000)": bytes(v & 15 for v in vu_coul) == bytes(v for l in couleurs for v in l),
        "jeu de caractères (2048)": vu_cars[:-1] == bytes(attendu_cars[:-1])
        and vu_cars[-1] in (0, attendu_cars[-1]),      # $3FFF : à 0 pendant les bords ouverts
        "fond 6, bordure 6": (vic[0x21] & 15, vic[0x20] & 15) == (6, 6),
        "$D018 : écran $0400, caractères $3800": vic[0x18] & 0xFE == 0x1E,
    }
    for nom, ok in controles.items():
        print("OK   " if ok else "ECHEC", nom)
    print("Capture :", capture if capture.exists() else "absente")
    return 0 if all(controles.values()) else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
