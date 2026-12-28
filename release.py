"""Prépare les fichiers d'une release GitHub dans dist/.

Usage : release.py
Compile le jeu C64, vérifie que le numéro de version est le même partout, puis écrit
le .prg, les archives du C64 et du serveur, et les sommes de contrôle de toute la release.
Les archives PC viennent de C64/pc/outils/paquet.py, lancé avant.
"""
import hashlib
import re
import subprocess
import sys
import zipfile
from pathlib import Path

RACINE = Path(__file__).resolve().parent
JEU = ["LISEZMOI.md", "bataille_navale.prg", "lance.bat", "lance.sh", "lance_reseau.bat", "lance_reseau.sh",
       "outils/vice.py", "reseau/pont_modem.py"]
SERVEUR = ["README.md", "PROTOCOLE.md", "compose.yaml", "Dockerfile", ".dockerignore",
           "lignes.py", "partie.py", "serveur.py", "tests/client.py", "tests/test_limites.py",
           "tests/test_regles.py", "tests/test_serveur.py"]


def controle_version(version):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise SystemExit(f"ERREUR : numéro de version incorrect : {version}")
    for nom, texte in (("Docker_Server/serveur.py", f'VERSION_LOGICIEL = "{version}"'),
                       ("Docker_Server/compose.yaml", f"image: bataille-navale-serveur:{version}\n"),
                       ("Docker_Server/README.md", f"Version {version}\n"), ("README.md", f"Version {version}\n"),
                       ("README.md", f"bataille-navale-c64-{version}.zip"),
                       ("Docker_Server/README.md", f"bataille-navale-serveur-{version}.zip"),
                       ("C64/pc/README.md", f"Version {version}\n"),
                       ("C64/pc/Cargo.toml", f'\nversion = "{version}"\n'),
                       ("C64/pc/Cargo.lock", f'name = "bataille-navale"\nversion = "{version}"\n'),
                       ("CHANGELOG.md", f"## {version}\n")):
        if texte not in (RACINE / nom).read_text(encoding="utf-8"):
            raise SystemExit(f"ERREUR : {nom} ne contient pas : {texte.strip()}")


def archive(chemin, dossier, fichiers):
    with zipfile.ZipFile(chemin, "w", zipfile.ZIP_DEFLATED) as z:
        for nom in fichiers:
            # Date fixe : le même contenu donne la même archive.
            info = zipfile.ZipInfo(f"{chemin.stem}/{nom}", (2026, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = (0o100755 if nom.endswith(".sh") else 0o100644) << 16
            z.writestr(info, (dossier / nom).read_bytes())


def main():
    version = (RACINE / "VERSION").read_text(encoding="utf-8").strip()
    controle_version(version)
    prg = RACINE / "C64/jeu/bataille_navale.prg"
    if subprocess.run([sys.executable, str(RACINE / "C64/jeu/outils/assemble.py"),
                       str(RACINE / "C64/jeu/bataille_navale.asm"), str(prg)]).returncode:
        raise SystemExit("ERREUR : compilation impossible.")
    dist = RACINE / "dist"
    dist.mkdir(exist_ok=True)
    sorties = [dist / f"bataille_navale-{version}.prg", dist / f"bataille-navale-c64-{version}.zip",
               dist / f"bataille-navale-serveur-{version}.zip"]
    sorties[0].write_bytes(prg.read_bytes())
    archive(sorties[1], RACINE / "C64/jeu", JEU)
    archive(sorties[2], RACINE / "Docker_Server", SERVEUR)
    sorties += sorted(dist.glob(f"bataille-navale-pc-{version}-*"))
    sommes = "".join(f"{hashlib.sha256(f.read_bytes()).hexdigest()}  {f.name}\n" for f in sorties)
    (dist / "SHA256SUMS.txt").write_bytes(sommes.encode())
    print(f"Version {version} :")
    for f in sorties + [dist / "SHA256SUMS.txt"]:
        print(f"  dist/{f.name}  {f.stat().st_size} octets")


if __name__ == "__main__":
    main()
