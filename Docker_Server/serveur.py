"""Serveur de bataille navale pour Commodore 64 : plusieurs parties en même temps.

Réglages par variables d'environnement, voir README.md. Protocole : PROTOCOLE.md.
"""
import asyncio
import logging
import os
import secrets
import signal

from lignes import Liaison, LiaisonPerdue
from partie import Partie, Refus

VERSION_LOGICIEL = "0.3.0"
VERSION = "1"               # version du protocole, comparée à celle du C64
ACCUEIL = VERSION + "S"     # S : ce serveur comprend le message S
CONFIRME_MAX = 8.0          # secondes : au-delà, le tir suivant passe sans attendre S
ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"      # sans I, O, 0, 1
CODES_FAUX_MAX = 10
SORTIE_MAX = 16384          # octets en attente d'envoi : au-delà, le joueur ne lit plus
journal = logging.getLogger("bataille")


def reglage(nom, defaut):
    return type(defaut)(os.environ.get(nom, defaut))


class Joueur:
    def __init__(self, serveur, ecrit):
        self.serveur, self.ecrit = serveur, ecrit
        self.liaison = Liaison(">", "<", self.envoie)
        self.nom = None
        self.salon = None
        self.place = 0                      # 0 ou 1 dans le salon
        self.codes_faux = 0
        self.confirme = False               # envoie S après chaque tir reçu
        self.vu = self.debut = self.actif = asyncio.get_running_loop().time()
        self.parti = False

    def envoie(self, octets):
        if self.ecrit.is_closing():
            return
        self.ecrit.write(octets)
        if self.ecrit.transport.get_write_buffer_size() > SORTIE_MAX:
            self.ecrit.transport.abort()

    def dit(self, type_, donnees=""):
        self.liaison.dit(type_, donnees)

    def ferme(self):
        self.parti = True
        self.ecrit.close()


class Salon:
    """Deux joueurs, et leurs parties successives."""

    def __init__(self, serveur, createur, code=None):
        self.serveur, self.code = serveur, code
        self.joueurs = [createur]
        self.partie = None
        self.encore = set()                 # joueurs qui veulent une nouvelle partie
        self.regarde = None                 # joueur qui montre encore le dernier tir reçu
        self.retenu = None                  # tir suivant, en attente : joueur, données
        self.minuterie = None
        self.active = asyncio.get_running_loop().time()
        createur.salon, createur.place = self, 0

    def rejoint(self, joueur):
        joueur.salon, joueur.place = self, 1
        self.joueurs.append(joueur)
        self.commence(secrets.randbelow(2))
        journal.info("duo formé, %d parties en cours", self.serveur.nombre_parties())

    def commence(self, premier):
        self.oublie_tir()
        self.partie = Partie(premier)
        self.encore.clear()
        a, b = self.joueurs
        a.dit("D", b.nom)
        b.dit("D", a.nom)

    def autre(self, joueur):
        return self.joueurs[1 - joueur.place]

    def recoit(self, joueur, type_, donnees):
        if self.partie is None:
            raise Refus("4")
        self.active = asyncio.get_running_loop().time()
        if type_ == "F":
            self.partie.place(joueur.place, donnees)
            joueur.dit("F")
            if self.partie.commencee:
                for j in self.joueurs:
                    j.dit("G", "1" if j.place == self.partie.tour else "0")
        elif type_ == "T":
            if self.regarde is self.autre(joueur):
                if self.retenu:
                    raise Refus("4")
                self.retenu = joueur, donnees
            else:
                self.tire(joueur, donnees)
        elif type_ == "N":
            if not self.partie.finie or joueur.place in self.encore:
                raise Refus("4")
            self.encore.add(joueur.place)
            if len(self.encore) == 2:
                self.commence(1 - self.partie.premier)      # chacun commence à son tour
            else:
                self.autre(joueur).dit("N")

    def tire(self, joueur, donnees):
        resultat = self.partie.tire(joueur.place, donnees)
        self.oublie_tir()
        autre = self.autre(joueur)
        joueur.dit("T", donnees + resultat)
        autre.dit("O", donnees + resultat)
        if self.partie.finie:
            for j in self.joueurs:
                adverse = self.partie.flottes[1 - j.place].donnees
                j.dit("V", ("1" if j is joueur else "0") + adverse)
            self.serveur.finies += 1
        elif autre.confirme:
            self.regarde = autre
            self.minuterie = asyncio.get_running_loop().call_later(CONFIRME_MAX, self.montre, autre)

    def montre(self, joueur):
        """joueur a montré le dernier tir reçu : le tir retenu peut passer."""
        if self.regarde is not joueur:
            return
        retenu = self.retenu
        self.oublie_tir()
        if retenu:
            tireur, donnees = retenu
            try:
                self.tire(tireur, donnees)
            except Refus as r:
                tireur.dit("E", r.args[0])

    def oublie_tir(self):
        if self.minuterie:
            self.minuterie.cancel()
        self.regarde = self.retenu = self.minuterie = None

    def dissout(self, partant):
        """partant quitte. L'autre joueur revient au choix."""
        self.oublie_tir()
        self.serveur.oublie(self)
        for j in self.joueurs:
            j.salon = None
            if j is not partant and not j.parti:
                j.dit("X")


class Serveur:
    def __init__(self):
        self.joueurs_max = reglage("BN_JOUEURS_MAX", 400)
        self.ping = reglage("BN_PING", 10.0)
        self.silence = reglage("BN_SILENCE", 45.0)
        self.accueil = reglage("BN_ACCUEIL", 30.0)
        self.inactif = reglage("BN_INACTIF", 1800.0)
        self.joueurs = set()
        self.salons = set()
        self.prives = {}                    # code : salon à un seul joueur
        self.attente = None                 # salon ouvert à tous, à un seul joueur
        self.finies = 0

    def nombre_parties(self):
        return sum(len(s.joueurs) == 2 for s in self.salons)

    def oublie(self, salon):
        self.salons.discard(salon)
        if self.prives.get(salon.code) is salon:
            del self.prives[salon.code]
        if self.attente is salon:
            self.attente = None

    def nouveau_code(self):
        while True:
            code = "".join(secrets.choice(ALPHABET) for _ in range(4))
            if code not in self.prives:
                return code

    def traite(self, joueur, type_, donnees):
        if type_ == "K":
            return
        joueur.actif = asyncio.get_running_loop().time()
        if joueur.nom is None:
            self.accueille(joueur, type_, donnees)
        elif type_ == "B" and not donnees:
            joueur.ferme()
        elif type_ == "Q" and not donnees:
            if not joueur.salon:
                raise Refus("4")
            joueur.salon.dissout(joueur)
            joueur.dit("H", ACCUEIL)
        elif type_ == "S" and not donnees:
            joueur.confirme = True          # le premier S annonce les suivants
            if joueur.salon:
                joueur.salon.montre(joueur)
        elif type_ in "FTN":
            if not joueur.salon:
                raise Refus("4")
            joueur.salon.recoit(joueur, type_, donnees)
        elif type_ in "CAJ":
            if joueur.salon:
                raise Refus("4")
            self.reunit(joueur, type_, donnees)
        else:
            raise Refus("2")

    def accueille(self, joueur, type_, donnees):
        if type_ != "H" or not 2 <= len(donnees) <= 9:
            raise Refus("2")
        if donnees[0] != VERSION:
            joueur.dit("E", "1")
            joueur.ferme()
            return
        joueur.nom = donnees[1:]
        joueur.dit("H", ACCUEIL)

    def reunit(self, joueur, type_, donnees):
        if type_ == "C":
            salon = Salon(self, joueur, self.nouveau_code())
            self.salons.add(salon)
            self.prives[salon.code] = salon
            joueur.dit("C", salon.code)
        elif type_ == "J":
            salon = self.prives.pop(donnees, None)
            if not salon:
                joueur.codes_faux += 1
                joueur.dit("E", "3")
                if joueur.codes_faux >= CODES_FAUX_MAX:
                    joueur.ferme()
                return
            salon.rejoint(joueur)
        elif self.attente:
            salon, self.attente = self.attente, None
            salon.rejoint(joueur)
        else:
            self.attente = Salon(self, joueur)
            self.salons.add(self.attente)
            joueur.dit("A")

    async def client(self, lit, ecrit):
        joueur = Joueur(self, ecrit)
        if len(self.joueurs) >= self.joueurs_max:
            joueur.dit("E", "7")
            ecrit.close()
            return
        self.joueurs.add(joueur)
        try:
            while not joueur.parti and (octets := await lit.read(256)):
                messages = joueur.liaison.lit(octets)
                if messages:
                    joueur.vu = asyncio.get_running_loop().time()
                for type_, donnees in messages:
                    try:
                        self.traite(joueur, type_, donnees)
                    except Refus as r:
                        joueur.dit("E", r.args[0])
                    if joueur.parti:
                        break
        except (LiaisonPerdue, OSError):
            pass
        except Exception:
            # Une erreur dans une partie ne doit pas toucher les autres.
            journal.exception("erreur interne, joueur déconnecté")
        finally:
            self.joueurs.discard(joueur)
            joueur.parti = True
            if joueur.salon:
                joueur.salon.dissout(joueur)
            ecrit.close()

    async def surveille(self):
        """Envoie P, et ferme les liaisons muettes ou inactives."""
        boucle = asyncio.get_running_loop()
        while True:
            await asyncio.sleep(self.ping)
            t = boucle.time()
            for j in list(self.joueurs):
                if j.nom is None and t - j.debut > self.accueil:
                    j.ecrit.transport.abort()
                elif t - j.vu > self.silence:
                    j.ecrit.transport.abort()
                elif t - max(j.actif, j.salon.active if j.salon else 0) > self.inactif:
                    j.ferme()
                else:
                    j.dit("P")

    async def lance(self, adresse="0.0.0.0", port=6464):
        serveur = await asyncio.start_server(self.client, adresse, port, limit=1024)
        journal.info("serveur %s prêt, port %d", VERSION_LOGICIEL, port)
        surveillant = asyncio.create_task(self.surveille())
        arret = asyncio.Event()
        for s in (signal.SIGTERM, signal.SIGINT):
            try:
                asyncio.get_running_loop().add_signal_handler(s, arret.set)
            except NotImplementedError:     # Windows
                pass
        await arret.wait()
        journal.info("arrêt, %d parties finies", self.finies)
        surveillant.cancel()
        serveur.close()
        for j in list(self.joueurs):
            j.ferme()


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    asyncio.run(Serveur().lance(port=reglage("BN_PORT", 6464)))
