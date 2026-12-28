"""Modem Hayes simulé pour VICE, compatible avec celui du Commodore 64 Ultimate.

Usage : pont_modem.py [--ecoute ADRESSE] [--port 3000] [--vice 25232] [--autorise ADRESSE]
        pont_modem.py --jeu PRG     ouvre PRG dans VICE, avec son pont

VICE se connecte en local sur le port --vice. Le pont comprend ATDT hôte:port, ATA, ATH, ATZ,
et +++ entouré d'une seconde de silence. Il annonce RING, CONNECT, BUSY et NO CARRIER.
Sans --ecoute, le pont accepte seulement les appels de ce PC.
--autorise limite les appels entrants à une seule adresse.
"""
import argparse
import re
import select
import socket
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "outils"))
from vice import trouve_vice

GARDE = 1.0                 # silence avant et après +++
SONNERIE = 3.0
ABANDON = 30.0


def options_vice(port):
    """Options à donner à x64sc pour utiliser le pont."""
    return ["-acia1", "-acia1base", "0xDE00", "-acia1irq", "1", "-acia1mode", "1", "-myaciadev", "0",
            "-rsdev1", f"127.0.0.1:{port}", "-rsdev1baud", "38400"]


class Pont:
    def __init__(self, ecoute, port, port_vice, autorise=None, journal=print):
        self.srv_vice = socket.create_server(("127.0.0.1", port_vice))
        self.srv = socket.create_server((ecoute, port))
        self.autorise, self.journal = autorise, journal
        self.vice = self.appel = None       # appel : liaison avec l'autre joueur
        self.sonne = False                  # appel entrant pas encore décroché
        self.en_ligne = False
        self.commande = b""
        self.dernier = self.plus_depuis = 0.0
        self.sonnerie = self.debut_appel = 0.0

    def vers_vice(self, octets):
        if self.vice:
            self.vice.sendall(octets)

    def raccroche(self, annonce=True):
        if self.appel:
            self.appel.close()
            self.journal("raccroché")
            if annonce:
                self.vers_vice(b"\r\nNO CARRIER\r\n")
        self.appel, self.sonne, self.en_ligne, self.plus_depuis = None, False, False, 0.0

    def compose(self, cible):
        m = re.fullmatch(r"([A-Z0-9.\-]+?)(?::(\d+))?", cible)
        if self.appel or not m:
            self.vers_vice(b"\r\nBUSY\r\n" if self.appel else b"\r\nERROR\r\n")
            return
        try:
            self.appel = socket.create_connection((m[1].lower(), int(m[2] or 80)), timeout=8)
        except (OSError, OverflowError) as e:
            self.journal("appel impossible :", e)
            self.vers_vice(b"\r\nNO CARRIER\r\n")
            return
        self.connecte()

    def connecte(self):
        self.appel.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        self.appel.settimeout(8)
        self.sonne, self.en_ligne = False, True
        self.journal("en ligne avec", self.appel.getpeername())
        self.vers_vice(b"\r\nCONNECT\r\n")

    def execute(self, ligne):
        ordre = ligne.decode("ascii", "replace").strip().upper()
        if not ordre:
            return
        self.journal("commande :", ordre)
        m = re.fullmatch(r"ATD[TP]?\s*(\S+)", ordre)
        if m:
            self.compose(m[1])
        elif ordre == "ATA" and self.sonne:
            self.connecte()
        elif ordre in ("ATH", "ATH0", "ATZ"):
            self.raccroche(annonce=False)
            self.vers_vice(b"\r\nOK\r\n")
        elif ordre == "ATO" and self.appel and not self.sonne:
            self.en_ligne = True
        elif ordre == "AT":
            self.vers_vice(b"\r\nOK\r\n")
        else:
            self.vers_vice(b"\r\nERROR\r\n")

    def depuis_vice(self, octets):
        maintenant = time.monotonic()
        if self.en_ligne:
            silence = maintenant - self.dernier >= GARDE
            self.plus_depuis = maintenant if octets == b"+++" and silence else 0.0
            self.appel.sendall(octets)
        else:
            self.commande += octets
            while b"\r" in self.commande and not self.en_ligne:
                ligne, self.commande = self.commande.split(b"\r", 1)
                self.execute(ligne)
            self.commande = self.commande[-200:]
        self.dernier = maintenant

    def entrant(self):
        s, origine = self.srv.accept()
        if self.autorise and origine[0] != self.autorise or self.appel or not self.vice:
            self.journal("appel refusé :", origine[0])
            s.close()
            return
        self.journal("appel de", origine[0])
        self.appel, self.sonne = s, True
        self.sonnerie, self.debut_appel = 0.0, time.monotonic()

    def tour(self, attente=0.05):
        ecoutes = [self.srv, self.srv_vice] + [s for s in (self.vice, self.appel) if s]
        for s in select.select(ecoutes, [], [], attente)[0]:
            if s is self.srv:
                self.entrant()
            elif s is self.srv_vice:
                if self.vice:
                    self.vice.close()
                self.raccroche(annonce=False)
                self.vice, _ = self.srv_vice.accept()
                self.vice.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                self.commande = b""
                self.journal("VICE connecté")
            elif s in (self.vice, self.appel):
                try:
                    if s is self.appel and not self.en_ligne:
                        # Avant ATA, ne lit rien : regarde seulement si l'appelant a raccroché.
                        octets = s.recv(1, socket.MSG_PEEK)
                        if octets:
                            time.sleep(0.01)
                            continue
                    else:
                        octets = s.recv(4096)
                    if octets and s is self.vice:
                        self.depuis_vice(octets)
                    elif octets:
                        self.vers_vice(octets)
                except OSError:
                    octets = b""
                if not octets and s is self.vice:
                    self.journal("VICE parti")
                    self.vice = None
                    self.raccroche(annonce=False)
                elif not octets:
                    self.raccroche()
        maintenant = time.monotonic()
        if self.sonne and maintenant - self.debut_appel > ABANDON:
            self.raccroche()
        elif self.sonne and maintenant - self.sonnerie > SONNERIE:
            self.sonnerie = maintenant
            self.vers_vice(b"\r\nRING\r\n")
        if self.plus_depuis and maintenant - self.plus_depuis >= GARDE:
            self.plus_depuis, self.en_ligne, self.commande = 0.0, False, b""
            self.vers_vice(b"\r\nOK\r\n")

    def ferme(self):
        for s in (self.vice, self.appel, self.srv, self.srv_vice):
            if s:
                s.close()


def joue(prg):
    """Ouvre prg dans VICE avec un pont sur des ports libres. S'arrête avec VICE."""
    pont = Pont("127.0.0.1", 0, 0)
    port = pont.srv_vice.getsockname()[1]
    vice = subprocess.Popen([trouve_vice()] + options_vice(port) + ["-autostartprgmode", "1", "-autostart", prg])
    while vice.poll() is None:
        pont.tour()
    pont.ferme()


def main():
    a = argparse.ArgumentParser(description="Modem simulé pour VICE")
    a.add_argument("--ecoute", default="127.0.0.1")
    a.add_argument("--port", type=int, default=3000)
    a.add_argument("--vice", type=int, default=25232)
    a.add_argument("--autorise")
    a.add_argument("--jeu", metavar="PRG")
    o = a.parse_args()
    if o.jeu:
        joue(o.jeu)
        return
    pont = Pont(o.ecoute, o.port, o.vice, o.autorise)
    print(f"Pont prêt. VICE : 127.0.0.1:{o.vice}. Appels : {o.ecoute}:{o.port}")
    print("Options de x64sc :", " ".join(options_vice(o.vice)))
    try:
        while True:
            pont.tour()
    except KeyboardInterrupt:
        pont.ferme()


if __name__ == "__main__":
    main()
