"""Teste l'étape 2 dans VICE : saisie du joueur, puis 1280 flottes au hasard.

Usage : verifie_placement.py [dossier des captures]
Une version de test du jeu lit un joystick et des touches simulés, joués par interruption.
"""
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from genere_donnees import RACINE, lire_spec
from langues import DEPART, LANGUES
from vice import trouve_vice

TAILLES = [5, 4, 3, 3, 2]
FORMES = [((71, 72, 72, 76, 72, 72, 72, 72, 70), (94, 96, 96, 99, 96, 96, 96, 96, 92)),
          ((66, 68, 68, 69, 67, 68, 70), (82, 86, 86, 89, 84, 86, 92)),
          ((77, 78, 79, 78, 80), (100, 101, 103, 101, 104)),
          ((77, 78, 79, 78, 80), (100, 101, 103, 101, 104)),
          ((66, 69, 70), (82, 89, 92))]
HAUT, BAS, GAUCHE, DROITE, FEU = 1, 2, 4, 8, 16
FLOTTES_PAR_LOT = 320

SAISIE = """
TEST = 1
JOY2 = $02a7
test_tours = $02aa
{options}
!source "{racine}/bataille_navale.asm"
* = fin_textes              ; après les sprites, les variables et les textes
test_init:
    lda #$7f
    sta JOY2
    lda #1
    sta $02a8
    lda #0
    sta $02a9
    sta test_tours
    lda #<scenario
    sta $f5
    lda #>scenario
    sta $f6
    sei
    lda #<test_irq
    sta $0314
    lda #>test_irq
    sta $0315
    cli
    rts
test_irq:
    dec $02a8
    bne test_fin
    ldy #0
    lda ($f5),y
    beq test_arret
    sta $02a8
    iny
    lda ($f5),y
    sta JOY2
    iny
    lda ($f5),y
    beq test_avance
!ifdef TEST_STOP {{
    ldx fin_vue             ; clavier coupé pendant l'écran de fin
    bne test_avance
}}
    sta $0277
    lda #1
    sta $c6
test_avance:
    lda $f5
    clc
    adc #3
    sta $f5
    bcc test_fin
    inc $f6
test_fin:
    jmp $ea31
test_arret:
    inc $02a8
    lda $02a9
    bne test_fin
    inc $02a9
repere:
    nop
    jmp $ea31
scenario:
{scenario}
    !byte 0
{code}
"""

HASARD = """
SANS_TEXTES = 1
* = $0801
    !word fin_basic
    !word 10
    !byte $9e
    !text "2061"
    !byte 0
fin_basic:
    !word 0
    lda #$36                ; masque la ROM BASIC : les grilles vont de $5000 à $CCFF
    sta $01
    lda #<{graine}
    sta alea
    lda #>{graine}
    sta alea+1
    lda #$00
    sta alea+2
    sta alea+3
    sta $f5
    lda #$50
    sta $f6
    lda #<{lot}
    sta $02a8
    lda #>{lot}
    sta $02a9
lot_suivant:
    lda #CAMP_ORDI
    jsr place_hasard
    ldy #99
lot_copie:
    lda FLOTTE_O,y
    sta ($f5),y
    dey
    bpl lot_copie
    lda $f5
    clc
    adc #100
    sta $f5
    bcc lot_compte
    inc $f6
lot_compte:
    lda $02a8
    bne lot_bas
    dec $02a9
lot_bas:
    dec $02a8
    lda $02a8
    ora $02a9
    bne lot_suivant
repere:
    nop
lot_fin:
    jmp lot_fin
!source "{racine}/constantes.asm"
!source "{racine}/langues.asm"
!source "{racine}/hasard.asm"
!source "{racine}/saisie.asm"
!source "{racine}/plateau.asm"
!source "{racine}/placement.asm"
!source "{racine}/son.asm"
; Hors sujet ici : réseau, retour au titre et textes.
res_trame:
affiche_texte:
attend_reseau:
res_quitte:
retour_titre:
records_retour:
    rts
!source "{racine}/donnees_ecran.asm"
"""


def execute(source, zones, cycles, capture=None, wav=None, plus=()):
    """Assemble, lance dans VICE et renvoie les zones de RAM lues au label repere."""
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        (tmp / "t.asm").write_text(source, encoding="utf-8")
        r = subprocess.run([sys.executable, str(RACINE / "outils/assemble.py"), str(tmp / "t.asm"),
                            str(tmp / "t.prg"), "repere"], capture_output=True, text=True)
        m = re.search(r"^repere = \$([0-9A-F]{4})", r.stdout, re.M)
        if r.returncode or not m:
            raise SystemExit("ECHEC : assemblage\n" + r.stdout + r.stderr)
        cmds = ["bank ram"]
        for i, (debut, longueur) in enumerate(zones):
            if debut == 0xD800:
                cmds.append("bank io")
            cmds.append(f'bsave \\"{(tmp / f"z{i}.bin").as_posix()}\\" 0 {debut:04x} {debut + longueur - 1:04x}')
        lignes = [f"trace exec {m.group(1)}"] * len(cmds)
        lignes += [f'command {n} "{c}"' for n, c in enumerate(cmds, 1)]
        (tmp / "mon.txt").write_text("\n".join(lignes) + "\n")
        args = [trouve_vice(), "-default", "-pal",
                "-moncommands", str(tmp / "mon.txt"), "-limitcycles", str(cycles)]
        if wav:                             # sans -warp, qui coupe le son
            args += ["-sound", "-sounddev", "wav", "-soundarg", str(wav)]
        else:
            args += ["-warp", "-sounddev", "dummy"]
        if capture:
            capture.unlink(missing_ok=True)
            args += ["-exitscreenshot", capture.as_posix()]
        r = subprocess.run(args + [*plus, "-autostartprgmode", "1", "-autostart", str(tmp / "t.prg")],
                           capture_output=True, text=True, errors="replace", timeout=55)
        try:
            return [(tmp / f"z{i}.bin").read_bytes() for i in range(len(zones))]
        except FileNotFoundError:
            raise SystemExit("ECHEC : label repere non atteint\n" + r.stdout[-1500:])


def touches(texte):
    return [(8, 0, ord(c)) for c in texte]


def decoupe(etapes):
    """Une durée tient sur un octet : coupe les longues étapes, sans répéter la touche."""
    r = []
    for d, j, k in etapes:
        while d > 250:
            r.append((250, j, k))
            d, k = d - 250, 0
        r.append((d, j, k))
    return r


def touches_langue(langue):
    """Touches de la page des langues, à partir du français."""
    ecart = LANGUES.index(langue) - DEPART
    return ("\x11" if ecart > 0 else "\x91") * abs(ecart)


def joue(etapes, nom, sortie, options="", code="", titre=True, wav=None, langue="FR", plus=()):
    """Choisit la langue, ou reste sur la page des langues avec None. titre : passe aussi l'écran titre."""
    passe = touches("\r") + [(8, 0, 0)]
    if langue:
        etapes = touches(touches_langue(langue)) + passe + (passe if titre else []) + etapes
    lignes = "\n".join(f"    !byte {d}, {0x7F & ~j}, {k}" for d, j, k in [(30, 0, 0)] + decoupe(etapes) + [(30, 0, 0)])
    trames = 60 + sum(e[0] for e in etapes)
    t = execute(SAISIE.format(racine=RACINE.as_posix(), scenario=lignes, options=options, code=code),
                   [(0x4000, 0x400), (0x0400, 1000), (0xD800, 1000), (0x02AA, 1), (0xD000, 0x30)],
                   12_000_000 + trames * 20_000, sortie / f"{nom}.png", wav, plus)
    return t[:3] + [t[3] + t[4]]          # tours de l'ordinateur, puis registres du VIC


def bateaux(vars_, camp):
    return [tuple(vars_[base + camp * 5 + i] for base in (0x200, 0x20A, 0x214)) for i in range(5)]


def grille_attendue(flotte):
    g = bytearray(100)
    for i, (x, y, v) in enumerate(flotte):
        for k in range(TAILLES[i]):
            g[(y + k * v) * 10 + x + k * (1 - v)] = i + 1
    return bytes(g)


def flotte_valide(g):
    """Contrôle indépendant : chaque bateau est une ligne de cases voisines."""
    for i, n in enumerate(TAILLES, 1):
        c = [divmod(k, 10) for k in range(100) if g[k] == i]
        if len(c) != n:
            return False
        dl, dc = c[-1][0] - c[0][0], c[-1][1] - c[0][1]
        if (dl, dc) not in ((0, n - 1), (n - 1, 0)):
            return False
    return sum(1 for v in g if v) == 17 and max(g) <= 5


def ecran_attendu(flotte, apercu=None):
    """Écran de la spécification plus les bateaux, sans la ligne 24."""
    _, ecran, couleurs = lire_spec()
    e, c = [l[:] for l in ecran[:24]], [l[:] for l in couleurs[:24]]
    dessins = [(i, b, 15) for i, b in enumerate(flotte)]
    if apercu:
        dessins.append((len(flotte), apercu[0], apercu[1]))
    for i, (x, y, v), coul in dessins:
        for k, code in enumerate(FORMES[i][v]):
            e[4 + 2 * y + k * v][3 + 2 * x + k * (1 - v)] = code
            c[4 + 2 * y + k * v][3 + 2 * x + k * (1 - v)] = coul
    return bytes(sum(e, [])), bytes(sum(c, []))


def viseur(t):
    """Case montrée par le sprite, ou None s'il est caché. t : quatrième zone rendue par joue."""
    vic = t[1:]
    if not vic[0x15] & 1:
        return None
    assert vic[0x10] & 1 == 0 and vic[0x17] & 1 == 0 and vic[0x1D] & 1 == 0 and vic[0x27] & 15 == 1
    x, y = (vic[0] - 40) / 16, (vic[1] - 76) / 16
    assert x == int(x) and y == int(y)
    return int(x), int(y)


def message(ecran):
    return "".join(chr(v + 64) if 1 <= v <= 26 else chr(v) for v in ecran[960:]).rstrip()


def main():
    sortie = Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.gettempdir()).resolve()
    ok_global = True

    def note(nom, ok, detail=""):
        nonlocal ok_global
        ok_global &= ok
        print("OK   " if ok else "ECHEC", nom, detail)

    repos = (4, 0, 0)
    # Porte-avions vertical en C4, puis refus du croiseur au même endroit.
    debut = touches("C4 \r") + touches("\r")
    # Croiseur horizontal : A10 est ramené à A7.
    croiseur = touches(" \xc10\r")          # SHIFT + A
    # Sous-marin 1 au clavier : J1 à J2 au curseur, retour, puis validation.
    sm1 = touches("J1\x1d\x9d\x11\r")
    # Sous-marin 2 au joystick : droite, orientation verticale (J devient H), feu bref.
    sm2 = [(4, DROITE, 0), repos, (4, FEU, 0), (4, FEU | HAUT, 0), (4, FEU, 0), repos,
           (4, HAUT, 0), repos, (4, FEU, 0), repos]
    # Torpilleur : direction tenue, donc répétition jusqu'au bord, puis feu bref.
    to = [(120, DROITE, 0), repos, (120, BAS, 0), repos, (4, GAUCHE, 0), repos,
          (4, FEU, 0), (4, FEU | GAUCHE, 0), (4, FEU, 0), repos, (4, HAUT, 0), repos, (4, FEU, 0), repos]
    complet = debut + croiseur + sm1 + sm2 + to
    flotte = [(3, 2, 1), (6, 0, 0), (0, 9, 0), (1, 6, 1), (8, 7, 0)]

    scenarios = {
        "repos": [(120, 0, 0)],
        "apercu": touches("C4 "),
        "refus": debut,
        "pret": complet,
        "complet": complet + touches("\r"),
        "hasard": touches("RR\r"),
    }
    lots = [0x1234, 0xBEEF, 0x0001, 0x7A5C]
    with ThreadPoolExecutor(4) as pool:
        jeux = {n: pool.submit(joue, s, n, sortie) for n, s in scenarios.items()}
        hasards = [pool.submit(execute, HASARD.format(racine=RACINE.as_posix(), graine=g, lot=FLOTTES_PAR_LOT),
                               [(0x5000, FLOTTES_PAR_LOT * 100)], 150_000_000) for g in lots]
        jeux = {n: f.result() for n, f in jeux.items()}
        hasards = [f.result()[0] for f in hasards]

    def compare(nom, posee, apercu, texte, partie=False):
        """partie : le placement est fini, l'écran montre les tirs et cache les flottes."""
        v, e, c, t = jeux[nom]
        ae, ac = ecran_attendu([]) if partie else ecran_attendu(posee, apercu)
        note(f"{nom} : viseur", viseur(t) == ((4, 4) if partie else None))
        note(f"{nom} : écran", e[:960] == ae)
        note(f"{nom} : couleurs", bytes(x & 15 for x in c[:960]) == ac)
        note(f"{nom} : message", message(e) == texte, message(e))
        if len(posee) == 5:
            note(f"{nom} : positions", bateaux(v, 0) == posee, str(bateaux(v, 0)))
        note(f"{nom} : grille du joueur", v[:100] == grille_attendue(posee))

    compare("repos", [], ((0, 0, 0), 7), "PORTE-AVION RET=OK ESP=TOURNER R=HASARD")
    compare("apercu", [], ((3, 2, 1), 7), "PORTE-AVION RET=OK ESP=TOURNER R=HASARD")
    compare("refus", flotte[:1], ((3, 2, 1), 10), "IMPOSSIBLE : UN BATEAU EST DEJA LA")
    compare("pret", flotte, None, "FLOTTE PRETE   RET=VALIDER   R=HASARD")
    note("refus : son", jeux["refus"][0][0x278] == 1)
    note("pret : son", jeux["pret"][0][0x278] == 0)
    compare("complet", flotte, None, "A VOUS   RET=TIRER   ESP=MA FLOTTE", True)
    compare("hasard", bateaux(jeux["hasard"][0], 0), None, "A VOUS   RET=TIRER   ESP=MA FLOTTE", True)
    for nom in ("complet", "hasard"):
        v = jeux[nom][0]
        note(f"{nom} : flottes valides", flotte_valide(v[:100]) and flotte_valide(v[100:200]))
        note(f"{nom} : ordinateur, tables et grille", v[100:200] == grille_attendue(bateaux(v, 1)))
        note(f"{nom} : flottes différentes", v[:100] != v[100:200])

    grilles = [lot[i:i + 100] for lot in hasards for i in range(0, len(lot), 100)]
    bonnes = sum(map(flotte_valide, grilles))
    note("placements au hasard", bonnes == len(grilles) >= 1000,
         f"{bonnes}/{len(grilles)} valides, {len(set(grilles))} différents")
    occupation = [sum(1 for g in grilles if g[k]) for k in range(100)]
    note("toutes les cases servent", min(occupation) > 0, f"de {min(occupation)} à {max(occupation)} fois")
    horizontaux = sum(1 for g in grilles for i in range(1, 6) if g[g.index(i) + 1:g.index(i) + 2] == bytes([i]))
    part = horizontaux / (5 * len(grilles))
    note("sens équilibrés", 0.45 < part < 0.55, f"{part:.1%} horizontaux")
    return 0 if ok_global else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
