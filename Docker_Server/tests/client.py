"""Client de test : joue comme un C64, avec pertes simulées si besoin."""
import asyncio
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from lignes import Liaison
from partie import TAILLES


def flotte_hasard(h):
    prises, r = set(), ""
    for taille in TAILLES:
        while True:
            x, y, sens = h.randrange(10), h.randrange(10), h.randrange(2)
            cases = {(x, y + k) if sens else (x + k, y) for k in range(taille)}
            if max(max(c) for c in cases) < 10 and not cases & prises:
                break
        prises |= cases
        r += f"{x}{y}{sens}"
    return r


TACHES = set()              # garde les tâches en vie jusqu'à la fin du test


class Client:
    def __init__(self, nom, h=None, perte=0.0):
        self.nom, self.h, self.perte = nom, h or random.Random(nom), perte
        self.recus = asyncio.Queue()
        self.renvois = 0

    async def ouvre(self, adresse, port, accueil=True):
        self.lit, self.ecrit = await asyncio.open_connection(adresse, port)
        self.liaison = Liaison("<", ">", self._envoie)
        self.tache = asyncio.create_task(self._ecoute())
        TACHES.add(self.tache)
        if accueil:
            self.dit("H", "1" + self.nom)
            assert (await self.attend("H"))[0] == "1"
        return self

    def _abime(self, octets):
        """Perd des octets au hasard, comme une réception trop lente."""
        if not self.perte:
            return octets
        return bytes(o for o in octets if self.h.random() >= self.perte)

    def _envoie(self, octets):
        self.renvois += octets[3:4] == b"R"
        self.ecrit.write(self._abime(octets))

    def dit(self, type_, donnees=""):
        self.liaison.dit(type_, donnees)

    async def _ecoute(self):
        try:
            while octets := await self.lit.read(256):
                for m in self.liaison.lit(self._abime(octets)):
                    if m[0] == "P":
                        self.dit("K")
                    else:
                        self.recus.put_nowait(m)
        except OSError:
            pass
        self.recus.put_nowait(("fermé", ""))

    async def suivant(self, delai=40):
        return await asyncio.wait_for(self.recus.get(), delai)

    async def attend(self, type_, delai=40):
        m = await self.suivant(delai)
        assert m[0] == type_, f"{self.nom} : attendu {type_}, reçu {m}"
        return m[1]

    async def ferme(self):
        self.tache.cancel()
        self.ecrit.close()

    async def joue(self):
        """Joue une partie depuis D. Rend (gagné, tirs faits, tirs reçus, flotte, flotte adverse)."""
        flotte = flotte_hasard(self.h)
        self.dit("F", flotte)
        await self.attend("F")
        mon_tour = await self.attend("G") == "1"
        cases = [f"{x}{y}" for x in range(10) for y in range(10)]
        self.h.shuffle(cases)
        faits, recus = [], []
        while True:
            if mon_tour:
                self.dit("T", cases[-1])
            type_, d = await self.suivant()
            if type_ == "V":
                return d[0] == "1", faits, recus, flotte, d[1:]
            assert type_ == ("T" if mon_tour else "O"), f"{self.nom} : {type_}{d} hors de son tour"
            if mon_tour:
                assert d[:2] == cases.pop()
            (faits if mon_tour else recus).append(d)
            if d[2] == "0":
                mon_tour = not mon_tour
            elif len({t[:2] for t in (faits if mon_tour else recus) if t[2] != "0"}) == 17:
                mon_tour = False            # attend V
                type_, d = await self.suivant()
                assert type_ == "V"
                return d[0] == "1", faits, recus, flotte, d[1:]
