"""Assembleur 68000 pour la syntaxe Devpac / vasm utilisée par ce projet. Demande seulement Python 3.9.

Usage : assemble.py SOURCE.asm SORTIE [-dNOM ...] [-iDOSSIER ...] [-l]
Écrit un exécutable Amiga (format hunk). -d définit un symbole pour ifd / ifnd,
-i ajoute un dossier pour include et incbin, -l affiche l'adresse des labels.

Directives : section include incbin dc ds dcb even equ = rsreset rs ifd ifnd ifgt else endc fail.
Rien n'est optimisé : un branchement sans taille fait 16 bits, une adresse absolue 32 bits.
Toute autre directive est refusée.
"""
import re
import struct
import sys
from pathlib import Path

JETON = re.compile(r"\s*(?:\$([0-9A-Fa-f]+)|%([01]+)|(\d+)|'(.)'|([A-Za-z_.][\w.]*)|(<<|>>|[-+*/&|^()~]))")
LIGNE = re.compile(r"^(?:([A-Za-z_.]\w*):?)?(?:\s+(\S+)(?:\s+(.*))?)?$")
PRIORITES = [("|",), ("^",), ("&",), ("<<", ">>"), ("+", "-"), ("*", "/")]
TAILLES = {"b": 1, "w": 2, "l": 4}
CONDITIONS = {"t": 0, "f": 1, "hi": 2, "ls": 3, "cc": 4, "hs": 4, "cs": 5, "lo": 5, "ne": 6, "eq": 7, "vc": 8,
              "vs": 9, "pl": 10, "mi": 11, "ge": 12, "lt": 13, "gt": 14, "le": 15}
SIMPLES = {"rts": 0x4E75, "rte": 0x4E73, "rtr": 0x4E77, "nop": 0x4E71, "reset": 0x4E70, "illegal": 0x4AFC}
UNAIRES = {"negx": 0x4000, "clr": 0x4200, "neg": 0x4400, "not": 0x4600, "tst": 0x4A00}
IMMEDIATS = {"ori": 0x0000, "andi": 0x0200, "subi": 0x0400, "addi": 0x0600, "eori": 0x0A00, "cmpi": 0x0C00}
BINAIRES = {"or": 0x8000, "sub": 0x9000, "cmp": 0xB000, "and": 0xC000, "add": 0xD000}
ADRESSES = {"adda": 0xD000, "suba": 0x9000, "cmpa": 0xB000}
MULTIPLIE = {"divu": 0x80C0, "divs": 0x81C0, "mulu": 0xC0C0, "muls": 0xC1C0}
BITS = {"btst": 0, "bchg": 1, "bclr": 2, "bset": 3}
DECALES = {"as": 0, "ls": 1, "rox": 2, "ro": 3}
# Modes d'adressage : numéro du champ mode, ou 7 et numéro de registre.
MODIFIABLES = {"d", "a", "ind", "post", "pre", "dep", "idx", "abw", "abl"}
MEMOIRE = MODIFIABLES - {"d", "a"}
CONTROLE = {"ind", "dep", "idx", "abw", "abl", "pcd", "pcx"}


class Erreur(Exception):
    pass


class Valeur:
    """Nombre, avec la section de l'adresse, ou None pour une constante."""

    def __init__(self, n, sec=None, connu=True):
        self.n, self.sec, self.connu = n, sec, connu


class Section:
    def __init__(self, nom, genre, chip):
        self.nom, self.genre, self.chip = nom, genre, chip
        self.octets, self.taille, self.reloc = bytearray(), 0, {}


def coupe(texte, sep=","):
    """Coupe aux virgules, hors parenthèses et guillemets."""
    sorties, niveau, guillemet, debut = [], 0, "", 0
    for n, c in enumerate(texte):
        if guillemet:
            guillemet = "" if c == guillemet else guillemet
        elif c in "\"'":
            guillemet = c
        elif c == "(":
            niveau += 1
        elif c == ")":
            niveau -= 1
        elif c == sep and not niveau:
            sorties.append(texte[debut:n].strip())
            debut = n + 1
    return sorties + [texte[debut:].strip()]


def sans_commentaire(ligne):
    if ligne.startswith("*"):
        return ""
    guillemet = ""
    for n, c in enumerate(ligne):
        if guillemet:
            guillemet = "" if c == guillemet else guillemet
        elif c in "\"'":
            guillemet = c
        elif c == ";":
            return ligne[:n].rstrip()
    return ligne.rstrip()


def registre(t):
    t = t.lower()
    if t == "sp":
        return 15
    return "da".index(t[0]) * 8 + int(t[1]) if re.fullmatch(r"[da][0-7]", t) else None


def signe(n, bits, quoi="valeur"):
    if not -(1 << (bits - 1)) <= n < 1 << (bits - 1):
        raise Erreur(f"{quoi} hors limites : {n}")
    return n & ((1 << bits) - 1)


def mixte(n, bits):
    if not -(1 << (bits - 1)) <= n < 1 << bits:
        raise Erreur(f"valeur hors limites : {n}")
    return n & ((1 << bits) - 1)


class Assembleur:
    def __init__(self, definis, dossiers):
        self.definis, self.dossiers = definis, dossiers
        self.symboles = {n: Valeur(1) for n in definis}
        self.lignes, self.sections = [], {}

    # --- Lecture des fichiers ---
    def trouve(self, nom, depuis):
        for d in [depuis] + self.dossiers:
            if (d / nom).is_file():
                return d / nom
        raise Erreur(f"fichier introuvable : {nom}")

    def lit(self, chemin):
        for n, brut in enumerate(chemin.read_text(encoding="utf-8").splitlines(), 1):
            ligne = sans_commentaire(brut)
            m = re.match(r'\s+include\s+"?([^"]+)"?$', ligne, re.I)
            if m:
                self.lit(self.trouve(m[1], chemin.parent))
            elif ligne.strip():
                m = LIGNE.match(re.sub(r"^([A-Za-z_.]\w*)\s*=\s*", r"\1 equ ", ligne))
                if not m:
                    raise SystemExit(f"{chemin.name}:{n}: ligne incomprise : {brut}")
                self.lignes.append((chemin, n, m[1], (m[2] or "").lower(), m[3] or ""))

    # --- Expressions ---
    def nom(self, n):
        return self.global_ + n if n.startswith(".") else n

    def evalue(self, texte):
        jetons, pos = [], 0
        texte = texte.strip()
        while pos < len(texte):
            m = JETON.match(texte, pos)
            if not m:
                raise Erreur(f"expression incomprise : {texte}")
            jetons.append(m)
            pos = m.end()
        self.j, self.k, self.texte = jetons, 0, texte
        v = self.niveau(0)
        if self.k != len(jetons):
            raise Erreur(f"expression incomprise : {texte}")
        return v

    def niveau(self, p):
        if p == len(PRIORITES):
            return self.atome()
        a = self.niveau(p + 1)
        while self.k < len(self.j) and self.j[self.k][6] in PRIORITES[p]:
            op = self.j[self.k][6]
            self.k += 1
            b = self.niveau(p + 1)
            sec = a.sec
            if op == "-" and b.sec is not None:
                if a.sec is not b.sec and a.connu and b.connu:
                    raise Erreur("différence entre deux sections")
                sec = None
            elif op == "+" and a.sec is None:
                sec = b.sec
            elif b.sec is not None or a.sec is not None and op not in "+-":
                raise Erreur(f"calcul impossible sur une adresse : {self.texte}")
            if op == "/" and not b.n:
                if b.connu:
                    raise Erreur("division par zéro")
                b.n = 1
            n = {"+": lambda: a.n + b.n, "-": lambda: a.n - b.n, "*": lambda: a.n * b.n, "/": lambda: int(a.n / b.n),
                 "&": lambda: a.n & b.n, "|": lambda: a.n | b.n, "^": lambda: a.n ^ b.n, "<<": lambda: a.n << b.n,
                 ">>": lambda: a.n >> b.n}[op]()
            a = Valeur(n, sec, a.connu and b.connu)
        return a

    def atome(self):
        if self.k >= len(self.j):
            raise Erreur(f"expression incomplète : {self.texte}")
        m = self.j[self.k]
        self.k += 1
        if m[1]:
            return Valeur(int(m[1], 16))
        if m[2]:
            return Valeur(int(m[2], 2))
        if m[3]:
            return Valeur(int(m[3]))
        if m[4]:
            return Valeur(ord(m[4]))
        if m[5]:
            v = self.symboles.get(self.nom(m[5]))
            if v:
                return Valeur(v.n, v.sec, v.connu)
            if self.passe == 2:
                raise Erreur(f"symbole inconnu : {m[5]}")
            return Valeur(0, None, False)
        if m[6] == "(":
            v = self.niveau(0)
            if self.k >= len(self.j) or self.j[self.k][6] != ")":
                raise Erreur("parenthèse non fermée")
            self.k += 1
            return v
        if m[6] in "-~":
            v = self.atome()
            if v.sec is not None:
                raise Erreur("calcul impossible sur une adresse")
            return Valeur(-v.n if m[6] == "-" else ~v.n, None, v.connu)
        raise Erreur(f"expression incomprise : {self.texte}")

    def constante(self, texte, connue=False):
        v = self.evalue(texte)
        if v.sec is not None:
            raise Erreur(f"constante attendue : {texte}")
        if connue and not v.connu:
            raise Erreur(f"valeur à définir avant : {texte}")
        return v.n

    # --- Écriture ---
    def ecrit(self, octets):
        self.sec.taille += len(octets)
        if self.sec.genre == "bss":
            if any(octets):
                raise Erreur("données dans une section bss")
        elif self.passe == 2:
            self.sec.octets += octets

    def mot(self, n):
        self.ecrit(struct.pack(">H", n & 0xFFFF))

    def long(self, v):
        if v.sec is not None and self.passe == 2:
            self.sec.reloc.setdefault(v.sec, []).append(self.sec.taille)
        self.ecrit(struct.pack(">I", v.n & 0xFFFFFFFF))

    def relatif(self, v, base):
        if v.connu and v.sec is not self.sec:
            raise Erreur("adresse relative vers une autre section")
        return v.n - base if v.connu else 0

    # --- Opérandes ---
    def operande(self, t):
        """Rend (mode, champ sur 6 bits, données)."""
        r = registre(t)
        if r is not None:
            return ("a" if r > 7 else "d", r, None)
        if t.startswith("#"):
            return ("imm", 0x3C, t[1:])
        bas = t.lower().replace(" ", "")
        m = re.fullmatch(r"(-?)\((a[0-7]|sp)\)(\+?)", bas)
        if m and not (m[1] and m[3]):
            mode, n = ("pre", 4) if m[1] else ("post", 3) if m[3] else ("ind", 2)
            return (mode, n << 3 | registre(m[2]) & 7, None)
        m = re.fullmatch(r"(.*)\((a[0-7]|sp|pc)(?:,([da][0-7]|sp)(?:\.([wl]))?)?\)", t.strip(), re.I)
        if m and m[1].strip():
            base = m[2].lower()
            index = None
            if m[3]:
                index = registre(m[3]) << 12 | (0x800 if (m[4] or "w").lower() == "l" else 0)
            if base == "pc":
                return ("pcx" if m[3] else "pcd", 0x3B if m[3] else 0x3A, (m[1], index))
            return ("idx" if m[3] else "dep", (6 if m[3] else 5) << 3 | registre(base) & 7, (m[1], index))
        m = re.fullmatch(r"(.*)\.([wl])", t, re.I)
        if m and m[2].lower() == "w":
            return ("abw", 0x38, m[1])
        return ("abl", 0x39, m[1] if m else t)

    def suite(self, op, taille):
        """Écrit les mots d'extension d'un opérande."""
        mode, _, d = op
        if mode == "imm":
            v = self.evalue(d)
            if taille == 4:
                self.long(v)
            elif v.sec is not None:
                raise Erreur("adresse immédiate sur moins de 32 bits")
            else:
                self.mot(mixte(v.n, 8 * taille))
        elif mode in ("dep", "idx"):
            n = self.constante(d[0])
            self.mot(signe(n, 16, "déplacement") if mode == "dep" else d[1] | signe(n, 8, "déplacement"))
        elif mode in ("pcd", "pcx"):
            n = self.relatif(self.evalue(d[0]), self.sec.taille)
            self.mot(signe(n, 16, "distance") if mode == "pcd" else d[1] | signe(n, 8, "distance"))
        elif mode == "abw":
            self.mot(signe(self.constante(d), 16, "adresse courte"))
        elif mode == "abl":
            self.long(self.evalue(d))

    def exige(self, op, permis):
        if op[0] not in permis:
            raise Erreur("mode d'adressage interdit")
        return op

    def liste(self, t):
        masque = 0
        for bout in t.lower().split("/"):
            a, _, b = bout.partition("-")
            a, b = registre(a), registre(b or a)
            if a is None or b is None or b < a:
                raise Erreur(f"liste de registres incorrecte : {t}")
            for r in range(a, b + 1):
                masque |= 1 << r
        return masque

    # --- Instructions ---
    def instruction(self, nom, reste):
        nom, _, t = nom.partition(".")
        ops = coupe(reste) if reste else []
        if self.sec.taille & 1:
            raise Erreur("instruction à une adresse impaire")
        if nom in SIMPLES:
            return self.mot(SIMPLES[nom])
        if nom in ("bra", "bsr") or nom[0] == "b" and nom[1:] in CONDITIONS and nom[1:] not in "tf":
            code = 0x6000 | {"bra": 0, "bsr": 1}.get(nom, CONDITIONS.get(nom[1:], 0)) << 8
            v = self.evalue(ops[0])
            n = self.relatif(v, self.sec.taille + 2)
            if t in ("s", "b"):
                if v.connu and self.passe == 2 and n in (0, -1):
                    raise Erreur("branchement court impossible")
                return self.mot(code | signe(n, 8, "distance") if self.passe == 2 else code)
            self.mot(code)
            return self.mot(signe(n, 16, "distance"))
        if nom[:2] == "db" and (nom[2:] in CONDITIONS or nom == "dbra"):
            r = registre(ops[0])
            n = self.relatif(self.evalue(ops[1]), self.sec.taille + 2)
            self.mot(0x50C8 | CONDITIONS.get(nom[2:], 1) << 8 | r)
            return self.mot(signe(n, 16, "distance"))
        if nom[0] == "s" and nom[1:] in CONDITIONS:
            op = self.exige(self.operande(ops[0]), MODIFIABLES - {"a"})
            self.mot(0x50C0 | CONDITIONS[nom[1:]] << 8 | op[1])
            return self.suite(op, 1)
        if nom == "trap":
            return self.mot(0x4E40 | self.constante(ops[0][1:]) & 15)
        if nom in ("jmp", "jsr", "lea", "pea"):
            op = self.exige(self.operande(ops[0]), CONTROLE)
            code = {"jmp": 0x4EC0, "jsr": 0x4E80, "pea": 0x4840, "lea": 0x41C0}[nom]
            if nom == "lea":
                r = registre(ops[1])
                if r is None or r < 8:
                    raise Erreur("lea demande un registre d'adresse")
                code |= (r & 7) << 9
            self.mot(code | op[1])
            return self.suite(op, 4)
        if nom == "moveq":
            self.mot(0x7000 | registre(ops[1]) << 9 | signe(self.constante(ops[0][1:]), 8))
            return None
        if nom == "swap":
            return self.mot(0x4840 | registre(ops[0]))
        if nom == "ext":
            return self.mot((0x48C0 if t == "l" else 0x4880) | registre(ops[0]))
        if nom == "exg":
            a, b = registre(ops[0]), registre(ops[1])
            if (a > 7) != (b > 7):
                a, b = min(a, b), max(a, b)
                return self.mot(0xC188 | a << 9 | b & 7)
            return self.mot((0xC148 if a > 7 else 0xC140) | (a & 7) << 9 | b & 7)
        if nom == "tas":
            op = self.exige(self.operande(ops[0]), MODIFIABLES - {"a"})
            self.mot(0x4AC0 | op[1])
            return self.suite(op, 1)
        if nom in BITS:
            op = self.exige(self.operande(ops[1]), (MODIFIABLES - {"a"}) | ({"pcd", "pcx"} if nom == "btst" else set()))
            if ops[0].startswith("#"):
                self.mot(0x0800 | BITS[nom] << 6 | op[1])
                self.mot(self.constante(ops[0][1:]) & 0xFF)
            else:
                self.mot(0x0100 | registre(ops[0]) << 9 | BITS[nom] << 6 | op[1])
            return self.suite(op, 1)
        if nom in MULTIPLIE:
            op = self.operande(ops[0])
            self.exige(op, MODIFIABLES - {"a"} | {"imm", "pcd", "pcx"})
            self.mot(MULTIPLIE[nom] | registre(ops[1]) << 9 | op[1])
            return self.suite(op, 2)

        t = t or "w"
        if t not in TAILLES:
            raise Erreur(f"taille inconnue : .{t}")
        taille, champ = TAILLES[t], "bwl".index(t)
        if nom == "movem":
            vers_memoire = registre(ops[0].lower().split("/")[0].split("-")[0]) is not None
            op = self.operande(ops[1 if vers_memoire else 0])
            masque = self.liste(ops[0 if vers_memoire else 1])
            if vers_memoire and op[0] == "pre":
                masque = int(f"{masque:016b}"[::-1], 2)
            self.exige(op, (CONTROLE - {"pcd", "pcx"}) | {"pre"} if vers_memoire else CONTROLE | {"post"})
            self.mot((0x4880 if vers_memoire else 0x4C80) | (0x40 if t == "l" else 0) | op[1])
            self.mot(masque)
            return self.suite(op, taille)
        if nom[-1] in "lr" and nom[:-1] in DECALES:
            sorte, gauche = DECALES[nom[:-1]], 0x100 if nom[-1] == "l" else 0
            if len(ops) == 1 and registre(ops[0]) is None:
                op = self.exige(self.operande(ops[0]), MEMOIRE)
                self.mot(0xE0C0 | sorte << 9 | gauche | op[1])
                return self.suite(op, 2)
            if len(ops) == 1:
                ops = ["#1", ops[0]]
            code = 0xE000 | gauche | champ << 6 | sorte << 3 | registre(ops[1])
            if ops[0].startswith("#"):
                n = self.constante(ops[0][1:])
                if not 1 <= n <= 8 and self.passe == 2:
                    raise Erreur("décalage de 1 à 8")
                return self.mot(code | (n & 7) << 9)
            return self.mot(code | 0x20 | registre(ops[0]) << 9)
        if nom in UNAIRES:
            op = self.exige(self.operande(ops[0]), MODIFIABLES - {"a"})
            self.mot(UNAIRES[nom] | champ << 6 | op[1])
            return self.suite(op, taille)

        a, b = self.operande(ops[0]), self.operande(ops[1])
        if t == "b" and "a" in (a[0], b[0]):
            raise Erreur("octet interdit avec un registre d'adresse")
        if nom in ("move", "movea"):
            self.exige(b, MODIFIABLES)
            self.mot({"b": 0x1000, "w": 0x3000, "l": 0x2000}[t] | (b[1] & 7) << 9 | (b[1] >> 3) << 6 | a[1])
            self.suite(a, taille)
            return self.suite(b, taille)
        if nom in ("addq", "subq"):
            n = self.constante(ops[0][1:])
            if not 1 <= n <= 8 and self.passe == 2:
                raise Erreur("valeur de 1 à 8")
            self.exige(b, MODIFIABLES)
            self.mot(0x5000 | (n & 7) << 9 | (0x100 if nom == "subq" else 0) | champ << 6 | b[1])
            return self.suite(b, taille)
        if nom in ("addx", "subx"):
            memoire = 8 if a[0] == "pre" else 0
            return self.mot((0xD100 if nom == "addx" else 0x9100) | (b[1] & 7) << 9 | champ << 6 | memoire | a[1] & 7)
        if nom == "cmpm" or nom == "cmp" and a[0] == b[0] == "post":
            return self.mot(0xB108 | (b[1] & 7) << 9 | champ << 6 | a[1] & 7)
        if nom in ADRESSES or b[0] == "a" and nom + "a" in ADRESSES:
            code = ADRESSES[nom if nom in ADRESSES else nom + "a"]
            self.mot(code | (b[1] & 7) << 9 | (0x1C0 if t == "l" else 0xC0) | a[1])
            return self.suite(a, taille)
        if nom in IMMEDIATS or a[0] == "imm" and nom + "i" in IMMEDIATS and (nom == "eor" or b[0] != "d"):
            self.exige(b, MODIFIABLES - {"a"})
            self.mot(IMMEDIATS[nom if nom in IMMEDIATS else nom + "i"] | champ << 6 | b[1])
            self.suite(a, taille)
            return self.suite(b, taille)
        if nom == "eor":
            self.exige(b, MODIFIABLES - {"a"})
            self.mot(0xB100 | a[1] << 9 | champ << 6 | b[1])
            return self.suite(b, taille)
        if nom in BINAIRES:
            if b[0] == "d":
                if nom in ("and", "or"):
                    self.exige(a, {"d"} | MEMOIRE | {"imm", "pcd", "pcx"})
                self.mot(BINAIRES[nom] | b[1] << 9 | champ << 6 | a[1])
                return self.suite(a, taille)
            if a[0] != "d" or nom == "cmp":
                raise Erreur("mode d'adressage interdit")
            self.exige(b, MEMOIRE)
            self.mot(BINAIRES[nom] | a[1] << 9 | 0x100 | champ << 6 | b[1])
            return self.suite(b, taille)
        raise Erreur(f"instruction inconnue : {nom}")

    # --- Directives ---
    def directive(self, chemin, label, nom, reste):
        """Rend True si la ligne est une directive."""
        base, _, t = nom.partition(".")
        taille = TAILLES.get(t or "w")
        if nom == "section":
            n, genre, *chip = [x.lower() for x in coupe(reste)]
            chip = bool(chip) or genre.endswith("_c")
            genre = genre.replace("_c", "")
            if n not in self.sections:
                self.sections[n] = Section(n, genre, chip)
            self.sec = self.sections[n]
        elif nom == "even":
            if self.sec.taille & 1:
                self.ecrit(b"\0")
        elif nom == "incbin":
            self.ecrit(self.trouve(reste.strip('"'), chemin.parent).read_bytes())
        elif nom == "fail":
            raise Erreur(reste)
        elif base == "dc":
            for x in coupe(reste):
                if t == "b" and re.fullmatch(r'"[^"]*"', x):
                    self.ecrit(x[1:-1].encode("latin-1"))
                elif t == "l":
                    self.long(self.evalue(x))
                else:
                    self.ecrit(mixte(self.constante(x), 8 * taille).to_bytes(taille, "big"))
        elif base == "ds":
            self.ecrit(bytes(taille * self.constante(reste, True)))
        elif base == "dcb":
            nb, val = (coupe(reste) + ["0"])[:2]
            self.ecrit(mixte(self.constante(val), 8 * taille).to_bytes(taille, "big") * self.constante(nb, True))
        else:
            return False
        return True

    def tour(self, passe):
        self.passe, self.global_, self.rs = passe, "", 0
        self.sec = None
        conditions = []
        for chemin, n, label, nom, reste in self.lignes:
            try:
                if nom in ("ifd", "ifnd", "ifgt"):
                    vrai = self.constante(reste, True) > 0 if nom == "ifgt" and all(conditions) else \
                        (reste in self.symboles) == (nom == "ifd")
                    conditions.append(vrai)
                    continue
                if nom in ("else", "endc"):
                    if not conditions:
                        raise Erreur(f"{nom} sans condition")
                    ancien = conditions.pop()
                    if nom == "else":
                        conditions.append(not ancien)
                    continue
                if not all(conditions):
                    continue
                if nom == "equ":
                    self.definit(label, self.evalue(reste))
                    continue
                base, _, t = nom.partition(".")
                if nom == "rsreset":
                    self.rs = 0
                    continue
                if base == "rs":
                    if t != "b" and self.rs & 1:
                        raise Erreur("variable à une adresse impaire")
                    if label:
                        self.definit(label, Valeur(self.rs))
                    self.rs += TAILLES[t] * self.constante(reste, True)
                    continue
                if label:
                    if not label.startswith("."):
                        self.global_ = label
                    self.definit(self.nom(label), Valeur(self.sec.taille, self.sec))
                if nom and not self.directive(chemin, label, nom, reste):
                    self.instruction(nom, reste)
            except (Erreur, IndexError, TypeError, ValueError) as e:
                raise SystemExit(f"{chemin.name}:{n}: {e} [{nom} {reste}]")
        if conditions:
            raise SystemExit("endc manquant")

    def definit(self, nom, v):
        ancien = self.symboles.get(nom)
        if self.passe == 1:
            if ancien:
                raise Erreur(f"symbole déjà défini : {nom}")
        elif ancien and ancien.connu and ancien.n != v.n:
            raise Erreur(f"adresse instable : {nom}")
        self.symboles[nom] = v

    def assemble(self):
        self.tour(1)
        for s in self.sections.values():
            s.taille = 0
        self.tour(2)
        return list(self.sections.values())


def executable(sections):
    """Format hunk : en-tête, puis un bloc par section."""
    numeros = {id(s): n for n, s in enumerate(sections)}
    mots = lambda n: (n + 3) // 4
    s = struct.pack(">5I", 0x3F3, 0, len(sections), 0, len(sections) - 1)
    for sec in sections:
        s += struct.pack(">I", mots(sec.taille) | (0x40000000 if sec.chip else 0))
    for sec in sections:
        s += struct.pack(">2I", {"code": 0x3E9, "data": 0x3EA, "bss": 0x3EB}[sec.genre], mots(sec.taille))
        if sec.genre != "bss":
            s += bytes(sec.octets).ljust(4 * mots(sec.taille), b"\0")
        if sec.reloc:
            s += struct.pack(">I", 0x3EC)
            for cible, places in sorted(sec.reloc.items(), key=lambda c: numeros[id(c[0])]):
                s += struct.pack(f">{len(places) + 2}I", len(places), numeros[id(cible)], *places)
            s += struct.pack(">I", 0)
        s += struct.pack(">I", 0x3F2)
    return s


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    options = [a for a in sys.argv[1:] if a.startswith("-")]
    if len(args) != 2:
        raise SystemExit(__doc__)
    source, sortie = map(Path, args)
    a = Assembleur([o[2:] for o in options if o.startswith("-d")], [Path(o[2:]) for o in options if o.startswith("-i")])
    try:
        a.lit(source)
    except Erreur as e:
        raise SystemExit(f"ERREUR : {e}")
    sections = a.assemble()
    sortie.write_bytes(executable(sections))
    if "-l" in options:
        for nom, v in sorted(a.symboles.items(), key=lambda s: s[1].n):
            print(f"{v.n & 0xFFFFFFFF:08x} {v.sec.nom if v.sec else '-':8} {nom}")
    print(f"{sortie.name} : {sortie.stat().st_size} octets (" +
          ", ".join(f"{s.nom} {s.taille}" for s in sections) + ")")


if __name__ == "__main__":
    main()
