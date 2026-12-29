"""Écrit une disquette Amiga amorçable (ADF de 880 Ko, système de fichiers OFS, lisible par tous les Amiga)."""
import struct

BLOCS, RACINE, BITMAP = 1760, 880, 881
DATE = (17532, 0, 0)                                        # 1er janvier 2026, pour un fichier toujours identique


def somme(bloc, place):
    """Le total des mots de 32 bits doit valoir 0."""
    struct.pack_into(">I", bloc, place, 0)
    struct.pack_into(">I", bloc, place, -sum(struct.unpack(">128I", bloc)) & 0xFFFFFFFF)


def hache(nom):
    h = len(nom)
    for c in nom.upper().encode("latin-1"):
        h = (h * 13 + c) & 0x7FF
    return h % 72


class Disquette:
    def __init__(self, nom):
        self.blocs = {RACINE: bytearray(512), BITMAP: bytearray(512)}
        r = self.blocs[RACINE]
        struct.pack_into(">6I", r, 0, 2, 0, 0, 72, 0, 0)
        struct.pack_into(">2I", r, 312, 0xFFFFFFFF, BITMAP)
        for place in (420, 472, 484):
            struct.pack_into(">3I", r, place, *DATE)
        self.nomme(r, nom)
        struct.pack_into(">I", r, 508, 1)
        self.libre = 882

    def nomme(self, bloc, nom):
        n = nom.encode("latin-1")
        assert len(n) <= 30
        bloc[432:433 + len(n)] = bytes([len(n)]) + n

    def nouveau(self):
        n = self.libre
        self.libre = n + 1 if n + 1 < BLOCS else 2          # la fin du disque, puis le début
        assert n not in self.blocs, "disquette pleine"
        self.blocs[n] = bytearray(512)
        return n

    def range(self, n, nom, parent, genre):
        """Remplit la fin d'un en-tête et le met dans son dossier."""
        b, p = self.blocs[n], self.blocs[parent]
        struct.pack_into(">2I", b, 0, 2, n)
        struct.pack_into(">3I", b, 420, *DATE)
        self.nomme(b, nom)
        place = 24 + 4 * hache(nom)
        struct.pack_into(">2I", b, 496, struct.unpack_from(">I", p, place)[0], parent)
        struct.pack_into(">i", b, 508, genre)
        struct.pack_into(">I", p, place, n)

    def dossier(self, nom, parent=RACINE):
        n = self.nouveau()
        self.range(n, nom, parent, 2)
        return n

    def fichier(self, nom, donnees, parent=RACINE):
        entete = self.nouveau()
        self.range(entete, nom, parent, -3)
        struct.pack_into(">I", self.blocs[entete], 324, len(donnees))
        morceaux = [donnees[i:i + 488] for i in range(0, len(donnees), 488)]
        numeros = []
        table = entete
        for k, m in enumerate(morceaux):
            if k and k % 72 == 0:                           # table pleine : bloc d'extension
                suite = self.nouveau()
                struct.pack_into(">I", self.blocs[table], 504, suite)
                struct.pack_into(">2I", self.blocs[suite], 0, 16, suite)
                struct.pack_into(">I", self.blocs[suite], 500, entete)
                struct.pack_into(">i", self.blocs[suite], 508, -3)
                table = suite
            n = self.nouveau()
            numeros.append(n)
            struct.pack_into(">I", self.blocs[table], 8, k % 72 + 1)
            struct.pack_into(">I", self.blocs[table], 24 + 4 * (71 - k % 72), n)
            struct.pack_into(">4I", self.blocs[n], 0, 8, entete, k + 1, len(m))
            self.blocs[n][24:24 + len(m)] = m
        for n, suivant in zip(numeros, numeros[1:] + [0]):
            struct.pack_into(">I", self.blocs[n], 16, suivant)
        if numeros:
            struct.pack_into(">I", self.blocs[entete], 16, numeros[0])

    def image(self, amorce):
        carte = [0xFFFFFFFF] * 55
        for n in self.blocs:
            carte[(n - 2) // 32] &= ~(1 << (n - 2) % 32)
        carte[54] &= (1 << (BLOCS - 2 - 54 * 32)) - 1
        struct.pack_into(">55I", self.blocs[BITMAP], 4, *carte)
        for n, b in self.blocs.items():
            somme(b, 0 if n == BITMAP else 20)
        disque = bytearray(512 * BLOCS)
        for n, b in self.blocs.items():
            disque[512 * n:512 * n + 512] = b
        debut = bytearray(b"DOS\0" + bytes(4) + struct.pack(">I", RACINE) + amorce).ljust(1024, b"\0")
        total = 0
        for mot in struct.unpack(">256I", debut):
            total += mot
            total = (total & 0xFFFFFFFF) + (total >> 32)
        struct.pack_into(">I", debut, 4, ~total & 0xFFFFFFFF)
        disque[:1024] = debut
        return bytes(disque)
