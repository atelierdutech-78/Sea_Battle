"""Assembleur 6502 pour la syntaxe C64Studio utilisée par ce projet. Demande seulement Python 3.9.

Usage : assemble.py SOURCE.asm SORTIE.prg [all | LABEL]
Le dernier argument affiche l'adresse de tous les labels, ou d'un seul.

Directives : !source !byte !word !text !ifdef !ifndef !if !for !end !error, et * = adresse.
Toute autre directive est refusée. Les octets entre deux blocs valent 0.
"""
import re
import sys
from pathlib import Path

# Modes : imp acc imm zp zpx zpy abs abx aby ind izx izy rel
TABLE = """
adc imm69 zp65 zpx75 abs6d abx7d aby79 izx61 izy71
and imm29 zp25 zpx35 abs2d abx3d aby39 izx21 izy31
asl acc0a zp06 zpx16 abs0e abx1e
bcc rel90
bcs relb0
beq relf0
bit zp24 abs2c
bmi rel30
bne reld0
bpl rel10
brk imp00
bvc rel50
bvs rel70
clc imp18
cld impd8
cli imp58
clv impb8
cmp immc9 zpc5 zpxd5 abscd abxdd abyd9 izxc1 izyd1
cpx imme0 zpe4 absec
cpy immc0 zpc4 abscc
dec zpc6 zpxd6 absce abxde
dex impca
dey imp88
eor imm49 zp45 zpx55 abs4d abx5d aby59 izx41 izy51
inc zpe6 zpxf6 absee abxfe
inx impe8
iny impc8
jmp abs4c ind6c
jsr abs20
lda imma9 zpa5 zpxb5 absad abxbd abyb9 izxa1 izyb1
ldx imma2 zpa6 zpyb6 absae abybe
ldy imma0 zpa4 zpxb4 absac abxbc
lsr acc4a zp46 zpx56 abs4e abx5e
nop impea
ora imm09 zp05 zpx15 abs0d abx1d aby19 izx01 izy11
pha imp48
php imp08
pla imp68
plp imp28
rol acc2a zp26 zpx36 abs2e abx3e
ror acc6a zp66 zpx76 abs6e abx7e
rti imp40
rts imp60
sbc imme9 zpe5 zpxf5 absed abxfd abyf9 izxe1 izyf1
sec imp38
sed impf8
sei imp78
sta zp85 zpx95 abs8d abx9d aby99 izx81 izy91
stx zp86 zpy96 abs8e
sty zp84 zpx94 abs8c
tax impaa
tay impa8
tsx impba
txa imp8a
txs imp9a
tya imp98
"""
CODES = {l.split()[0]: {m[:-2]: int(m[-2:], 16) for m in l.split()[1:]} for l in TABLE.split("\n") if l}
JETON = re.compile(r'\s*(?:\$([0-9A-Fa-f]+)|%([01]+)|(\d+)|"(.)"|([A-Za-z_]\w*)|(<<|>>|<=|>=|!=|==|[-+*/&|^<>()=]))')
NOM = re.compile(r"[A-Za-z_]\w*")
PRIORITES = [("=", "==", "!=", "<", ">", "<=", ">="), ("|",), ("^",), ("&",), ("<<", ">>"), ("+", "-"), ("*", "/")]


class Erreur(Exception):
    pass


class Inconnu(Exception):
    """Symbole pas encore défini : normal au premier passage."""


def sans_commentaire(ligne):
    dans = False
    for i, c in enumerate(ligne):
        if c == '"':
            dans = not dans
        elif c == ";" and not dans:
            return ligne[:i].strip()
    return ligne.strip()


def separe(texte):
    """Coupe aux virgules, hors guillemets et parenthèses."""
    morceaux, debut, niveau, dans = [], 0, 0, False
    for i, c in enumerate(texte):
        if c == '"':
            dans = not dans
        elif not dans:
            niveau += (c == "(") - (c == ")")
            if c == "," and niveau == 0:
                morceaux.append(texte[debut:i].strip())
                debut = i + 1
    return morceaux + [texte[debut:].strip()]


class Expression:
    def __init__(self, texte, symboles):
        self.jetons, self.i, self.symboles, self.texte = [], 0, symboles, texte
        pos = 0
        while pos < len(texte.rstrip()):
            m = JETON.match(texte, pos)
            if not m:
                raise Erreur(f"expression incorrecte : {texte}")
            hexa, binaire, decimal, car, nom, signe = m.groups()
            if signe:
                self.jetons.append(signe)
            elif nom:
                self.jetons.append(("nom", nom))
            elif car is not None:
                self.jetons.append(("val", ord(car)))
            else:
                self.jetons.append(("val", int(hexa, 16) if hexa else int(binaire, 2) if binaire else int(decimal)))
            pos = m.end()

    def suivant(self):
        return self.jetons[self.i] if self.i < len(self.jetons) else None

    def prend(self):
        j = self.suivant()
        self.i += 1
        return j

    def valeur(self):
        # "<" et ">" en tête portent sur toute l'expression qui suit.
        v = self.binaire(0)
        if self.suivant() is not None:
            raise Erreur(f"expression incorrecte : {self.texte}")
        return v

    def binaire(self, niveau):
        if niveau == len(PRIORITES):
            return self.unaire()
        a = self.binaire(niveau + 1)
        while isinstance(self.suivant(), str) and self.suivant() in PRIORITES[niveau]:
            op, b = self.prend(), self.binaire(niveau + 1)
            if op == "/" and b == 0:
                raise Erreur("division par zéro")
            a = {"+": lambda: a + b, "-": lambda: a - b, "*": lambda: a * b, "/": lambda: a // b,
                 "&": lambda: a & b, "|": lambda: a | b, "^": lambda: a ^ b,
                 "<<": lambda: a << b, ">>": lambda: a >> b, "=": lambda: int(a == b), "==": lambda: int(a == b),
                 "!=": lambda: int(a != b), "<": lambda: int(a < b), ">": lambda: int(a > b),
                 "<=": lambda: int(a <= b), ">=": lambda: int(a >= b)}[op]()
        return a

    def unaire(self):
        j = self.prend()
        if j == "-":
            return -self.unaire()
        if j == "<":
            return self.unaire() & 255
        if j == ">":
            return self.unaire() >> 8 & 255
        if j == "(":
            v = self.binaire(0)
            if self.prend() != ")":
                raise Erreur(f"parenthèse manquante : {self.texte}")
            return v
        if isinstance(j, tuple):
            if j[0] == "val":
                return j[1]
            if j[1] in self.symboles:
                return self.symboles[j[1]]
            raise Inconnu(j[1])
        raise Erreur(f"expression incorrecte : {self.texte}")


class Assembleur:
    def __init__(self, source):
        self.source = Path(source).resolve()
        self.symboles = {}
        self.lieu = str(source)

    def assemble(self):
        """Passages successifs jusqu'à des adresses stables, puis contrôle final."""
        self.larges = set()                 # instructions gardées en adressage absolu
        avant = None
        for _ in range(10):
            self.passage(final=False)
            if self.symboles == avant:
                break
            avant = dict(self.symboles)
        else:
            raise Erreur("les adresses ne se stabilisent pas")
        self.passage(final=True)
        debut, fin = min(self.memoire), max(self.memoire) + 1
        return debut, bytes(self.memoire.get(a, 0) for a in range(debut, fin))

    def passage(self, final):
        self.final, self.pc, self.memoire, self.definis, self.numero = final, None, {}, {}, 0
        self.bloc(self.lignes(self.source), {})

    def lignes(self, chemin):
        try:
            texte = chemin.read_text(encoding="utf-8-sig")
        except OSError as e:
            raise Erreur(f"lecture impossible : {e}")
        return [(chemin, n, sans_commentaire(l)) for n, l in enumerate(texte.splitlines(), 1)]

    def calcule(self, texte, locales, obligatoire=False):
        try:
            return Expression(texte, {**self.symboles, **self.definis, **locales}).valeur()
        except Inconnu as e:
            if self.final or obligatoire:
                raise Erreur(f"symbole inconnu : {e}")
            return None

    def definit(self, nom, valeur):
        if nom in self.definis:
            raise Erreur(f"symbole défini deux fois : {nom}")
        if self.final and self.symboles.get(nom) != valeur:
            raise Erreur(f"adresse instable : {nom}")
        if valeur is not None:
            self.definis[nom] = self.symboles[nom] = valeur

    def ecrit(self, *octets):
        if self.pc is None:
            raise Erreur("adresse de départ manquante (* = ...)")
        for o in octets:
            if self.pc in self.memoire:
                raise Erreur(f"adresse ${self.pc:04X} écrite deux fois")
            if self.pc > 0xFFFF:
                raise Erreur("programme trop long")
            self.memoire[self.pc] = o & 255
            self.pc += 1

    @staticmethod
    def corps(lignes, i, ouvre, ferme):
        """Rend l'index de la ligne qui ferme le bloc ouvert en i."""
        niveau = 1
        for k in range(i + 1, len(lignes)):
            t = lignes[k][2]
            if ferme(t):
                niveau -= 1
                if niveau == 0:
                    return k
            if ouvre(t):
                niveau += 1
        raise Erreur("bloc non fermé")

    def bloc(self, lignes, locales):
        i = 0
        while i < len(lignes):
            chemin, no, t = lignes[i]
            self.lieu = f"{chemin.name}:{no}"
            if re.match(r"!(ifdef|ifndef|if)\b", t):
                i = self.condition(lignes, i, locales)
            elif m := re.fullmatch(r"!for\s+(\w+)\s*=\s*(.+?)\s+to\s+(.+)", t, re.I):
                fin = self.corps(lignes, i, lambda x: x.startswith("!for"), lambda x: x == "!end")
                de, a = (self.calcule(x, locales, True) for x in (m[2], m[3]))
                for v in range(de, a + 1):
                    self.bloc(lignes[i + 1:fin], {**locales, m[1]: v})
                i = fin
            elif t:
                self.instruction(chemin, t, locales)
            i += 1

    def condition(self, lignes, i, locales):
        genre, reste = re.fullmatch(r"!(ifdef|ifndef|if)\s+(.+?)\s*\{", lignes[i][2]).groups()
        fin = self.corps(lignes, i, lambda x: x.endswith("{"), lambda x: x.startswith("}"))
        if genre == "if":
            v = self.calcule(reste, locales)
            vrai = bool(v)
        else:
            vrai = (reste in self.definis) == (genre == "ifdef")
        if vrai:
            self.bloc(lignes[i + 1:fin], locales)
        if re.fullmatch(r"\}\s*else\s*\{", lignes[fin][2]):
            sinon = self.corps(lignes, fin, lambda x: x.endswith("{"), lambda x: x.startswith("}"))
            if not vrai:
                self.bloc(lignes[fin + 1:sinon], locales)
            fin = sinon
        if lignes[fin][2] != "}":
            raise Erreur("fin de bloc incorrecte")
        return fin

    def instruction(self, chemin, t, locales):
        if m := re.fullmatch(r"\*\s*=\s*(.+)", t):
            self.pc = self.calcule(m[1], locales, True)
        elif t.startswith("!"):
            self.directive(chemin, t, locales)
        elif m := re.fullmatch(r"([A-Za-z_]\w*)\s*=\s*(.+)", t):
            self.definit(m[1], self.calcule(m[2], locales))
        elif m := re.match(r"([A-Za-z_]\w*):\s*", t):
            if self.pc is None:
                raise Erreur("adresse de départ manquante (* = ...)")
            self.definit(m[1], self.pc)
            if t[m.end():]:
                self.instruction(chemin, t[m.end():], locales)
        else:
            nom, _, operande = t.partition(" ")
            if nom.lower() not in CODES:
                raise Erreur(f"instruction inconnue : {t}")
            self.code(nom.lower(), operande.strip(), locales)

    def directive(self, chemin, t, locales):
        nom, _, reste = t.partition(" ")
        if nom == "!source":
            cible = Path(reste.strip().strip('"'))
            lieu = self.lieu
            self.bloc(self.lignes(cible if cible.is_absolute() else chemin.parent / cible), locales)
            self.lieu = lieu
        elif nom in ("!byte", "!text"):
            for x in separe(reste):
                if m := re.fullmatch(r'"([^"]*)"', x):
                    self.ecrit(*m[1].encode("ascii"))
                else:
                    v = self.calcule(x, locales) or 0
                    if self.final and not -128 <= v <= 255:
                        raise Erreur(f"valeur trop grande pour un octet : {x}")
                    self.ecrit(v)
        elif nom == "!word":
            for x in separe(reste):
                v = self.calcule(x, locales) or 0
                self.ecrit(v, v >> 8)
        elif nom == "!error":
            if self.final:
                raise Erreur(reste.strip().strip('"'))
        else:
            raise Erreur(f"directive inconnue : {nom}")

    def code(self, nom, op, locales):
        modes = CODES[nom]
        self.numero += 1
        if not op or op.lower() == "a":
            self.ecrit(modes["acc" if "acc" in modes else self.exige(modes, "imp", nom)])
            return
        if op.startswith("#"):
            v = self.calcule(op[1:], locales) or 0
            if self.final and not -128 <= v <= 255:
                raise Erreur(f"valeur trop grande : {op}")
            self.ecrit(modes[self.exige(modes, "imm", nom)], v)
            return
        if "rel" in modes:
            v = self.calcule(op, locales)
            ecart = 0 if v is None else v - self.pc - 2
            if self.final and not -128 <= ecart <= 127:
                raise Erreur(f"branchement trop loin : {op}")
            self.ecrit(modes["rel"], ecart)
            return
        for motif, mode in ((r"\((.+),\s*x\)", "izx"), (r"\((.+)\),\s*y", "izy")):
            if m := re.fullmatch(motif, op, re.I):
                v = self.calcule(m[1], locales) or 0
                if self.final and not 0 <= v <= 255:
                    raise Erreur(f"adresse hors de la page zéro : {op}")
                self.ecrit(modes[self.exige(modes, mode, nom)], v)
                return
        if nom == "jmp" and (m := re.fullmatch(r"\((.+)\)", op)):
            v = self.calcule(m[1], locales) or 0
            self.ecrit(modes["ind"], v, v >> 8)
            return
        m = re.fullmatch(r"(.+),\s*([xy])", op, re.I)
        index = m[2].lower() if m else ""
        v = self.calcule(m[1] if m else op, locales)
        if self.final and not 0 <= v <= 0xFFFF:
            raise Erreur(f"adresse incorrecte : {op}")
        court, long_ = "zp" + index, "ab" + (index or "s")
        # Une référence en avant garde deux octets d'adresse à tous les passages.
        if v is None:
            self.larges.add(self.numero)
        if court in modes and long_ not in modes:
            self.ecrit(modes[court], v or 0)
        elif court in modes and v is not None and 0 <= v < 256 and self.numero not in self.larges:
            self.ecrit(modes[court], v)
        else:
            v = v or 0
            self.ecrit(modes[self.exige(modes, long_, nom)], v, v >> 8)

    @staticmethod
    def exige(modes, mode, nom):
        if mode not in modes:
            raise Erreur(f"adressage impossible pour {nom}")
        return mode


def main():
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__)
    a = Assembleur(sys.argv[1])
    try:
        debut, code = a.assemble()
    except Erreur as e:
        print(f"ERREUR {a.lieu}: {e}\nFAILED")
        return 1
    Path(sys.argv[2]).write_bytes(bytes((debut & 255, debut >> 8)) + code)
    print(f"OK {len(code) + 2} octets, ${debut:04X}-${debut + len(code) - 1:04X}")
    if len(sys.argv) == 4:
        for nom, v in a.definis.items():
            if sys.argv[3] in ("all", nom):
                print(f"{nom} = ${v:04X}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
