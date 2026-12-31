"""Joue en réseau dans konCePCja, avec un vrai serveur et un adversaire simulé, à vitesse réelle.

Usage : verifie_reseau.py [DOSSIER]
Quatre essais en même temps : partie gagnée puis revanche, partie privée perdue, code faux, et pas de modem.
DOSSIER reçoit les photos en PNG.
"""
import asyncio
import sys
import threading
import time
from pathlib import Path

from construit import RACINE
from pilote import Cpc, controle, echecs
from reseau import Pont, options_serie, rebranche
from verifie_jeu import tire

sys.path += [str(RACINE.parent / "Docker_Server"), str(RACINE.parent / "Docker_Server/tests")]
from client import Client                                   # noqa: E402
from serveur import Salon, Serveur                          # noqa: E402

FLOTTE = "000021220441890"                                  # A1 à A5, C1 à F1, C3 à C5, E5 à G5, J9 et J10
CASES = [(x + n * (1 - s), y + n * s) for (x, y, s), t in zip([map(int, FLOTTE[i:i + 3]) for i in range(0, 15, 3)], (5, 4, 3, 3, 2))
         for n in range(t)]
CODE = "K7F2"
commence = Salon.commence
Salon.commence = lambda salon, premier: commence(salon, 0 if salon.partie is None else premier)     # le créateur commence


class Machine(Cpc):
    """Un CPC à vitesse réelle : il tourne pendant que l'essai attend."""

    def __init__(self, port, dossier=None):
        super().__init__(photos=dossier, plus=["-O", "system.limit_speed=1", *(options_serie(port) if port else ())])
        self.libre = False
        if port:
            rebranche(self.port)

    def trames(self, n):
        if self.libre:
            time.sleep(n / 50)
        else:
            super().trames(n)

    def ouvre(self, serveur, nom="NICO"):
        """Du départ au menu réseau, avec l'adresse et le nom. Coupe l'animation des tirs, pour aller plus vite."""
        self.demarre()
        self.touches("F5", "DOWN", "DOWN", "DOWN", "RETURN", "ESC", apres=30)
        self.libre = True
        self("run")
        self.touches("F3", apres=40)
        if serveur:
            self.touches("DOWN", "DOWN", "DOWN", "DOWN", "RETURN", *["DEL"] * 17, *f"127.0.0.1:{serveur}", "RETURN")
            self.touches("UP", "RETURN", *["DEL"] * 6, *nom.lower(), "RETURN")
            self.photo("menu")
            self.touches("UP", "UP", "UP")


class Essai:
    def __init__(self, nom, joue, adversaire, dossier):
        self.nom, self.joue, self.adversaire = nom, joue, adversaire
        self.dossier = dossier and dossier / nom
        self.serveur = Serveur()
        self.serveur.nouveau_code = lambda: CODE
        self.journal, self.cree = [], threading.Event()

    def note(self, texte, juste, detail=""):
        """Contrôle un point. Un échec arrête l'essai : la suite attendrait pour rien."""
        controle(f"{self.nom} : {texte}", juste, detail)
        if not juste:
            raise AssertionError(texte)

    async def client(self, nom):
        c = await Client(nom).ouvre("127.0.0.1", self.port)
        c.dit("S")
        return c

    async def manche(self, c, touche, mon_tour):
        """L'adversaire joue une partie : touche = vrai pour toujours toucher. Rend (gagné, tirs reçus)."""
        c.dit("F", FLOTTE)
        await c.attend("F")
        assert await c.attend("G", 60) == str(int(mon_tour))
        salon = next(s for s in self.serveur.salons if any(j.nom == c.nom for j in s.joueurs))
        lui = next(j.place for j in salon.joueurs if j.nom != c.nom)
        bonnes = [f"{x}{y}" for x, y in salon.partie.flottes[lui].cases]
        cibles = bonnes if touche else [f"{x}{y}" for x in range(10) for y in range(10) if f"{x}{y}" not in bonnes]
        faits = recus = 0
        while True:
            if mon_tour and cibles:
                c.dit("T", cibles.pop(0))
            type_, d = await c.suivant(60)
            if type_ == "V":
                return d[0] == "1", recus
            assert type_ == ("T" if mon_tour else "O"), type_ + d
            faits += mon_tour
            if not mon_tour:
                recus += 1
                c.dit("S")
            if d[2] == "0":
                mon_tour = not mon_tour

    async def lance(self):
        tcp = await asyncio.start_server(self.serveur.client, "127.0.0.1", 0)
        self.port = tcp.sockets[0].getsockname()[1]
        surveille = asyncio.create_task(self.serveur.surveille())
        actif = threading.Event()
        pont = Pont("127.0.0.1", 0, 0, journal=lambda *m: self.journal.append(" ".join(map(str, m))))

        def relie():
            while not actif.is_set():
                pont.tour()
            pont.ferme()
        fil = asyncio.create_task(asyncio.to_thread(relie))
        autre = asyncio.create_task(self.adversaire(self)) if self.adversaire else None
        try:
            await asyncio.to_thread(self.joue, self, pont.srv_vice.getsockname()[1])
            if autre:
                await asyncio.wait_for(autre, 10)
        except (Exception, SystemExit) as e:                # l'essai continue : le détail est affiché
            self.note("essai complet", False, f"{type(e).__name__} {e} ; modem : {self.journal[-6:]}")
        finally:
            actif.set()
            self.cree.set()
            if autre:
                autre.cancel()
            surveille.cancel()
            tcp.close()
            await fil


def gagne(e, serie):
    with Machine(serie, e.dossier) as c:
        c.ouvre(e.port)
        c.touches("RETURN")
        e.note("deux joueurs réunis", c.message("PLACE_PA") == "PLACE_PA")
        c.photo("placement")
        c.touches("r", "RETURN", apres=15)
        e.note("premier tour", c.message("A_VOUS") == "A_VOUS")
        tire(c, 9, 0)                                       # à l'eau : l'adversaire joue aussi à l'eau
        e.note("tour de l'adversaire", c.message("R_VISE") == "R_VISE")
        c.photo("adversaire")
        e.note("retour au joueur", c.message("A_VOUS") == "A_VOUS")
        for n, but in enumerate(CASES):
            tire(c, *but)
            for _ in range(100):
                if c.lit(c.symboles["camp_ordi"] + 220) == 16 - n:
                    break
                c.trames(5)
            c.trames(25)
            if n == 6:
                c.photo("bataille")
        e.note("victoire", c.message("FIN", "ENCORE") is not None and c.lit("fin_camp") == 1)
        e.note("l'adversaire veut rejouer", c.message("ENCORE") == "ENCORE")
        c.photo("encore")
        r = c.lit("rec_image", 24)
        e.note("record", r[6] == 1 and r[8:16].rstrip(b"\0") == b"PAUL" and r[16:18] == bytes((1, 18)) and r[20] == 1, r.hex())
        c.touches("RETURN")
        e.note("revanche", c.message("PLACE_PA") == "PLACE_PA")
        e.note("l'adversaire part", c.message("PARTI_MENU") == "PARTI_MENU")
        c.photo("parti")
        c.touches("ESC", apres=40)
        e.note("retour au titre", c.message("TITRE_BAS") == "TITRE_BAS")


async def adversaire_battu(e):
    while not e.serveur.salons:                             # attend que le CPC commence, pour être le second
        c = await e.client("PAUL")
        c.dit("A")
        await c.attend("A")
        e.recu = await c.attend("D", 100)
    e.note("nom reçu", e.recu == "NICO", e.recu)
    gagnee, recus = await e.manche(c, False, True)
    e.note("tirs reçus par l'adversaire", not gagnee and recus == 18, f"{recus}")
    await asyncio.sleep(1)
    c.dit("N")
    await c.attend("D", 30)
    await asyncio.sleep(2)
    c.dit("B")


def prive(e, serie):
    with Machine(serie, e.dossier) as c:
        c.ouvre(e.port)
        c.touches("DOWN", "RETURN")
        e.note("code attendu", c.message("ATTENTE") == "ATTENTE")
        c.trames(20)
        c.photo("code")
        e.cree.set()
        e.note("deux joueurs réunis", c.message("PLACE_PA") == "PLACE_PA")
        c.touches("r", "RETURN", apres=15)
        e.note("premier tour", c.message("A_VOUS") == "A_VOUS")
        tire(c, 9, 0)
        e.note("défaite", c.message("FIN", "PARTI", "ENCORE", trames=5000) is not None and c.lit("fin_camp") == 0)
        t = c.lit("camp_joueur", 221)
        e.note("17 cases touchées", sum(x == 2 for x in t[100:200]) == 17 and t[220] == 0)
        c.photo("perdu")
        e.note("l'adversaire part", c.message("PARTI") == "PARTI")


async def adversaire_gagnant(e):
    await asyncio.to_thread(e.cree.wait)
    a = await e.client("ANNE")
    a.dit("J", CODE)
    await a.attend("D")
    gagnee, _ = await e.manche(a, True, False)
    e.note("victoire de l'adversaire", gagnee)
    await asyncio.sleep(2)
    a.dit("B")


def code_faux(e, serie):
    with Machine(serie, e.dossier) as c:
        c.ouvre(e.port)
        c.touches("DOWN", "DOWN", "RETURN", *"zzzz")
        c.photo("saisie")
        c.touches("RETURN")
        e.note("code refusé", c.message("CODE_FAUX", "ECHEC", "MODEM", "PERDUE") == "CODE_FAUX")
        c.photo("refus")
        c.touches("UP", "RETURN")
        e.note("attente d'un joueur", c.message("ATTENTE") == "ATTENTE")
        c.touches("ESC")
        e.note("ESC annule l'attente", c.message("MENU_BAS") == "MENU_BAS")


def sans_modem(e, _):
    with Machine(None, e.dossier) as c:
        c.ouvre(None)
        c.touches("RETURN")
        e.note("pas de modem", c.message("MODEM", "ECHEC", "PERDUE") == "MODEM")
        c.photo("message")


async def main():
    dossier = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    await asyncio.gather(*(Essai(n, j, a, dossier).lance() for n, j, a in (
        ("gagne", gagne, adversaire_battu), ("prive", prive, adversaire_gagnant), ("code_faux", code_faux, None),
        ("sans_modem", sans_modem, None))))
    raise SystemExit(f"{len(echecs)} échec(s)" if echecs else 0)


if __name__ == "__main__":
    asyncio.run(main())
