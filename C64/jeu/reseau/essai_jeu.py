"""Joue une partie en réseau sur un vrai Commodore 64 Ultimate, contre ce programme.

Usage : essai_jeu.py ADRESSE_DU_C64 [ADRESSE_DU_SERVEUR]

Le programme en cours sur le C64 s'arrête. Les touches sont déposées dans la file du
KERNAL par l'API HTTP. Le C64 appelle l'adresse de serveur.asm ; ce programme se
connecte au même serveur (127.0.0.1 par défaut), et le C64 doit gagner.
"""
import asyncio
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent
sys.path[:0] = [str(ICI.parent.parent.parent / "Docker_Server"), str(ICI.parent.parent.parent / "Docker_Server/tests")]
from client import Client, flotte_hasard
from essai_liaison import C64
from partie import Flotte


class Essai:
    def __init__(self, c):
        self.c, self.ok = c, True

    def note(self, nom, bon, detail=""):
        self.ok &= bool(bon)
        print("OK   " if bon else "ECHEC", nom, detail, flush=True)

    async def frappe(self, touches):
        for t in touches:
            await asyncio.to_thread(self.c.ecrit, 0x0277, bytes([t]))
            await asyncio.to_thread(self.c.ecrit, 0x00C6, b"\1")
            await asyncio.sleep(0.12)

    async def ligne(self, n):
        e = await asyncio.to_thread(self.c.lit, 0x0400 + 40 * n, 40)
        return "".join(chr(v + 64) if 1 <= v <= 26 else chr(v) for v in e).strip()

    async def attend(self, n, texte, delai=20):
        for _ in range(delai * 2):
            vu = await self.ligne(n)
            if texte in vu:
                return vu
            await asyncio.sleep(0.5)
        raise AssertionError(f"ligne {n} : {vu!r}, attendu {texte!r}")

    def cases(self, flotte):
        return [f"{x}{y}" for x, y in Flotte(flotte).cases]

    async def tire(self, case):
        await self.frappe([0xC1 + int(case[1]), 0x30 + (int(case[0]) + 1) % 10, 13])

    async def joue(self, serveur):
        await asyncio.to_thread(self.c.lance, ICI.parent / "bataille_navale.prg")
        await self.attend(24, "RETURN = OK")
        await self.frappe([13])             # garde le français
        await self.attend(19, "DEUX JOUEURS EN RESEAU")
        await self.frappe([0x11, 13])
        await self.attend(2, "DEUX JOUEURS EN RESEAU")
        self.note("adresse proposée", True, await self.ligne(15))
        await self.frappe([0x11, 13])
        await self.attend(9, "DONNEZ CE CODE")
        code = (await self.ligne(12)).strip()
        self.note("appel et partie créée", len(code) == 4, code)

        a = await Client("ESSAI").ouvre(serveur, 6464)
        a.dit("J", code)
        self.note("nom du C64", await a.attend("D") == "JOUEUR")
        self.note("nom de l'adversaire", await self.attend(1, "CONTRE ESSAI"))
        await self.frappe([0x52, 13])
        flotte = flotte_hasard(a.h)
        a.dit("F", flotte)
        await a.attend("F")
        mon_tour = await a.attend("G") == "1"

        # Le client coule le torpilleur, puis tire à l'eau. Le C64 tire une fois à l'eau, puis gagne.
        vu = (await asyncio.to_thread(self.c.lit, 0x4200, 0x20))[:0x19]
        c64 = "".join(f"{vu[i]}{vu[10 + i]}{vu[20 + i]}" for i in range(5))
        siennes, miennes = self.cases(c64), self.cases(flotte)
        eau = [f"{x}{y}" for x in range(10) for y in range(10)]
        mes_tirs = siennes[-2:] + [e for e in eau if e not in siennes]
        ses_tirs = [next(e for e in eau if e not in miennes)] + miennes
        recus = {"T": [], "O": []}
        tire = False
        while True:
            if mon_tour and not tire:
                a.dit("T", mes_tirs.pop(0))
                tire = True
            elif not mon_tour and not tire:
                await self.attend(24, "A VOUS" if not recus["O"] or recus["O"][-1][2] == "0" else "VOUS REJOUEZ")
                await self.tire(ses_tirs.pop(0))
                tire = True
            type_, d = await a.suivant(30)
            if type_ == "V":
                break
            assert type_ == ("T" if mon_tour else "O"), type_ + d
            recus[type_].append(d)
            tire = False
            if d[2] == "0":
                mon_tour = not mon_tour
            elif not ses_tirs:
                tire = True                 # attend V
        self.note("le C64 gagne", d[0] == "0")
        titre = await self.attend(1, "TIRS")
        self.note("écran de fin", titre == "GAGNE ! TIRS : 18", titre)
        m = await asyncio.to_thread(self.c.lit, 0x4000, 400)
        grille = [m[100 + int(k[1]) * 10 + int(k[0])] for k in miennes]
        self.note("flotte adverse dans la mémoire", 0 not in grille and sum(v > 0 for v in m[100:200]) == 17)
        self.note("tirs reçus par le C64", {f"{k % 10}{k // 10}": m[200 + k] for k in range(100) if m[200 + k]}
                  == {t[:2]: 1 if t[2] == "0" else 2 for t in recus["T"]})
        a.dit("N")
        self.note("l'autre veut rejouer", await self.attend(24, "VEUT REJOUER"))
        await self.frappe([13])
        self.note("nouvelle partie", await a.attend("D") == "JOUEUR" and await self.attend(24, "PORTE-AVION"))
        await a.ferme()
        self.note("départ de l'autre", await self.attend(24, "EST PARTI"))
        self.note("retour au menu", await self.ligne(2) == "DEUX JOUEURS EN RESEAU")
        return self.ok


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    essai = Essai(C64(sys.argv[1]))
    sys.exit(0 if asyncio.run(essai.joue(sys.argv[2] if len(sys.argv) > 2 else "127.0.0.1")) else 1)
