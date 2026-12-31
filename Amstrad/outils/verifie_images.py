"""Relit la disquette et la cassette du jeu et les compare au programme. N'utilise pas d'émulateur.

Usage : verifie_images.py
"""
import struct
import sys

from cassette import crc
from construit import RACINE, assemble
from disquette import lit_fichier


def controle(nom, juste):
    print("OK   " if juste else "ECHEC", nom)
    return bool(juste)


def lit_cassette(s):
    """Rend [(synchro, contenu)] et contrôle chaque segment."""
    assert s[:10] == b"ZXTape!\x1A\x01\x14"
    n, blocs = 10, []
    while n < len(s):
        if s[n] == 0x20:
            n += 3
            continue
        assert s[n] == 0x11
        long = int.from_bytes(s[n + 16:n + 19], "little")
        d = s[n + 19:n + 19 + long]
        n += 19 + long
        assert d[-4:] == b"\xFF" * 4 and (len(d) - 5) % 258 == 0
        segments = [d[k:k + 258] for k in range(1, len(d) - 4, 258)]
        assert all(crc(x[:256]) == x[256:] for x in segments)
        blocs.append((d[0], b"".join(x[:256] for x in segments)))
    return blocs


def main():
    debut, programme, _ = assemble()
    f = lit_fichier((RACINE / "Sea-Battle.dsk").read_bytes(), "SEABAT.BIN") or b""
    e = f[:128].ljust(128, b"\0")
    justes = [controle("disquette : programme", f[128:128 + len(programme)] == programme),
              controle("disquette : en-tête AMSDOS", struct.unpack_from("<H", e, 67)[0] == sum(e[:67]) and e[18] == 2
                       and struct.unpack_from("<H", e, 21)[0] == debut and struct.unpack_from("<HH", e, 24) == (len(programme), debut))]
    blocs = lit_cassette((RACINE / "Sea-Battle.cdt").read_bytes())
    lu = b"".join(d[:struct.unpack_from("<H", t, 19)[0]] for (_, t), (_, d) in zip(blocs[::2], blocs[1::2]))
    justes += [controle("cassette : programme", lu == programme),
               controle("cassette : ordre des blocs", [b for b, _ in blocs] == [0x2C, 0x16] * (len(blocs) // 2)
                        and [t[16] for _, t in blocs[::2]] == list(range(1, len(blocs) // 2 + 1))
                        and [t[17] for _, t in blocs[::2]] == [0] * (len(blocs) // 2 - 1) + [255])]
    sys.exit(not all(justes))


if __name__ == "__main__":
    main()
