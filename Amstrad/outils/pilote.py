"""Pilote le jeu dans konCePCja, sans fenêtre, par le port texte de l'émulateur. Sert aux essais."""
import subprocess
import tempfile
from pathlib import Path

from construit import RACINE, assemble
from emulateur import lance, ordre, port_texte

echecs = []


def controle(nom, juste, detail=""):
    print(("OK    " if juste else "ECHEC ") + nom + (f" : {detail}" if detail and not juste else ""), flush=True)
    if not juste:
        echecs.append(nom)


class Cpc:
    symboles = {}

    def __init__(self, modele=6128, photos=None, plus=()):
        if not Cpc.symboles:
            Cpc.symboles = assemble()[2]
        self.photos, self.n = Path(photos) if photos else None, 0
        self.journal = tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False)
        self.jeu = lance(["--headless", "-O", "system.limit_speed=0", *plus], modele, sortie=self.journal, image="")
        self.port = port_texte(self.jeu, self.journal.name)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        try:
            self("quit 0", 5)
            self.jeu.wait(8)
        except (OSError, SystemExit, subprocess.TimeoutExpired):
            self.jeu.kill()
            self.jeu.wait()
        self.journal.close()
        Path(self.journal.name).unlink(missing_ok=True)

    def __call__(self, commande, delai=120):
        return ordre(self.port, commande, delai)

    def trames(self, n):
        self(f"step frame {n}")

    def touches(self, *noms, apres=8):
        """Frappe des touches. "SHIFT+A" est permis."""
        for t in noms:
            self(f"input chord {t} hold=3" if "+" in t else f"input key {t} hold=3")
            self.trames(apres)

    def photo(self, nom):
        if self.photos:
            self.photos.mkdir(parents=True, exist_ok=True)
            self.n += 1
            self(f'screenshot "{(self.photos / f"{self.n:02}_{nom}.png").resolve().as_posix()}"')

    def lit(self, nom, n=1):
        """Un octet, ou n octets, à l'adresse d'un symbole."""
        r = bytes.fromhex(self(f"mem read {self.symboles[nom] if isinstance(nom, str) else nom:#x} {n} --view=ram").split()[1])
        return r if n > 1 else r[0]

    def message(self, *noms, trames=1500):
        """Attend un message du bas de l'écran. Rend son nom, ou None."""
        numeros = {self.symboles["T_" + nom]: nom for nom in noms}
        for _ in range(trames // 4):
            if self.lit("msg_num") in numeros:
                self.trames(3)
                return numeros[self.lit("msg_num")]
            self.trames(4)
        return None

    def demarre(self, disquette=None):
        """Du démarrage du CPC à l'écran titre du jeu, en français."""
        self("wait vbl 150")
        self(f'load "{Path(disquette or RACINE / "Sea-Battle.dsk").resolve().as_posix()}"')
        self('input type "run"seabat~RETURN~"')
        ouvert = self.message("LANGUE_BAS", trames=1500)
        self.trames(20)
        self.photo("langue")
        self.touches("RETURN")
        return ouvert and self.message("TITRE_BAS")
