"""Fait jouer la version Amiga en réseau dans FS-UAE, avec un vrai serveur et un adversaire simulé.

Usage : verifie_reseau.py [DOSSIER]
Cinq essais en même temps, 80 secondes environ, à vitesse réelle : partie gagnée puis revanche, partie privée,
partie perdue, partie gagnée avec des octets perdus, et port série sans modem. DOSSIER reçoit les photos en PNG.
"""
import asyncio
import random
import sys
import time
from pathlib import Path

from verifie_jeu import (A, BAS, D, ESC, F5, HAUT, PHOTO, PHOTO_ICI, R, RET, SHIFT, attend, controle, developpe, lance,
                         photo_dans, png, programme_essai, scenario)
import verifie_jeu
from construit import genere
from reseau import RACINE, PontAmiga, option_serie, port_libre

sys.path += [str(RACINE / "Docker_Server"), str(RACINE / "Docker_Server/tests")]
from client import Client                                   # noqa: E402
from serveur import Salon, Serveur                          # noqa: E402

F3, EFFACE, CODE = 0x52, 0x41, "K7F2"
LONGUE = "BATAILLE.NAVALE.SERVEUR.EXEMPLE.INTERNET.FR:646"            # 47 caractères, le maximum
RANGEES = ((0x10, "QWERTYUIOP"), (0x20, "ASDFGHJKL"), (0x31, "ZXCVBNM"), (0x01, "1234567890"), (0x39, "."))
TOUCHES = {c: debut + n for debut, rangee in RANGEES for n, c in enumerate(rangee)} | {":": SHIFT | 0x29}
FLOTTE = "000021220441890"                                  # A1 à A5, C1 à F1, C3 à C5, E5 à G5, J9 et J10
CASES = [(x + n * (1 - s), y + n * s) for (x, y, s), t in zip([map(int, FLOTTE[i:i + 3]) for i in range(0, 15, 3)], (5, 4, 3, 3, 2))
         for n in range(t)]


def tape(texte):
    return [TOUCHES[c] for c in texte]


def tir(x, y):
    ligne = TOUCHES["ABCDEFGHIJ"[y]]
    return [ligne | (SHIFT if ligne in (A, D) else 0), TOUCHES["1234567890"[x]], RET]


def ouvre(port):
    """Du départ au menu réseau, avec l'adresse et le nom. Coupe l'animation des tirs, pour aller plus vite."""
    return [("titre", [RET, PHOTO_ICI, F5, *[BAS] * 3, RET, ESC, F3, PHOTO_ICI]),
            ("adresse", [*[BAS] * 4, RET, *[EFFACE] * 18, *tape(f"127.0.0.1:{port}"), PHOTO_ICI, RET]),
            ("nom", [HAUT, RET, *[EFFACE] * 6, *tape("NICO"), RET, PHOTO_ICI, HAUT, HAUT, HAUT])]


def gagne(port):
    return [*ouvre(port),
            ("appel", [RET]),
            ("placement", [R, PHOTO_ICI, RET]),
            ("tirs", [PHOTO_ICI, *tir(9, 0), *tir(*CASES[0]), PHOTO_ICI,
                      *photo_dans(75), *tir(*CASES[1]), *(k for c in CASES[2:-1] for k in tir(*c)), PHOTO_ICI]),
            ("fin", [*tir(*CASES[-1]), PHOTO_ICI, *attend(150), PHOTO_ICI, RET]),
            ("depart", [PHOTO_ICI, *attend(200), PHOTO_ICI, ESC]),
            ("records", [*attend(20), 0x55, PHOTO_ICI, ESC, *attend(10), ESC])]


def prive(port):
    return [*ouvre(port),
            ("attente", [BAS, *photo_dans(150), RET]),      # crée une partie : montre le code
            ("quitte", [*attend(20), PHOTO_ICI, ESC, PHOTO_ICI]),
            ("annule", [0xF7, 250, RET, PHOTO_ICI]),        # crée, puis ESC pendant l'attente
            ("code_faux", [BAS, RET, *tape("ZZZZ"), PHOTO_ICI, RET, PHOTO_ICI, ESC, ESC])]


def perd(port):
    return [*ouvre(port),
            ("rejoint", [BAS, BAS, RET, *tape(CODE), RET, R, RET, *tir(9, 0), PHOTO_ICI]),
            ("fin", [*attend(200), PHOTO_ICI, RET, PHOTO_ICI, ESC, ESC])]


commence = Salon.commence


def commence_fixe(salon, premier):
    """Le créateur commence la première partie, sauf si l'essai demande l'inverse."""
    commence(salon, salon.serveur.premier if salon.partie is None else premier)


Salon.commence = commence_fixe


class PontPerdant(PontAmiga):
    """Perd des octets dans les deux sens, une fois en ligne."""
    perte, h = 0.0, random.Random(1)

    def abime(self, octets):
        return bytes(o for o in octets if not self.en_ligne or self.h.random() >= self.perte)

    def vers_vice(self, octets):
        super().vers_vice(self.abime(octets) if b"CONNECT" not in octets and b"CARRIER" not in octets else octets)

    def depuis_vice(self, octets):
        super().depuis_vice(self.abime(octets))


class Essai:
    def __init__(self, etapes, adversaire, perte=0.0, premier=0):
        self.etapes, self.adversaire, self.perte = etapes, adversaire, perte
        self.serveur = Serveur()
        self.serveur.premier = premier
        self.serveur.ping = 2.0 if perte else 10.0
        self.serveur.nouveau_code = lambda: CODE
        self.journal = []
        self.attentes = []                                  # réponse à un tir qui suit un coup au but

    async def client(self, nom):
        c = await Client(nom).ouvre("127.0.0.1", self.port)
        c.dit("S")
        return c

    async def jusque(self, condition, delai=60):
        for _ in range(delai * 20):
            if v := condition():
                return v
            await asyncio.sleep(.05)
        raise AssertionError("attente trop longue")

    async def manche(self, c, touche, mon_tour):
        """Joue une partie : touche(n) = vrai pour toucher au tir n. Rend (données de V, tirs faits, tirs reçus)."""
        c.dit("F", FLOTTE)
        await c.attend("F")
        assert await c.attend("G", 60) == ("1" if mon_tour else "0")
        salon = next(s for s in self.serveur.salons if any(j.nom == c.nom for j in s.joueurs))
        lui = next(j.place for j in salon.joueurs if j.nom != c.nom)
        bonnes = [f"{x}{y}" for x, y in salon.partie.flottes[lui].cases]
        eau = [f"{x}{y}" for x in range(10) for y in range(10) if f"{x}{y}" not in bonnes]
        faits, recus = [], []
        while True:
            if mon_tour and sum(t[2] != "0" for t in faits) < 17:
                await asyncio.sleep(.1)
                envoi = time.monotonic()
                c.dit("T", (bonnes if touche(len(faits)) else eau).pop(0))
            type_, d = await c.suivant(60)
            if type_ == "V":
                return d, faits, recus
            assert type_ == ("T" if mon_tour else "O"), type_ + d
            (faits if mon_tour else recus).append(d)
            if mon_tour and len(faits) > 1 and faits[-2][2] != "0":
                self.attentes.append(time.monotonic() - envoi)
            if not mon_tour:                                # regarde longtemps le premier coup au but
                touches = sum(t[2] != "0" for t in recus)
                asyncio.get_running_loop().call_later(3 if touches == 1 and d[2] != "0" else 0, c.dit, "S")
            if d[2] == "0":
                mon_tour = not mon_tour

    async def lance(self, modem=True):
        debut = time.monotonic()
        """Rend (sortie du jeu, le jeu a rendu la main, erreur de l'adversaire)."""
        tcp = await asyncio.start_server(self.serveur.client, "127.0.0.1", 0)
        self.port = tcp.sockets[0].getsockname()[1]
        surveille = asyncio.create_task(self.serveur.surveille())
        self.noms, commandes = scenario(self.etapes(self.port))
        serie = port_libre()
        actif = [True]
        programme = programme_essai(commandes)            # sans await : essai.bin est commun aux essais
        if modem:
            pont = PontPerdant(serie, lambda *m: self.journal.append(" ".join(map(str, m))))
            pont.perte = self.perte
            fil = asyncio.create_task(asyncio.to_thread(pont.sert, lambda: actif[0]))
        plus = (option_serie(serie),) if modem else ("--warp_mode=1",)
        jeu = asyncio.create_task(asyncio.to_thread(lance, programme, "A500" if self.perte else "A1200", 170, plus))
        erreur = None
        autre = asyncio.create_task(self.adversaire(self))
        try:
            await asyncio.wait({jeu, autre}, return_when=asyncio.FIRST_EXCEPTION)
            sortie, fini = await jeu
            await asyncio.wait_for(autre, 5)
        except Exception as e:                              # l'essai continue : le détail est affiché
            erreur = f"{type(e).__name__} {e}"
            sortie, fini = await jeu
        finally:
            actif[0] = False
            surveille.cancel()
            tcp.close()
        if modem:
            await fil
        self.duree = time.monotonic() - debut
        return sortie, fini, erreur



async def adversaire_battu(e):
    c = await e.client("PAUL")
    c.dit("A")
    await c.attend("A")
    e.nom = await c.attend("D", 100)
    e.resultat = await e.manche(c, lambda n: n == 0, True)  # touche une fois, puis à l'eau
    await asyncio.sleep(1.5)
    c.dit("N")
    await c.attend("D", 30)
    await asyncio.sleep(1)
    c.dit("B")
    e.revanche = True


async def adversaire_prive(e):
    a = await e.client("ANNE")
    await e.jusque(lambda: CODE in e.serveur.prives, 100)
    await asyncio.sleep(3)                                  # laisse photographier l'attente
    a.dit("J", CODE)
    e.nom = await a.attend("D")
    await a.attend("X")
    e.quitte = True
    await e.jusque(lambda: CODE in e.serveur.prives)        # l'Amiga crée, puis annule
    await e.jusque(lambda: CODE not in e.serveur.prives)
    e.annule = True


async def adversaire_gagnant(e):
    a = await e.client("ANNE")
    a.dit("C")
    await a.attend("C")
    e.nom = await a.attend("D", 100)
    e.resultat = await e.manche(a, lambda n: True, False)
    await asyncio.sleep(2)
    a.dit("B")


async def personne(e):
    pass


def tirs_justes(resultat, gagnant):
    v, faits, recus = resultat
    return v[0] == gagnant and sum(t[2] != "0" for t in (faits if gagnant == "1" else recus)) == 17


async def main():
    dossier = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    essais = {"gagne": Essai(gagne, adversaire_battu), "prive": Essai(prive, adversaire_prive),
              "perd": Essai(perd, adversaire_gagnant, premier=1),
              "pertes": Essai(gagne, adversaire_battu, perte=0.01),
              "sans_modem": Essai(lambda port: [("sans_modem", [RET, F3, RET, PHOTO_ICI, *[BAS] * 4, RET, *[EFFACE] * 18, *tape(LONGUE), PHOTO_ICI,
                                                                      *tape("ZZ"), RET, PHOTO_ICI, ESC, ESC])], personne)}
    sorties = await asyncio.gather(*(e.lance(nom != "sans_modem") for nom, e in essais.items()))
    for (nom, e), (sortie, fini, erreur) in zip(essais.items(), sorties):
        controle(f"{nom} : le jeu rend la main au système", fini, f"en {e.duree:.0f} s")
        controle(f"{nom} : toutes les photos sont là", len(sortie) == PHOTO * len(e.noms), f"{len(sortie) / PHOTO:g} sur {len(e.noms)}")
        controle(f"{nom} : échanges avec l'adversaire", erreur is None, erreur or "")
        if e.adversaire is not personne:
            controle(f"{nom} : nom envoyé", getattr(e, "nom", None) == "NICO")
        if e.adversaire in (adversaire_battu, adversaire_gagnant):
            controle(f"{nom} : partie complète", hasattr(e, "resultat") and tirs_justes(e.resultat, "1" if nom == "perd" else "0"))
        if nom == "perd":
            controle("perd : chaque tir attend que l'Amiga ait montré le précédent", len(e.attentes) == 16 and min(e.attentes) > 1,
                     f"de {min(e.attentes, default=0):.1f} à {max(e.attentes, default=0):.1f} s")
        if nom in ("gagne", "pertes"):
            controle(f"{nom} : revanche", getattr(e, "revanche", False))
        if nom == "prive":
            controle("prive : ESC pendant le placement et pendant l'attente", getattr(e, "quitte", False) and getattr(e, "annule", False))
        if erreur:
            print("      modem :", *e.journal[-12:], sep="\n        ")
        if dossier:
            dossier.mkdir(parents=True, exist_ok=True)
            for n, photo in enumerate(e.noms[:len(sortie) // PHOTO]):
                png(dossier / f"{nom}_{n:02}_{photo}.png", developpe(sortie[n * PHOTO:n * PHOTO + PHOTO]), lambda c, y: c)
    raise SystemExit(1 if verifie_jeu.echecs else 0)


if __name__ == "__main__":
    genere()
    asyncio.run(main())
