"""Disquette Amstrad : image .dsk au format DATA (40 pistes, 9 secteurs, 178 Ko) avec des fichiers AMSDOS."""
import struct

PISTES, SECTEURS, TAILLE = 40, 9, 512
BLOC = 1024
ENTREES = 64


def entete_amsdos(nom, contenu, charge, depart):
    """Les 128 octets qu'AMSDOS place devant un fichier binaire."""
    e = bytearray(128)
    e[1:12] = nom_disque(nom)
    e[18] = 2                                               # binaire
    struct.pack_into("<H", e, 21, charge)
    struct.pack_into("<HH", e, 24, len(contenu), depart)
    e[64:67] = len(contenu).to_bytes(3, "little")
    struct.pack_into("<H", e, 67, sum(e[:67]))
    return bytes(e)


def nom_disque(nom):
    base, _, extension = nom.upper().partition(".")
    assert 1 <= len(base) <= 8 and len(extension) <= 3, nom
    return base.ljust(8).encode("ascii") + extension.ljust(3).encode("ascii")


class Disquette:
    def __init__(self):
        self.octets = bytearray(b"\xE5" * (PISTES * SECTEURS * TAILLE))
        self.bloc, self.entree = ENTREES * 32 // BLOC, 0    # les deux premiers blocs sont le catalogue

    def fichier(self, nom, contenu):
        """Écrit le fichier tel quel, en-tête AMSDOS compris."""
        for extension, debut in enumerate(range(0, len(contenu), 16 * BLOC)):
            partie = contenu[debut:debut + 16 * BLOC]
            blocs = []
            for k in range(0, len(partie), BLOC):
                place = self.bloc * BLOC
                assert place + BLOC <= len(self.octets), "disquette pleine"
                self.octets[place:place + BLOC] = partie[k:k + BLOC].ljust(BLOC, b"\x1A")
                blocs.append(self.bloc)
                self.bloc += 1
            enregistrements = -(-len(partie) // 128)
            assert self.entree < ENTREES, "catalogue plein"
            self.octets[self.entree * 32:self.entree * 32 + 32] = (b"\0" + nom_disque(nom) + bytes((extension, 0, 0, enregistrements))
                                                                 + bytes(blocs).ljust(16, b"\0"))
            self.entree += 1

    def image(self):
        """Image standard CPCEMU. Les secteurs sont entrelacés comme par le formatage d'AMSDOS."""
        ordre = [0, 5, 1, 6, 2, 7, 3, 8, 4]
        piste = SECTEURS * TAILLE
        s = bytearray(b"MV - CPCEMU Disk-File\r\nDisk-Info\r\n".ljust(48, b"\0") + struct.pack("<BBH", PISTES, 1, piste + 256))
        s = s.ljust(256, b"\0")
        for t in range(PISTES):
            e = b"Track-Info\r\n".ljust(16, b"\0") + bytes((t, 0, 0, 0, 2, SECTEURS, 0x4E, 0xE5))
            e += b"".join(bytes((t, 0, 0xC1 + n, 2, 0, 0, 0, 0)) for n in ordre)
            s += e.ljust(256, b"\0")
            for n in ordre:
                s += self.octets[t * piste + n * TAILLE:][:TAILLE]
        return bytes(s)


def lit_fichier(image, nom):
    """Rend le contenu d'un fichier d'une image .dsk standard ou étendue, ou None. Sert aux essais."""
    pistes, secteurs = image[48], {}
    etendue = image.startswith(b"EXTENDED")
    place = 256
    for t in range(pistes):
        taille = image[52 + t] * 256 if etendue else struct.unpack_from("<H", image, 50)[0]
        donnee = place + 256
        for n in range(image[place + 21]):
            info = image[place + 24 + 8 * n:][:8]
            longueur = struct.unpack_from("<H", info, 6)[0] if etendue else TAILLE
            secteurs[t, info[2] & 15] = image[donnee:donnee + longueur]
            donnee += longueur
        place += taille
    octets = b"".join(secteurs[t, n] for t in range(pistes) for n in range(1, SECTEURS + 1))
    parties = []
    for n in range(ENTREES):
        e = octets[n * 32:n * 32 + 32]
        if e[0] == 0 and bytes(c & 127 for c in e[1:12]) == nom_disque(nom):
            contenu = b"".join(octets[b * BLOC:(b + 1) * BLOC] for b in e[16:] if b)
            parties.append((e[12], contenu[:e[15] * 128]))
    return b"".join(c for _, c in sorted(parties)) if parties else None
