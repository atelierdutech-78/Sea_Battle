"""Teste le jeu à deux dans VICE, avec un vrai serveur et le modem simulé.

Usage : verifie_reseau.py [perdre] [suite] [refus] [gagner] [abandons] [absent] [coupure]

Le serveur tourne dans ce programme : le test compare donc la mémoire du C64
avec la partie vue par le serveur. Le C64 est joué par un robot, qui joue
toutes les cases dans un ordre fixe après un court scénario. L'adversaire est un client Python.
Une version de test raccourcit les pauses du jeu.
"""
import asyncio
import random
import re
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(RACINE / "reseau"), str(RACINE.parent / "Docker_Server"), str(RACINE.parent / "Docker_Server/tests")]
from client import Client
from lignes import Liaison
from pont_modem import Pont, options_vice
from serveur import Serveur
from verifie_placement import grille_attendue
from vice import trouve_vice

# Le robot remplace GETIN. Un octet $FF du scénario : attend que l'octet suivant
# (adresse basse dans $4400) soit non nul. $FE : joue sans fin. $FD : ne fait rien.
ROBOT = """
TEST = 1
TEST_RAPIDE = 1
GETIN = $02b0               ; test_init y range JMP robot
JOY2 = $02a7
test_tours = $02aa
!source "{racine}/bataille_navale.asm"
* = fin_textes              ; après les sprites, les variables et les textes
test_init:
    lda #$7f
    sta JOY2
    lda #$4c
    sta GETIN
    lda #<robot
    sta GETIN+1
    lda #>robot
    sta GETIN+2
    lda #0
    sta robot_pos
    lda #{graine}
    sta robot_alea
    rts
robot:
    ldx robot_pos
    lda robot_scenario,x
    cmp #$ff
    beq robot_attend
    cmp #$fe
    beq robot_joue
    cmp #$fd
    beq robot_rien
    inc robot_pos
    rts
robot_attend:
    ldy robot_scenario+1,x
    lda RES,y
    beq robot_rien
    inc robot_pos
    inc robot_pos
robot_rien:
    lda #0
    rts
robot_joue:
    lda fin_vue             ; écran de fin : reste, sauf si le test rejoue
    beq robot_partie
    lda #{fin}
    rts
robot_partie:
    inc robot_alea+1
    lda robot_alea+1
    and #1                  ; une touche toutes les deux trames
    beq robot_rien
    lda robot_phase
    inc robot_phase
    and #3
    beq robot_ligne
    cmp #1
    bne robot_valide
    lda robot_alea          ; colonne
robot_colonne:
    cmp #10
    bcc robot_chiffre
    sbc #10
    bcs robot_colonne       ; toujours pris
robot_chiffre:
    ora #$30
    rts
robot_ligne:
    lda robot_alea          ; case suivante : 37 cases plus loin, modulo 100
    clc
    adc #37
    cmp #100
    bcc robot_case
    sbc #100
robot_case:
    sta robot_alea
    ldx #$c1                ; ligne A à J, avec SHIFT
robot_dizaine:
    cmp #10
    bcc robot_lettre
    sbc #10
    inx
    bne robot_dizaine       ; toujours pris
robot_lettre:
    txa
    rts
robot_valide:
    lda #13
    rts
robot_pos:
    !byte 0
robot_phase:
    !byte 0
robot_alea:
    !byte 0, 0
robot_scenario:
    !byte {scenario}
"""
ESSAIS = ["perdre", "suite", "gagner", "refus", "abandons", "absent", "coupure"]
BAS, RET, DEL = 0x11, 13, 0x14
JOUE, RIEN = 0xFE, 0xFD
FINI, CONNECTE = 4, 1


def attend(variable):
    return [0xFF, variable]


def taille(texte):
    return [ord(c) for c in texte]


class Machine:
    """VICE avec son pont. Rend la mémoire à chaque passage au label choisi."""

    def __init__(self, tmp, port_vice, scenario, graine=77, fin=0, label="attend_lit", coupe=0.0, options=""):
        self.tmp, self.graine = tmp, graine
        source = options + ROBOT.format(racine=RACINE.as_posix(), graine=graine, fin=fin,
                                        scenario=", ".join(map(str, scenario)))
        (tmp / "t.asm").write_text(source, encoding="utf-8")
        r = subprocess.run([sys.executable, str(RACINE / "outils/assemble.py"), str(tmp / "t.asm"),
                            str(tmp / "t.prg"), "all"], capture_output=True, text=True)
        if r.returncode:
            raise SystemExit("ECHEC : assemblage\n" + r.stdout)
        self.labels = dict(re.findall(r"^(\w+) = \$([0-9A-F]{4})", r.stdout, re.M))
        self.vu = tmp / "vu.bin"
        (tmp / "mon.txt").write_text(f'trace exec {self.labels[label]}\n'
                                     f'command 1 "bsave \\"{self.vu.as_posix()}\\" 0 0400 c307"\n')
        self.pont = Pont("127.0.0.1", 0, port_vice, journal=lambda *a: None)
        self.actif = True
        if coupe:
            self._abime(coupe)
        self.fil = threading.Thread(target=self._boucle, daemon=True)
        self.fil.start()
        self.proc = subprocess.Popen(
            [trouve_vice(), "-default", "-pal", "-sounddev", "dummy"] + options_vice(port_vice)
            + ["-moncommands", str(tmp / "mon.txt"), "-autostartprgmode", "1", "-autostart", str(tmp / "t.prg")],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def _abime(self, chance):
        """Perd des octets reçus par le C64."""
        h, envoie = random.Random(self.graine), self.pont.vers_vice

        def vers_vice(octets):
            if self.pont.en_ligne and b"CONNECT" not in octets:
                octets = bytes(o for o in octets if h.random() >= chance)
            if octets:
                envoie(octets)
        self.pont.vers_vice = vers_vice

    def _boucle(self):
        while self.actif:
            self.pont.tour()

    async def memoire(self, delai=20):
        """Mémoire de $0400 à $C307, records compris, au prochain passage au label."""
        for _ in range(100):            # Windows refuse pendant que VICE écrit le fichier
            try:
                self.vu.unlink(missing_ok=True)
                break
            except PermissionError:
                await asyncio.sleep(0.02)
        else:
            raise AssertionError("ancienne lecture impossible à effacer")
        for _ in range(int(delai / 0.1)):
            await asyncio.sleep(0.1)
            try:
                vu = self.vu.read_bytes()
                if len(vu) == 0xBF08:   # VICE réécrit le fichier : une lecture peut être coupée
                    return Memoire(vu)
            except OSError:
                pass
        raise AssertionError("label jamais atteint")

    def ferme(self):
        self.proc.kill()
        self.proc.wait()
        self.actif = False
        self.fil.join(2)
        self.pont.ferme()


class Memoire:
    def __init__(self, octets):
        self.octets = octets

    def __getitem__(self, a):
        return self.octets[a.start - 0x400:a.stop - 0x400] if isinstance(a, slice) else self.octets[a - 0x400]

    def ligne(self, n):
        e = self[0x400 + n * 40:0x428 + n * 40]
        return "".join(chr(v + 64) if 1 <= v <= 26 else chr(v) for v in e).strip()


class Adversaire(Client):
    async def joue_contre(self, serveur):
        """Joue une partie. Lit la flotte du C64 dans le serveur, pour finir vite."""
        from client import flotte_hasard
        flotte = flotte_hasard(self.h)
        self.dit("F", flotte)
        await self.attend("F")
        mon_tour = await self.attend("G", 60) == "1"
        salon = next(s for s in serveur.salons if any(j.nom == self.nom for j in s.joueurs))
        moi = next(j.place for j in salon.joueurs if j.nom == self.nom)
        cible = salon.partie.flottes[1 - moi]
        pleines = [f"{x}{y}" for x, y in cible.cases]
        vides = [f"{x}{y}" for x in range(10) for y in range(10) if (x, y) not in cible.cases]
        self.h.shuffle(pleines)
        self.h.shuffle(vides)
        while True:
            if mon_tour:
                self.dit("T", (pleines if self.h.random() < self.adresse else vides or pleines).pop())
            type_, d = await self.suivant(60)
            if type_ == "V":
                return d[0] == "1", salon.partie, moi
            assert type_ == ("T" if mon_tour else "O"), type_ + d
            if d[2] == "0":
                mon_tour = not mon_tour
            elif salon.partie.finie:
                mon_tour = False


def verifie_fin(m, partie, moi, gagne, note, nom, adversaire):
    """moi : place de l'adversaire, adversaire : son nom."""
    def flotte(d):
        return [(int(d[k]), int(d[k + 1]), int(d[k + 2])) for k in range(0, 15, 3)]
    c64, adverse = partie.flottes[1 - moi], partie.flottes[moi]
    g = bytes((0 if (k % 10, k // 10) not in c64.tirs else 2 if (k % 10, k // 10) in c64.cases else 1)
              for k in range(100))
    a = bytes((0 if (k % 10, k // 10) not in adverse.tirs else 2 if (k % 10, k // 10) in adverse.cases else 1)
              for k in range(100))
    note(f"{nom} : flotte du C64", m[0x4000:0x4064] == grille_attendue(flotte(c64.donnees)))
    note(f"{nom} : tirs reçus", m[0x40C8:0x412C] == g)
    note(f"{nom} : flotte adverse dévoilée", m[0x4064:0x40C8] == grille_attendue(flotte(adverse.donnees)))
    note(f"{nom} : tirs du C64", m[0x412C:0x4190] == a)
    note(f"{nom} : cases restantes", (m[0x425A], m[0x425F]) == (sum(c64.restes), sum(adverse.restes)))
    tirs = len(c64.tirs if gagne else adverse.tirs)
    titre = f"PERDU ! TIRS RECUS : {tirs}" if gagne else f"GAGNE ! TIRS : {tirs}"
    note(f"{nom} : titre", m.ligne(1) == titre, m.ligne(1))
    note(f"{nom} : vue", m.ligne(0) == "FLOTTE DE L'ADVERSAIRE", m.ligne(0))
    n = m[0xC006]                           # dernière partie des records : nom, gagnée, tirs, en réseau
    p = m[0xC008 + 16 * (n - 1):0xC018 + 16 * (n - 1)] if n else b""
    attendu = adversaire.encode().ljust(8, b"\0") + bytes([not gagne, len(adverse.tirs)])
    note(f"{nom} : records", p[:10] == attendu and p[12:] == b"\1\0\0\0", p.hex())


def compte_renvois():
    renvoie = Liaison._renvoie

    def compte(liaison, numero):
        liaison.renvois += numero != liaison.prochain
        renvoie(liaison, numero)
    Liaison.renvois, Liaison._renvoie = 0, compte


async def session(nom_essai):
    """Un essai, avec son propre serveur."""
    ok = True

    def note(nom, bon, detail=""):
        nonlocal ok
        ok &= bool(bon)
        print("OK   " if bon else "ECHEC", nom, detail, flush=True)

    serveur = Serveur()
    serveur.ping = 2.0
    ecoute = await asyncio.start_server(serveur.client, "127.0.0.1", 0)
    port = ecoute.sockets[0].getsockname()[1]
    surveillant = asyncio.create_task(serveur.surveille())
    adresse = f"127.0.0.1:{port}"
    # Garde le français, tape l'adresse du serveur d'essai, puis remonte au premier choix.
    menu = [RET, BAS, RET] + [BAS] * 4 + [RET] + [DEL] * 31 + taille(adresse) + [RET] + [0x91] * 4

    async def client(nom, adr=0.5, **k):
        a = Adversaire(nom, random.Random(nom), **k)
        a.adresse = adr
        return await a.ouvre("127.0.0.1", port)

    async def perdre(tmp):
        """Le C64 crée une partie privée, perd, puis rejoue et gagne."""
        m = Machine(tmp, 25241, menu + [BAS, RET] + [JOUE], fin=0, graine=77)
        try:
            for _ in range(300):
                await asyncio.sleep(0.1)
                if serveur.prives:
                    break
            code = next(iter(serveur.prives))
            a = await client("PAUL", 0.75)
            a.dit("J", code)
            note("perdu : nom du C64", await a.attend("D") == "JOUEUR")
            gagne, partie, moi = await a.joue_contre(serveur)
            await asyncio.sleep(1.5)
            vu = await m.memoire()
            verifie_fin(vu, partie, moi, gagne, note, "privée", "PAUL")
            note("privée : message de fin", vu.ligne(24) == "RET=NOUVELLE PARTIE   ESP=AUTRE FLOTTE", vu.ligne(24))
            a.dit("N")
            await asyncio.sleep(1)
            vu = await m.memoire()
            note("privée : l'autre veut rejouer", vu.ligne(24).startswith("L'AUTRE JOUEUR VEUT REJOUER"), vu.ligne(24))
            await a.ferme()
            await asyncio.sleep(1)
            vu = await m.memoire()
            note("privée : l'autre est parti", vu.ligne(24).startswith("L'AUTRE JOUEUR EST PARTI"), vu.ligne(24))
        finally:
            m.ferme()

    async def suite(tmp):
        """Joueur au hasard, trois parties de suite, avec des pertes d'octets."""
        m = Machine(tmp, 25242, menu + [RET, JOUE], fin=13, graine=19, coupe=0.004)
        try:
            a = await client("ANNE", 0.45)
            a.dit("A")
            t = await a.suivant()
            if t[0] == "A":
                await a.attend("D")
            for n in range(3):
                gagne, partie, moi = await a.joue_contre(serveur)
                note(f"suite : partie {n + 1} finie", partie.finie,
                     f"C64 {'perd' if gagne else 'gagne'}, {sum(len(f.tirs) for f in partie.flottes)} tirs")
                a.dit("N")
                renvois = sum(j.liaison.renvois for j in serveur.joueurs)
                r = await a.suivant()
                if r[0] == "N":
                    r = await a.suivant()
                assert r[0] == "D", r
            note("suite : lignes perdues puis renvoyées", renvois > 0, renvois)
            await a.ferme()
        finally:
            m.ferme()

    async def gagner(tmp):
        """L'adversaire joue d'abord toutes les cases vides : le C64 gagne."""
        m = Machine(tmp, 25247, menu + [BAS, RET, JOUE], fin=0, graine=41)
        try:
            for _ in range(300):
                await asyncio.sleep(0.1)
                if serveur.prives:
                    break
            a = await client("EVE", 0)
            a.dit("J", next(iter(serveur.prives)))
            await a.attend("D")
            gagne, partie, moi = await a.joue_contre(serveur)
            await asyncio.sleep(1.5)
            verifie_fin(await m.memoire(), partie, moi, gagne, note, "victoire", "EVE")
            note("victoire : le C64 gagne", not gagne)
            await a.ferme()
        finally:
            m.ferme()

    async def abandons(tmp):
        """L'adversaire part pendant le placement ; le C64 revient au menu et raccroche."""
        m = Machine(tmp, 25243, menu + [RET, RIEN])
        try:
            a = await client("LUC")
            for _ in range(300):
                await asyncio.sleep(0.1)
                if serveur.attente and serveur.attente.joueurs[0].nom == "JOUEUR":
                    break
            a.dit("A")
            await a.attend("D")
            await asyncio.sleep(1)
            await a.ferme()
            await asyncio.sleep(2)
            vu = await m.memoire()
            note("abandon : retour au menu", vu.ligne(2) == "DEUX JOUEURS EN RESEAU" and
                 vu.ligne(24) == "L'AUTRE JOUEUR EST PARTI", vu.ligne(24))
            note("abandon : liaison fermée", not m.pont.appel and vu[0x4400] == 0)
        finally:
            m.ferme()

    async def refus(tmp):
        """Code inconnu, puis serveur absent."""
        m = Machine(tmp, 25244, menu + [BAS, BAS, RET] + taille("ZZZZ") + [RET, RIEN])
        try:
            for _ in range(250):
                await asyncio.sleep(0.1)
                if m.pont.appel:
                    break
            await asyncio.sleep(4)
            vu = await m.memoire()
            note("code inconnu : message", vu.ligne(24) == "CE CODE N'EXISTE PAS", vu.ligne(24))
            note("code inconnu : liaison fermée", not m.pont.appel)
        finally:
            m.ferme()

    async def absent(tmp):
        fichu = [RET, BAS, RET] + [BAS] * 4 + [RET] + [DEL] * 31 + taille("127.0.0.1:9") + [RET] + [0x91] * 4 + [RET, RIEN]
        m = Machine(tmp, 25245, fichu)
        try:
            await asyncio.sleep(22)
            vu = await m.memoire()
            note("serveur absent : message", vu.ligne(24) == "LE SERVEUR NE REPOND PAS", vu.ligne(24))
        finally:
            m.ferme()

    async def coupure(tmp):
        """Le serveur coupe la liaison pendant la partie."""
        m = Machine(tmp, 25246, menu + [BAS, RET, RIEN], options="")
        try:
            for _ in range(300):
                await asyncio.sleep(0.1)
                j = next((j for j in serveur.joueurs if j.salon and j.salon.code), None)
                if j and j.salon.code in serveur.prives and m.pont.appel \
                        and m.pont.appel.getsockname() == j.ecrit.get_extra_info("peername"):
                    break
            await asyncio.sleep(1)
            j.ecrit.transport.abort()
            await asyncio.sleep(3)
            vu = await m.memoire()
            note("coupure : message", vu.ligne(24) == "LIAISON AVEC LE SERVEUR PERDUE", vu.ligne(24))
        finally:
            m.ferme()

    async def essai(f):
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
            try:
                await asyncio.wait_for(f(Path(tmp)), 110)
            except Exception as e:
                note(f.__name__, False, f"{type(e).__name__} {e}")

    await essai(next(f for f in (perdre, suite, refus, gagner, abandons, absent, coupure)
                     if f.__name__ == nom_essai))
    surveillant.cancel()
    ecoute.close()
    return ok


async def main(noms):
    compte_renvois()
    noms = noms or ESSAIS
    ok = []
    for k in range(0, len(noms), 4):        # quatre machines à la fois au plus
        ok += await asyncio.gather(*map(session, noms[k:k + 4]))
    return 0 if all(ok) else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(asyncio.run(main(sys.argv[1:])))
