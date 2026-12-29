"""Tests du serveur en marche : python tests/test_serveur.py [adresse] [port] [duos] [perte]"""
import asyncio
import random
import sys
import time

from client import Client, flotte_hasard

ADRESSE = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 6464
DUOS = int(sys.argv[3]) if len(sys.argv) > 3 else 150
PERTE = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0


async def nouveau(nom, **k):
    return await Client(nom, **k).ouvre(ADRESSE, PORT)


async def duo_prive(a, b):
    a.dit("C")
    b.dit("J", await a.attend("C"))
    assert await a.attend("D") == b.nom and await b.attend("D") == a.nom


def verifie(ra, rb):
    """Les deux joueurs ont vu la même partie."""
    (ga, fa, sa, flotte_a, vue_a), (gb, fb, sb, flotte_b, vue_b) = ra, rb
    assert ga != gb and fa == sb and fb == sa, "les deux joueurs n'ont pas vu les mêmes tirs"
    assert vue_a == flotte_b and vue_b == flotte_a
    gagnant = fa if ga else fb
    assert sum(t[2] != "0" for t in gagnant) == 17


async def essai_duo(i):
    h = random.Random(i)
    a, b = await asyncio.gather(*(nouveau(f"{c}{i}", perte=PERTE) for c in "AB"))
    await asyncio.sleep(h.random())
    await duo_prive(a, b)
    parties = 1 + i % 2
    for n in range(parties):
        verifie(*await asyncio.gather(a.joue(), b.joue()))
        if n + 1 < parties:
            a.dit("N")
            await b.attend("N")
            b.dit("N")
            assert await a.attend("D") == b.nom and await b.attend("D") == a.nom
    renvois = a.renvois + b.renvois
    await a.ferme()
    await b.ferme()
    return parties, renvois


async def essai_publics(n):
    """n joueurs demandent un adversaire quelconque : n / 2 duos distincts."""
    js = await asyncio.gather(*(nouveau(f"P{i}", perte=PERTE) for i in range(n)))
    noms = {j.nom: j for j in js}

    async def cherche(j):
        j.dit("A")
        m = await j.suivant()
        if m[0] == "A":
            m = await j.suivant()
        assert m[0] == "D"
        return m[1]
    adversaires = dict(zip(noms, await asyncio.gather(*map(cherche, js))))
    assert all(adversaires[adversaires[k]] == k != adversaires[k] for k in noms)
    resultats = dict(zip(noms, await asyncio.gather(*(j.joue() for j in js))))
    for k in noms:
        verifie(resultats[k], resultats[adversaires[k]])
    for j in js:
        await j.ferme()


async def essai_refus():
    a, b, c = [await nouveau(n) for n in ("REFA", "REFB", "REFC")]
    a.dit("T", "00")
    assert await a.attend("E") == "4"
    a.dit("Q")
    assert await a.attend("E") == "4"
    a.dit("J", "ZZZZ")
    assert await a.attend("E") == "3"
    a.dit("Z")
    assert await a.attend("E") == "2"
    a.dit("C")
    code = await a.attend("C")
    a.dit("F", flotte_hasard(a.h))
    assert await a.attend("E") == "4"
    b.dit("J", code)
    await a.attend("D")
    await b.attend("D")
    c.dit("J", code)                        # troisième joueur sur le même code
    assert await c.attend("E") == "3"
    a.dit("F", "0" * 15)
    assert await a.attend("E") == "5"
    for j in (a, b):
        j.dit("F", "000010020030040")
        await j.attend("F")
    premier, second = (a, b) if await a.attend("G") == "1" else (b, a)
    await b.attend("G")
    second.dit("T", "00")
    assert await second.attend("E") == "4"
    premier.dit("T", "00")
    assert await premier.attend("T") == "001" and await second.attend("O") == "001"
    premier.dit("T", "00")
    assert await premier.attend("E") == "6"
    premier.dit("N")
    assert await premier.attend("E") == "4"
    # L'un quitte, l'autre revient au choix et peut rejouer avec quelqu'un d'autre.
    premier.dit("Q")
    assert await premier.attend("H") == "1S"
    await second.attend("X")
    await duo_prive(second, c)
    # Coupure brutale.
    c.ecrit.transport.abort()
    await second.attend("X", 5)
    await duo_prive(premier, second)
    verifie(*await asyncio.gather(premier.joue(), second.joue()))


async def essai_confirmation():
    """Le tir suivant attend S, si l'autre joueur a annoncé qu'il l'envoie."""
    a, b = await nouveau("TIREUR"), await nouveau("LENT")
    b.dit("S")
    await duo_prive(a, b)
    for j in (a, b):
        j.dit("F", "000010020030040")
        await j.attend("F")
    if await a.attend("G") == "0":
        b.dit("T", "99")                    # a ne confirme pas : rien n'attend
        await b.attend("T")
        await a.attend("O")
    await b.attend("G")
    a.dit("T", "00")
    assert await a.attend("T") == "001" and await b.attend("O") == "001"
    a.dit("T", "10")
    a.dit("T", "20")
    assert await a.attend("E") == "4"       # un seul tir retenu
    await asyncio.sleep(1)
    assert a.recus.empty() and b.recus.empty(), "le tir n'a pas attendu"
    b.dit("S")
    assert await b.attend("O") == "101" and await a.attend("T") == "101"
    a.dit("T", "10")                        # case déjà jouée : refusée après S
    b.dit("S")
    assert await a.attend("E") == "6"
    a.dit("T", "20")
    assert await a.attend("T", 2) == "201"
    await b.attend("O")
    t = time.monotonic()
    a.dit("T", "30")                        # S perdu : le tir passe quand même
    assert await a.attend("T") == "301" and 6 < time.monotonic() - t < 10
    await b.attend("O")
    a.dit("T", "31")
    await a.ferme()                         # départ avec un tir retenu
    await b.attend("X", 5)
    await b.ferme()


async def essai_mauvais_clients():
    j = await Client("X").ouvre(ADRESSE, PORT, accueil=False)
    j.dit("H", "9NICO")
    assert await j.attend("E") == "1"
    await j.attend("fermé", 5)
    j = await Client("X").ouvre(ADRESSE, PORT, accueil=False)
    j.dit("C")                              # sans se présenter
    assert await j.attend("E") == "2"
    j = await nouveau("DEVINE")
    for _ in range(10):
        j.dit("J", "ZZZZ")
        assert await j.attend("E") == "3"
    await j.attend("fermé", 5)
    for octets in (random.Random(1).randbytes(200_000), b"<" * 100_000, b"<" + b"A" * 100_000,
                   b"GET / HTTP/1.1\r\n\r\n", b"<00R00\r" * 5000):
        try:
            lit, ecrit = await asyncio.open_connection(ADRESSE, PORT)
            ecrit.write(octets)
            await asyncio.wait_for(ecrit.drain(), 5)
            ecrit.close()
        except (OSError, TimeoutError):
            pass
    a, b = await nouveau("APRES1"), await nouveau("APRES2")
    await duo_prive(a, b)


async def main():
    ok = True

    async def note(nom, essai):
        nonlocal ok
        t = time.monotonic()
        try:
            detail = await asyncio.wait_for(essai, 100) or ""
            print("OK   ", nom, detail, f"({time.monotonic() - t:.1f} s)", flush=True)
        except Exception as e:
            ok = False
            print("ECHEC", nom, ":", type(e).__name__, e, flush=True)

    async def foule():
        r = await asyncio.gather(*(essai_duo(i) for i in range(DUOS)))
        return f": {sum(p for p, _ in r)} parties, {sum(n for _, n in r)} demandes de renvoi"

    if not PERTE:
        await note("refus, abandon, coupure", essai_refus())
        await note("confirmation des tirs", essai_confirmation())
        await note("mauvais clients", essai_mauvais_clients())
    await note(f"{DUOS} duos privés en même temps", foule())
    if not PERTE:
        await note("100 joueurs sans code, en même temps", essai_publics(100))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(asyncio.run(main()))
