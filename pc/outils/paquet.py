"""Compile la version PC et écrit son archive dans dist/.

Usage : paquet.py CIBLE [CIBLE]
Exemples de cibles : x86_64-pc-windows-msvc, aarch64-pc-windows-msvc, x86_64-unknown-linux-gnu.
Deux cibles « apple-darwin » donnent une seule application, pour puce Apple et Intel,
en archive .zip et en installateur .pkg.
Les deux cibles Windows ensemble donnent en plus un seul installateur, si Inno Setup est là (variable ISCC, PATH ou dossiers habituels).
"""
import io
import json
import os
import platform
import plistlib
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile
from pathlib import Path

PC = Path(__file__).resolve().parent.parent
DIST = PC.parent / "dist"
VERSION = (PC.parent / "VERSION").read_text(encoding="utf-8").strip()
IDENTIFIANT = "fr.bataille-navale.c64"
DATE = (2026, 1, 1, 0, 0, 0)
NOMS = {"x86_64-pc-windows-msvc": "windows-x64", "aarch64-pc-windows-msvc": "windows-arm64",
        "x86_64-unknown-linux-gnu": "linux-x64", "aarch64-unknown-linux-gnu": "linux-arm64"}


def compile_cible(cible):
    """Rend le chemin du programme."""
    r = subprocess.run(["cargo", "build", "--release", "--locked", "--bin", "bataille-navale", "--target", cible,
                        "--message-format=json-render-diagnostics"], cwd=PC, stdout=subprocess.PIPE)
    if r.returncode:
        raise SystemExit(f"ERREUR : compilation impossible pour {cible}.")
    messages = [json.loads(ligne) for ligne in r.stdout.splitlines()]
    return Path([m["executable"] for m in messages if m.get("executable")][-1])


def application_mac(programmes, dossier):
    """Fichiers de l'application macOS, signée sans certificat."""
    app = dossier / "Sea-Battle.app"
    binaire = app / "Contents/MacOS/Sea-Battle"
    binaire.parent.mkdir(parents=True)
    subprocess.run(["lipo", "-create", "-output", binaire, *programmes], check=True)
    ressources = app / "Contents/Resources"
    ressources.mkdir()
    (ressources / "SeaBattle.icns").write_bytes((PC.parent / "icons/macos/SeaBattle.icns").read_bytes())
    (app / "Contents/Info.plist").write_bytes(plistlib.dumps({
        "CFBundleName": "Sea Battle", "CFBundleDisplayName": "Sea Battle",
        "CFBundleIdentifier": IDENTIFIANT, "CFBundleExecutable": "Sea-Battle",
        "CFBundleIconFile": "SeaBattle", "CFBundlePackageType": "APPL",
        "CFBundleVersion": VERSION, "CFBundleShortVersionString": VERSION,
        "LSMinimumSystemVersion": "11.0", "NSHighResolutionCapable": True,
        "NSLocalNetworkUsageDescription": "Le jeu se connecte au serveur de bataille navale de votre réseau."}))
    subprocess.run(["codesign", "--force", "--sign", "-", app], check=True)
    return {f.relative_to(dossier).as_posix(): f.read_bytes() for f in app.rglob("*") if f.is_file()}


def installateur_mac(racine, tmp, chemin, architectures):
    """Installateur non signé, qui place l'application dans /Applications."""
    # Non déplaçable : sinon macOS met à jour une copie trouvée ailleurs au lieu d'installer dans /Applications.
    (tmp / "composants.plist").write_bytes(plistlib.dumps([{
        "RootRelativeBundlePath": "Sea-Battle.app", "BundleIsRelocatable": False,
        "BundleIsVersionChecked": False, "BundleOverwriteAction": "upgrade"}]))
    # Sans « arch », macOS demande Rosetta sur puce Apple.
    (tmp / "produit.plist").write_bytes(plistlib.dumps({"os": ["11.0"], "arch": architectures}))
    subprocess.run(["pkgbuild", "--root", racine, "--component-plist", tmp / "composants.plist",
                    "--identifier", IDENTIFIANT, "--version", VERSION, "--install-location", "/Applications",
                    tmp / "Sea-Battle.pkg"], check=True)
    subprocess.run(["productbuild", "--product", tmp / "produit.plist", "--package", tmp / "Sea-Battle.pkg",
                    chemin], check=True)
    print(f"dist/{chemin.name}  {chemin.stat().st_size} octets")


def installateur_windows(programmes):
    """Un seul installateur non signé, pour Intel, AMD et ARM."""
    dossiers = [Path(os.environ.get(v, "")) / d for v, d in (("LOCALAPPDATA", "Programs"), ("ProgramFiles(x86)", ""), ("ProgramFiles", ""))]
    iscc = os.environ.get("ISCC") or shutil.which("iscc") or next(
        (str(d / "Inno Setup 6/ISCC.exe") for d in dossiers if (d / "Inno Setup 6/ISCC.exe").is_file()), None)
    if not iscc:
        print("Inno Setup est introuvable : pas d'installateur Windows. Voir https://jrsoftware.org/isinfo.php")
        return
    nom = f"Sea-Battle-pc-{VERSION}-windows-setup"
    if subprocess.run([iscc, "/Qp", f"/DVERSION={VERSION}", f"/DX64={programmes['windows-x64']}", f"/DARM64={programmes['windows-arm64']}",
                       f"/DSORTIE={nom}", f"/O{DIST}", str(PC / "outils/installateur.iss")]).returncode:
        raise SystemExit("ERREUR : installateur Windows impossible.")
    print(f"dist/{nom}.exe  {(DIST / nom).with_name(nom + '.exe').stat().st_size} octets")


def ecrit(chemin, fichiers):
    racine = chemin.name.removesuffix(".zip").removesuffix(".tar.gz")

    def droits(nom):
        return 0o644 if nom.endswith((".md", ".plist", ".icns", "CodeResources")) else 0o755

    if chemin.suffix == ".zip":
        with zipfile.ZipFile(chemin, "w", zipfile.ZIP_DEFLATED) as z:
            for nom, octets in fichiers.items():
                info = zipfile.ZipInfo(f"{racine}/{nom}", DATE)
                info.create_system, info.compress_type = 3, zipfile.ZIP_DEFLATED
                info.external_attr = (0o100000 | droits(nom)) << 16
                z.writestr(info, octets)
    else:
        with tarfile.open(chemin, "w:gz") as t:
            for nom, octets in fichiers.items():
                info = tarfile.TarInfo(f"{racine}/{nom}")
                info.size, info.mode = len(octets), droits(nom)
                t.addfile(info, io.BytesIO(octets))
    print(f"dist/{chemin.name}  {chemin.stat().st_size} octets")


def main():
    cibles = sys.argv[1:]
    mac = [c for c in cibles if c.endswith("apple-darwin")]
    if not cibles or mac and (mac != cibles or platform.system() != "Darwin") or set(cibles) - set(mac) - set(NOMS):
        raise SystemExit(__doc__)
    DIST.mkdir(exist_ok=True)
    notice = {"LISEZMOI.md": (PC / "LISEZMOI.md").read_bytes()}
    if mac:
        with tempfile.TemporaryDirectory() as tmp:
            racine = Path(tmp) / "racine"
            fichiers = application_mac([compile_cible(c) for c in mac], racine)
            installateur_mac(racine, Path(tmp), DIST / f"Sea-Battle-pc-{VERSION}-macos.pkg",
                             [c.split("-")[0].replace("aarch64", "arm64") for c in mac])
        ecrit(DIST / f"Sea-Battle-pc-{VERSION}-macos.zip", {**fichiers, **notice})
        return
    programmes = {}
    for cible in cibles:
        programme = programmes[NOMS[cible]] = compile_cible(cible)
        suffixe = "zip" if "windows" in cible else "tar.gz"
        ecrit(DIST / f"Sea-Battle-pc-{VERSION}-{NOMS[cible]}.{suffixe}",
              {f"Sea-Battle{programme.suffix}": programme.read_bytes(), **notice})
    if {"windows-x64", "windows-arm64"} <= set(programmes):
        installateur_windows(programmes)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
