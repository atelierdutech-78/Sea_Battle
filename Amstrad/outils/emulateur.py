"""Trouve l'émulateur konCePCja et ouvre le jeu dedans.

Usage : emulateur.py [464|6128] [IMAGE]
Ordre : variable KONCEPCJA (chemin de koncepcja), PATH, puis dossiers habituels.
Le 6128 ouvre la disquette, le 464 la cassette.
"""
import glob
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
DOSSIERS = [str(Path.home() / "Games/konCePCja/**/koncepcja.exe"), str(Path.home() / "Games/scratchpad/emu/koncepcja.exe"),
            str(Path.home() / "AppData/Local/Programs/konCePCja/**/koncepcja.exe"),
            r"C:\Program Files*\konCePCja\**\koncepcja.exe", "/Applications/konCePCja.app/Contents/MacOS/koncepcja",
            "/opt/homebrew/bin/koncepcja", "/usr/local/bin/koncepcja", "/usr/bin/koncepcja"]


def trouve():
    choix = os.environ.get("KONCEPCJA")
    if choix:
        if Path(choix).is_file():
            return choix
        raise SystemExit(f"ERREUR : la variable KONCEPCJA désigne un fichier absent : {choix}")
    for f in [shutil.which("koncepcja")] + [f for d in DOSSIERS for f in sorted(glob.glob(d, recursive=True))]:
        if f:
            return f
    raise SystemExit("ERREUR : konCePCja est introuvable. Téléchargez-le depuis https://github.com/ikari-pl/konCePCja/releases, "
                     "ou mettez son chemin dans la variable KONCEPCJA.")


def options(modele, image=None):
    """Options pour un CPC 464 ou 6128. Sans image, celle du jeu est lancée ; "" laisse le CPC seul."""
    o = ["-O", f"system.model={0 if modele == 464 else 2}", "-O", f"system.ram_size={64 if modele == 464 else 128}"]
    if image is None:
        image = RACINE / ("Sea-Battle.cdt" if modele == 464 else "Sea-Battle.dsk")
        if not image.is_file():
            raise SystemExit(f"ERREUR : {image} est introuvable. Compilez d'abord le jeu.")
        # Cassette : RUN" puis une touche. |TAPE choisit la cassette quand le lecteur de disquette est branché.
        o += ["-a", '|tape\nrun"\nKONCPC_TAPEPLAY ' if modele == 464 else 'run"seabat']
    return o + ([str(image)] if image else [])


def lance(plus=(), modele=6128, image=None, sortie=None):
    programme = trouve()
    return subprocess.Popen([programme, *plus, *options(modele, image)], cwd=Path(programme).parent, stdout=sortie,
                            stderr=subprocess.STDOUT if sortie else None)


def port_texte(jeu, journal):
    """Port des commandes de l'émulateur, lu dans le fichier qui reçoit sa sortie."""
    fin = time.monotonic() + 20
    while jeu.poll() is None and time.monotonic() < fin:
        m = re.search(r"^\s+ipc: (\d+)", Path(journal).read_text(encoding="utf-8", errors="replace"), re.M)
        if m:
            return int(m[1])
        time.sleep(.1)
    jeu.kill()
    raise SystemExit(f"ERREUR : l'émulateur n'ouvre pas son port. Voir {journal}")


def ordre(port, commande, delai=120):
    """Envoie une commande à l'émulateur et rend sa réponse."""
    with socket.create_connection(("127.0.0.1", port), timeout=delai) as s:
        s.sendall((commande + "\n").encode())
        s.shutdown(socket.SHUT_WR)
        r = b""
        while x := s.recv(65536):
            r += x
    r = r.decode("utf-8", "replace").strip()
    if not r.startswith("OK"):
        raise SystemExit(f"ERREUR : {commande} : {r}")
    return r


if __name__ == "__main__":
    lance(modele=464 if "464" in sys.argv[1:] else 6128)
