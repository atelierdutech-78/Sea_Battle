"""Ouvre le jeu dans konCePCja avec un modem simulé. Gardez la fenêtre ouverte.

Usage : reseau.py [464|6128]
L'émulateur relie l'interface RS232C du CPC à un port TCP local. Le modem est celui du C64 :
C64/reseau/pont_modem.py. Il appelle le serveur avec ATDT hôte:port.
"""
import sys
import tempfile
from pathlib import Path

from emulateur import RACINE, lance, ordre, port_texte

sys.path.append(str(RACINE.parent / "C64/reseau"))
from pont_modem import Pont                                 # noqa: E402

TCP = 4                                                     # serial_backend de konCePCja, voir src/serial_config.h


def options_serie(port):
    return [m for o in ("serial_enabled=1", f"serial_backend={TCP}", "serial_tcp_host=127.0.0.1", f"serial_tcp_port={port}")
            for m in ("-O", f"peripheral.{o}")]


def rebranche(port):
    """Sous Windows, konCePCja 6.15.0 ouvre la liaison trop tôt au démarrage, et elle échoue : la rouvre."""
    ordre(port, "serial config set enabled 0")
    ordre(port, "serial config set enabled 1")


def main():
    pont = Pont("127.0.0.1", 0, 0)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        journal = Path(t) / "emulateur.txt"
        with open(journal, "w") as sortie:
            jeu = lance(options_serie(pont.srv_vice.getsockname()[1]), 464 if "464" in sys.argv[1:] else 6128, sortie=sortie)
            try:
                rebranche(port_texte(jeu, journal))
                while jeu.poll() is None:
                    pont.tour()
            except KeyboardInterrupt:
                pass
    pont.ferme()


if __name__ == "__main__":
    main()
