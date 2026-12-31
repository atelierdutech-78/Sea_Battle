"""Cassette Amstrad : image .cdt d'un fichier binaire, lisible par RUN" sur un CPC 464.

Le fichier est coupé en blocs de 2 Ko. Chaque bloc a un en-tête (synchronisation &2C) et des données (&16),
en segments de 256 octets suivis de leur contrôle CRC.
"""
import struct

T_PAR_SECONDE = 3500000
BLOC = 2048


def crc(segment):
    c = 0xFFFF
    for octet in segment:
        c ^= octet << 8
        for _ in range(8):
            c = (c << 1 ^ 0x1021 if c & 0x8000 else c << 1) & 0xFFFF
    return struct.pack(">H", c ^ 0xFFFF)


def enregistrement(synchro, contenu, pause, bauds):
    """Bloc TZX &11 : la durée d'un bit à 1 est le double de celle d'un bit à 0."""
    zero = T_PAR_SECONDE // bauds // 3
    un = 2 * zero
    d = bytes((synchro,))
    for k in range(0, len(contenu), 256):
        segment = contenu[k:k + 256].ljust(256, b"\0")
        d += segment + crc(segment)
    d += b"\xFF" * 4
    return (b"\x11" + struct.pack("<6HBH", un, zero, zero, zero, un, 4096, 8, pause) + len(d).to_bytes(3, "little") + d)


def cassette(nom, contenu, charge, depart, bauds=2000):
    s = b"ZXTape!\x1A\x01\x14" + b"\x20" + struct.pack("<H", 2000)
    blocs = [contenu[k:k + BLOC] for k in range(0, len(contenu), BLOC)]
    for n, bloc in enumerate(blocs):
        e = nom.encode("ascii").ljust(16, b"\0")
        e += struct.pack("<BBBHHBHH", n + 1, 255 * (n == len(blocs) - 1), 2, len(bloc), charge + n * BLOC, 255 * (n == 0),
                         len(contenu), depart)
        s += enregistrement(0x2C, e, 15, bauds) + enregistrement(0x16, bloc, 2500, bauds)
    return s
