"""Assembleur Z80 pour la version Amstrad. Demande seulement Python 3.9.

Usage : assemble.py SOURCE.asm SORTIE.bin [-dNOM ...] [-iDOSSIER ...] [-l]
Écrit le code depuis la première adresse org. -d définit un symbole pour ifdef et ifndef,
-i ajoute un dossier pour include et incbin, -l affiche l'adresse des labels.

Un label commence la ligne. Un label qui commence par un point est local au dernier label normal.
Nombres : 12, &1F, %101, 'A'. $ est l'adresse de l'instruction.
Directives : org equ db dw ds align include incbin ifdef ifndef if else endif assert.
Toute autre instruction est refusée, comme un jr ou un djnz trop long.
"""
import re
import sys
from pathlib import Path

R8 = {"b": 0, "c": 1, "d": 2, "e": 3, "h": 4, "l": 5, "(hl)": 6, "a": 7}
R16 = {"bc": 0, "de": 1, "hl": 2, "sp": 3}
PILE = {"bc": 0, "de": 1, "hl": 2, "af": 3}
COND = {"nz": 0, "z": 1, "nc": 2, "c": 3, "po": 4, "pe": 5, "p": 6, "m": 7}
CALCULS = {"add": 0, "adc": 1, "sub": 2, "sbc": 3, "and": 4, "xor": 5, "or": 6, "cp": 7}
ROTATIONS = {"rlc": 0, "rrc": 1, "rl": 2, "rr": 3, "sla": 4, "sra": 5, "srl": 7}
BITS = {"bit": 1, "res": 2, "set": 3}
SIMPLES = {"nop": "00", "rlca": "07", "rrca": "0f", "rla": "17", "rra": "1f", "daa": "27", "cpl": "2f", "scf": "37", "ccf": "3f",
           "halt": "76", "exx": "d9", "di": "f3", "ei": "fb", "neg": "ed44", "reti": "ed4d", "retn": "ed45", "rrd": "ed67",
           "rld": "ed6f", "ldi": "eda0", "ldd": "eda8", "ldir": "edb0", "lddr": "edb8", "cpi": "eda1", "cpir": "edb1",
           "cpd": "eda9", "cpdr": "edb9", "ini": "eda2", "inir": "edb2", "outi": "eda3", "otir": "edb3", "outd": "edab", "ret": "c9"}
FIXES = {"ex de,hl": "eb", "ex af,af'": "08", "ex (sp),hl": "e3", "ex (sp),ix": "dde3", "ex (sp),iy": "fde3", "ld sp,hl": "f9",
         "ld sp,ix": "ddf9", "ld sp,iy": "fdf9", "jp (hl)": "e9", "jp (ix)": "dde9", "jp (iy)": "fde9", "ld a,(bc)": "0a",
         "ld a,(de)": "1a", "ld (bc),a": "02", "ld (de),a": "12", "ld a,i": "ed57", "ld a,r": "ed5f", "ld i,a": "ed47",
         "ld r,a": "ed4f", "im 0": "ed46", "im 1": "ed56", "im 2": "ed5e"}
JETON = re.compile(r"'(.)'|&([0-9A-Fa-f]+)|%([01]+)|(\$)|(\.?[A-Za-z_][\w.]*)|(\d+)|(<<|>>|<=|>=|==|!=|[-+*/()|^~<>&%])|(\s+)")
LIGNE = re.compile(r"^(\.?[A-Za-z_][\w.]*)?:?(?:\s+(\S+)(?:\s+(.*))?)?$")


class Erreur(Exception):
    pass


def coupe(texte):
    """Coupe aux virgules, hors parenthèses et guillemets."""
    sorties, niveau, guillemet, debut, n = [], 0, False, 0, 0
    while n < len(texte):
        c = texte[n]
        if guillemet:
            guillemet = c != '"'
        elif c == '"':
            guillemet = True
        elif c == "'" and texte[n + 2:n + 3] == "'":
            n += 2
        elif c in "()":
            niveau += 1 if c == "(" else -1
        elif c == "," and not niveau:
            sorties.append(texte[debut:n].strip())
            debut = n + 1
        n += 1
    fin = texte[debut:].strip()
    return sorties + [fin] if fin or sorties else []


def sans_commentaire(ligne):
    guillemet, n = False, 0
    while n < len(ligne):
        c = ligne[n]
        if c == '"':
            guillemet = not guillemet
        elif c == "'" and not guillemet and ligne[n + 2:n + 3] == "'":
            n += 2
        elif c == ";" and not guillemet:
            return ligne[:n].rstrip()
        n += 1
    return ligne.rstrip()


class Assembleur:
    def __init__(self, definis=(), dossiers=()):
        self.definis, self.dossiers = {d: 1 for d in definis}, [Path(d) for d in dossiers]
        self.lignes, self.symboles, self.formules = [], {}, {}

    def cherche(self, nom, depuis):
        for d in (depuis, *self.dossiers):
            if (d / nom).is_file():
                return d / nom
        raise Erreur(f"fichier introuvable : {nom}")

    def lit(self, chemin):
        chemin = Path(chemin)
        for n, brut in enumerate(chemin.read_text(encoding="utf-8").splitlines(), 1):
            ligne = sans_commentaire(brut)
            if not ligne.strip():
                continue
            ou = f"{chemin.name}:{n}"
            m = LIGNE.match(ligne)
            if not m:
                raise SystemExit(f"ERREUR {ou} : ligne incorrecte : {ligne}")
            label, op, args = m[1], (m[2] or "").lower(), coupe(m[3] or "")
            if op == "include":
                self.lit(self.cherche(args[0].strip('"'), chemin.parent))
            elif op == "incbin":
                self.lignes.append((ou, label, op, [self.cherche(args[0].strip('"'), chemin.parent).read_bytes()]))
            else:
                self.lignes.append((ou, label, op, args))

    def valeur(self, texte):
        """Calcule une expression. Un label encore inconnu vaut 0 aux premiers passages."""
        if texte in self.formules:
            f = self.formules[texte]
        else:
            morceaux, n = [], 0
            while n < len(texte):
                m = JETON.match(texte, n)
                if not m:
                    raise Erreur(f"expression incorrecte : {texte}")
                n = m.end()
                if m[1]:
                    morceaux.append(str(ord(m[1])))
                elif m[2]:
                    morceaux.append(str(int(m[2], 16)))
                elif m[3]:
                    morceaux.append(str(int(m[3], 2)))
                elif m[4]:
                    morceaux.append("s('$')")
                elif m[5]:
                    morceaux.append(f"s({m[5]!r})")
                elif m[6]:
                    morceaux.append(str(int(m[6])))
                elif m[7]:
                    morceaux.append("//" if m[7] == "/" else m[7])
            try:
                f = self.formules[texte] = compile("".join(morceaux), texte, "eval")
            except SyntaxError:
                raise Erreur(f"expression incorrecte : {texte}") from None
        return int(eval(f, {"s": self.symbole}))

    def symbole(self, nom):
        if nom == "$":
            return self.pc
        if nom.startswith("."):
            nom = self.parent + nom
        if nom in self.symboles:
            return self.symboles[nom]
        self.inconnus.add(nom)
        return 0

    def octet(self, texte, signe=False):
        v = self.valeur(texte)
        if self.strict and not -128 <= v <= (127 if signe else 255):
            raise Erreur(f"valeur hors d'un octet : {texte} = {v}")
        return v & 255

    def mot(self, texte):
        v = self.valeur(texte)
        if self.strict and not -32768 <= v <= 65535:
            raise Erreur(f"valeur hors d'un mot : {texte} = {v}")
        return [v & 255, v >> 8 & 255]

    def index(self, a):
        """(préfixe, code, suite) d'un opérande de 8 bits, ou None."""
        b = a.lower().replace(" ", "")
        if b in R8:
            return [], R8[b], []
        for nom, p in (("ix", 0xDD), ("iy", 0xFD)):
            if b in (nom + "h", nom + "l"):
                return [p], 4 if b[-1] == "h" else 5, []
            if b.startswith(f"({nom}") and b.endswith(")"):
                d = a.strip()[1:-1].strip()[2:]
                return [p], 6, [self.octet(d, True) if d else 0]
        return None

    def code(self, op, args):
        bas = [a.lower().replace(" ", "") for a in args]
        entier = (op + " " + ",".join(bas)).strip()
        if entier in FIXES:
            return bytes.fromhex(FIXES[entier])
        if not args and op in SIMPLES:
            return bytes.fromhex(SIMPLES[op])
        n = len(args)

        def adresse(k):
            return bas[k].startswith("(") and bas[k].endswith(")")

        def paire(k):
            """(préfixe, code) d'un registre de 16 bits."""
            return ([], R16[bas[k]]) if bas[k] in R16 else ([0xDD], 2) if bas[k] == "ix" else ([0xFD], 2) if bas[k] == "iy" else None
        if op == "ld" and n == 2:
            p, q = paire(0), paire(1)
            if p and adresse(1):
                if bas[0] in ("bc", "de", "sp"):
                    return bytes([0xED, 0x4B | p[1] << 4, *self.mot(args[1])])
                return bytes([*p[0], 0x2A, *self.mot(args[1])])
            if q and adresse(0):
                if bas[1] in ("bc", "de", "sp"):
                    return bytes([0xED, 0x43 | q[1] << 4, *self.mot(args[0])])
                return bytes([*q[0], 0x22, *self.mot(args[0])])
            if p and not q:
                return bytes([*p[0], 1 | p[1] << 4, *self.mot(args[1])])
            d, s = self.index(args[0]), self.index(args[1])
            if d and s:
                if d[1] == s[1] == 6 or d[0] and s[0] and d[0] != s[0]:
                    raise Erreur("ld impossible")
                return bytes([*(d[0] or s[0]), 0x40 | d[1] << 3 | s[1], *d[2], *s[2]])
            if bas[0] == "a" and adresse(1):
                return bytes([0x3A, *self.mot(args[1])])
            if bas[1] == "a" and adresse(0):
                return bytes([0x32, *self.mot(args[0])])
            if d and not adresse(1):
                return bytes([*d[0], 6 | d[1] << 3, *d[2], self.octet(args[1])])
        elif op in CALCULS and n:
            if n == 2 and bas[0] in ("hl", "ix", "iy"):
                q, p = paire(1), paire(0)
                if q and (not q[0] or q[0] == p[0]):
                    if op == "add":
                        return bytes([*p[0], 9 | q[1] << 4])
                    if bas[0] == "hl" and op in ("adc", "sbc"):
                        return bytes([0xED, (0x4A if op == "adc" else 0x42) | q[1] << 4])
            elif n == 1 or bas[0] == "a":
                s = self.index(args[-1])
                if s:
                    return bytes([*s[0], 0x80 | CALCULS[op] << 3 | s[1], *s[2]])
                if not adresse(-1):
                    return bytes([0xC6 | CALCULS[op] << 3, self.octet(args[-1])])
        elif op in ("inc", "dec") and n == 1:
            p = paire(0)
            if p:
                return bytes([*p[0], (3 if op == "inc" else 11) | p[1] << 4])
            s = self.index(args[0])
            if s:
                return bytes([*s[0], (4 if op == "inc" else 5) | s[1] << 3, *s[2]])
        elif op in ("push", "pop") and n == 1:
            base = 0xC5 if op == "push" else 0xC1
            if bas[0] in PILE:
                return bytes([base | PILE[bas[0]] << 4])
            if bas[0] in ("ix", "iy"):
                return bytes([0xDD if bas[0] == "ix" else 0xFD, base | 0x20])
        elif op in ("jp", "call") and n:
            if n == 1:
                return bytes([0xC3 if op == "jp" else 0xCD, *self.mot(args[0])])
            if bas[0] in COND:
                return bytes([(0xC2 if op == "jp" else 0xC4) | COND[bas[0]] << 3, *self.mot(args[1])])
        elif op in ("jr", "djnz") and n:
            e = self.valeur(args[-1]) - self.pc - 2
            if self.strict and not -128 <= e <= 127:
                raise Erreur(f"{op} trop long : {e}")
            if n == 1:
                return bytes([0x18 if op == "jr" else 0x10, e & 255])
            if op == "jr" and COND.get(bas[0], 9) < 4:
                return bytes([0x20 | COND[bas[0]] << 3, e & 255])
        elif op == "ret" and n == 1 and bas[0] in COND:
            return bytes([0xC0 | COND[bas[0]] << 3])
        elif op == "rst" and n == 1:
            return bytes([0xC7 | self.octet(args[0]) & 0x38])
        elif op in ROTATIONS and n == 1:
            s = self.index(args[0])
            if s:
                return bytes([*s[0], 0xCB, *s[2], ROTATIONS[op] << 3 | s[1]])
        elif op in BITS and n == 2:
            s, b = self.index(args[1]), self.valeur(args[0])
            if s and 0 <= b < 8:
                return bytes([*s[0], 0xCB, *s[2], BITS[op] << 6 | b << 3 | s[1]])
        elif op in ("in", "out") and n == 2:
            r, port = (bas[0], 1) if op == "in" else (bas[1], 0)
            if bas[port] == "(c)" and r in R8 and r != "(hl)":
                return bytes([0xED, (0x40 if op == "in" else 0x41) | R8[r] << 3])
            if r == "a" and adresse(port):
                return bytes([0xDB if op == "in" else 0xD3, self.octet(args[port])])
        raise Erreur(f"instruction inconnue : {op} {','.join(args)}")

    def donnees(self, op, args):
        if op == "db":
            s = bytearray()
            for a in args:
                s += a[1:-1].encode("latin-1") if a[0] == '"' else bytes([self.octet(a)])
            return bytes(s)
        if op == "dw":
            return bytes(o for a in args for o in self.mot(a))
        if op == "ds":
            return bytes([self.octet(args[1]) if len(args) > 1 else 0]) * self.valeur(args[0])
        if op == "align":
            return bytes(-self.pc % self.valeur(args[0]))
        return args[0]                                      # incbin

    def passage(self):
        self.pc, self.parent, self.debut, self.inconnus = 0, "", None, set()
        sortie, pile = bytearray(), []
        for ou, label, op, args in self.lignes:
            try:
                if op in ("ifdef", "ifndef", "if"):
                    actif = all(pile)
                    pile.append(actif and bool(self.valeur(args[0]) if op == "if" else (args[0] in self.definis) == (op == "ifdef")))
                    continue
                if op == "else":
                    pile[-1] = not pile[-1] and all(pile[:-1])
                    continue
                if op == "endif":
                    pile.pop()
                    continue
                if not all(pile):
                    continue
                if label:
                    nom = self.parent + label if label.startswith(".") else label
                    if op != "equ" and not label.startswith("."):
                        self.parent = label
                    if nom in self.vus:
                        raise Erreur(f"label déjà défini : {nom}")
                    self.vus.add(nom)
                    v = self.valeur(args[0]) if op == "equ" else self.pc
                    if self.symboles.get(nom) != v:
                        self.symboles[nom], self.change = v, True
                if op in ("", "equ"):
                    continue
                if op == "assert":
                    if self.strict and not self.valeur(args[0]):
                        raise Erreur(f"condition fausse : {args[0]}")
                    continue
                if op == "org":
                    v = self.valeur(args[0])
                    if self.debut is None:
                        self.debut = v
                    elif v < self.pc:
                        raise Erreur("org revient en arrière")
                    else:
                        sortie += bytes(v - self.pc)
                    self.pc = v
                    continue
                octets = self.donnees(op, args) if op in ("db", "dw", "ds", "align", "incbin") else self.code(op, args)
                sortie += octets
                self.pc += len(octets)
            except Erreur as e:
                raise SystemExit(f"ERREUR {ou} : {e}")
        if pile:
            raise SystemExit("ERREUR : il manque un endif")
        return bytes(sortie)

    def assemble(self):
        """Rend (adresse de départ, octets)."""
        self.strict = False
        for _ in range(12):
            self.change, self.vus = False, set()
            self.passage()
            if not self.change:
                break
        if self.inconnus:
            raise SystemExit("ERREUR : labels inconnus : " + ", ".join(sorted(self.inconnus)))
        self.strict, self.vus = True, set()
        octets = self.passage()
        return self.debut or 0, octets


def main():
    noms = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(noms) != 2:
        raise SystemExit(__doc__)
    a = Assembleur([o[2:] for o in sys.argv if o.startswith("-d")], [o[2:] for o in sys.argv if o.startswith("-i")])
    a.lit(noms[0])
    debut, octets = a.assemble()
    Path(noms[1]).write_bytes(octets)
    if "-l" in sys.argv:
        for nom, v in sorted(a.symboles.items(), key=lambda s: s[1]):
            print(f"{v & 0xFFFF:04X} {nom}")
    print(f"{noms[1]} : {len(octets)} octets, de &{debut:04X} à &{debut + len(octets) - 1:04X}")


if __name__ == "__main__":
    main()
