"""Joue des parties entre la version PC et la vraie version C64, dans VICE.

Usage : essai_c64.py [PROGRAMME_ROBOT]
Sans argument, compile et lance l'exemple « robot ». Le serveur tourne dans ce programme :
le test compare la mémoire du C64 et le résultat de la version PC avec la partie du serveur.
Le C64 passe par son pilote de modem et par le modem simulé, comme en vrai.
"""
import asyncio
import json
import subprocess
import sys
import tempfile
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ICI.parent / "C64/outils"))
from verifie_reseau import BAS, CONNECTE, DEL, JOUE, RET, Machine, attend, taille, verifie_fin
from serveur import Serveur

PORT = 16480


def robot():
    """Compile l'exemple « robot » et rend son chemin."""
    r = subprocess.run(["cargo", "build", "--example", "robot", "--message-format=json"], cwd=ICI,
                       stdout=subprocess.PIPE, text=True, encoding="utf-8", check=True)
    messages = [json.loads(ligne) for ligne in r.stdout.splitlines()]
    return next(m["executable"] for m in messages if m.get("target", {}).get("name") == "robot" and m.get("executable"))


async def attend_que(condition, delai):
    for _ in range(int(delai * 10)):
        if condition():
            return True
        await asyncio.sleep(0.1)
    return False


async def essai(programme, port, graine, prive):
    """Une partie. prive : le C64 crée une partie privée, et le PC donne le code."""
    serveur = Serveur()
    tache = asyncio.create_task(serveur.lance("127.0.0.1", port))
    # Langue de départ, menu réseau, adresse du serveur, choix, puis placement au hasard.
    scenario = [RET, BAS, RET] + [BAS] * 4 + [RET] + [DEL] * 31 + taille(f"127.0.0.1:{port}") + [RET]
    scenario += [0x91] * (3 if prive else 4) + [RET] + attend(CONNECTE) + [JOUE]
    with tempfile.TemporaryDirectory() as tmp:
        c64 = Machine(Path(tmp), port + 100, scenario, graine)
        try:
            assert await attend_que(lambda: serveur.prives if prive else serveur.attente, 40), "le C64 n'appelle pas"
            salon = next(iter(serveur.salons))
            args = [f"127.0.0.1:{port}"] + ([salon.code] if prive else [])
            pc = await asyncio.create_subprocess_exec(programme, *args, stdout=subprocess.PIPE)
            assert await attend_que(lambda: salon.partie, 20), "le PC ne rejoint pas"
            partie = salon.partie
            sortie, _ = await asyncio.wait_for(pc.communicate(), 280)
            return partie, sortie.decode().strip(), await c64.memoire()
        finally:
            c64.ferme()
            tache.cancel()


async def main():
    programme = sys.argv[1] if len(sys.argv) > 1 else robot()
    essais = await asyncio.gather(essai(programme, PORT, 77, False), essai(programme, PORT + 1, 31, True))
    ok = True

    def note(nom, bon, detail=""):
        nonlocal ok
        ok &= bool(bon)
        print("OK   " if bon else "ECHEC", nom, detail)

    for nom, (partie, sortie, m) in zip(("joueur au hasard", "partie privée"), essais):
        note(f"{nom} : partie finie", partie.finie)
        gagne = partie.flottes[0].coulee    # le C64 est le joueur 0, le PC le joueur 1
        tirs = len(partie.flottes[0 if gagne else 1].tirs)
        attendu = f"GAGNE ! TIRS : {tirs}" if gagne else f"PERDU ! TIRS RECUS : {tirs}"
        note(f"{nom} : résultat du PC", sortie == f"contre JOUEUR : {attendu}", sortie)
        verifie_fin(m, partie, 1, gagne, note, nom, "RUST")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(asyncio.run(main()))
