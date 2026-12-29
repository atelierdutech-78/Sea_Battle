"""Ouvre le jeu dans FS-UAE avec un modem simulé. Gardez la fenêtre ouverte.

Usage : reseau.py [DISQUETTE.adf]
FS-UAE relie le port série de l'Amiga à un port TCP local. Le modem est celui du C64 :
C64/reseau/pont_modem.py. Il appelle le serveur avec ATDT hôte:port.
"""
import socket
import subprocess
import sys
import time
from pathlib import Path

from fsuae import disque, options, trouve_fsuae

RACINE = Path(__file__).resolve().parents[2]
sys.path.append(str(RACINE / "C64/reseau"))
from pont_modem import Pont                                 # noqa: E402


def port_libre():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def option_serie(port):
    return f"--serial_port=tcp://127.0.0.1:{port}"


class PontAmiga(Pont):
    """Ici, l'émulateur écoute et le pont se connecte : l'inverse de VICE."""

    def __init__(self, port_serie, journal=print):
        super().__init__("127.0.0.1", 0, 0, journal=journal)
        self.port_serie = port_serie

    def branche(self, continuer):
        """Attend FS-UAE tant que continuer() est vrai. Rend True une fois relié."""
        while continuer():
            try:
                self.vice = socket.create_connection(("127.0.0.1", self.port_serie), timeout=1)
            except OSError:
                time.sleep(.2)
                continue
            self.vice.settimeout(8)
            self.vice.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            self.commande = b""
            self.journal("port série relié")
            return True
        return False

    def execute(self, ligne):
        """La ROM AROS écrit son journal de démarrage sur le port série : seuls les ordres AT comptent."""
        if ligne.strip().upper().startswith(b"AT"):
            super().execute(ligne)

    def sert(self, continuer):
        """Relie l'Amiga au réseau tant que continuer() est vrai."""
        try:
            while continuer():
                if self.vice:
                    self.tour()
                elif not self.branche(continuer):
                    break
        finally:
            self.ferme()


def main():
    image = disque()
    port = port_libre()
    jeu = subprocess.Popen([trouve_fsuae(), *options(), option_serie(port), "--joystick_port_0=mouse", f"--floppy_drive_0={image}"])
    try:
        PontAmiga(port).sert(lambda: jeu.poll() is None)
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
