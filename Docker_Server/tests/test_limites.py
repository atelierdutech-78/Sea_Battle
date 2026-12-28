"""Tests des limites : python tests/test_limites.py [adresse] [port]

Le serveur doit tourner avec BN_JOUEURS_MAX=20 BN_PING=1 BN_SILENCE=4 BN_ACCUEIL=3.
"""
import asyncio
import sys
import time

from client import Client

ADRESSE = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 6465


async def main():
    ok = True

    def note(nom, bon, detail=""):
        nonlocal ok
        ok &= bool(bon)
        print("OK   " if bon else "ECHEC", nom, detail)

    # Sans se présenter : fermé après BN_ACCUEIL.
    t = time.monotonic()
    muet = await Client("X").ouvre(ADRESSE, PORT, accueil=False)
    await muet.attend("fermé", 10)
    note("liaison sans présentation fermée", 2 < time.monotonic() - t < 7, f"{time.monotonic() - t:.1f} s")

    # Un joueur qui ne répond plus à P est coupé, et l'autre est prévenu.
    a = await Client("A").ouvre(ADRESSE, PORT)
    b = await Client("B").ouvre(ADRESSE, PORT)
    a.dit("C")
    b.dit("J", await a.attend("C"))
    await a.attend("D")
    await b.attend("D")
    t = time.monotonic()
    b.tache.cancel()
    await a.attend("X", 10)
    note("joueur muet coupé, l'autre prévenu", 3 < time.monotonic() - t < 9, f"{time.monotonic() - t:.1f} s")
    note("le joueur qui répond reste connecté", a.recus.empty())
    await a.ferme()
    b.ecrit.close()
    await asyncio.sleep(0.5)

    js = [await Client(f"J{i}").ouvre(ADRESSE, PORT) for i in range(20)]
    trop = await Client("TROP").ouvre(ADRESSE, PORT, accueil=False)
    note("serveur plein : refus", await trop.attend("E", 5) == "7")
    for j in js:
        await j.ferme()
    await asyncio.sleep(0.5)
    await (await Client("ENCORE").ouvre(ADRESSE, PORT)).ferme()
    note("place libérée ensuite", True)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(asyncio.run(main()))
