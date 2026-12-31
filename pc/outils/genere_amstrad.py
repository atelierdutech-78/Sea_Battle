"""Écrit src/donnees_amstrad.rs et src/amstrad.bin, pour le thème Amstrad, à partir des dessins et des sons de la version Amstrad.

Sources : Amstrad/outils/genere_graphismes.py et genere_sons.py, qui calculent toutes les images et tous les sons.
amstrad.bin : l'image du titre (160 points par ligne), puis les cases (8 x 16 points). Un octet par point, le stylo,
compressé en ByteRun1 comme amiga.bin.
"""
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ICI.parent / "C64/outils"), str(ICI.parent / "Amstrad/outils")]
import genere_graphismes as g
import genere_sons
import langues


def compresse(s):
    """ByteRun1 : n < 128, n + 1 octets à copier ; sinon l'octet suivant est répété 257 - n fois."""
    r, n = bytearray(), 0
    while n < len(s):
        m = n
        while m < len(s) and s[m] == s[n] and m - n < 128:
            m += 1
        if m - n > 1:
            r += bytes([257 - (m - n), s[n]])
            n = m
            continue
        m = n + 1
        while m < len(s) and m - n < 128 and s[m:m + 1] != s[m + 1:m + 2]:
            m += 1
        r += bytes([m - n - 1]) + s[n:m]
        n = m
    return bytes(r)


def liste(nom, genre, valeurs):
    return ["#[rustfmt::skip]", f"pub const {nom}: [{genre}; {len(valeurs)}] = [{', '.join(map(str, valeurs))}];"]


def main():
    image, cases = g.titre(), g.cases()
    bloc = bytes(p for r in image for p in r) + bytes(p for _, c in cases for r in c for p in r)
    s = ["//! Fichier produit par outils/genere_amstrad.py. Ne pas le modifier à la main.", "",
         'pub static COMPRESSE: &[u8] = include_bytes!("amstrad.bin");', f"pub const TAILLE: usize = {len(bloc)};",
         f"pub const TITRE_H: usize = {g.TITRE_H};", f"pub const HORIZON: usize = {g.HORIZON};", f"pub const MENU_Y: usize = {g.MENU_Y};",
         "// Numéro de chaque case."]
    s += [f"pub const CASE_{nom}: usize = {n};" for n, (nom, _) in enumerate(cases) if nom]
    s += [f"pub const NB_GERBE: usize = {len(g.GERBE)};", f"pub const NB_EXPLOSION: usize = {len(g.EXPLOSION)};"]
    s += ["/// Encre de chaque stylo, de 0 à 26."] + liste("STYLOS_JEU", "u8", g.JEU) + liste("STYLOS_TITRE", "u8", g.TITRE)
    s += ["/// Encre du ciel, pour chaque ligne jusqu'à l'horizon."] + liste("CIEL", "u8", [e for n, e in g.CIEL for _ in range(n)])
    s += ["/// Petite police du tableau de bord : code ASCII, puis huit lignes de 3 bits.", "#[rustfmt::skip]",
          f"pub const PETITE: [(u8, [u8; 8]); {len(g.PETITE)}] = ["]
    s += [f"    ({ord(c)}, {g.petite(c)})," for c in g.PETITE] + ["];"]
    lettres = sorted({c for m in langues.MOTS.values() for mot in m for c in mot})
    s += ["/// Lettres du grand titre : lettre, largeur, puis six rangées, bit 7 à gauche.", "#[rustfmt::skip]",
          f"pub const LETTRES: [(u8, usize, [u8; 6]); {len(lettres)}] = ["]
    for c in lettres:
        r = langues.LETTRES[c].split()
        s.append(f"    (b'{c}', {len(r[0])}, [" + ", ".join("0b" + x.replace("#", "1").replace(".", "0").ljust(8, "0") for x in r) + "]),")
    s += ["];", f"pub const LOGOS: [[&str; 2]; {len(langues.LANGUES)}] = ["]
    s += [f'    ["{a}", "{b}"],' for a, b in (langues.MOTS[l] for l in langues.LANGUES)] + ["];", ""]

    s += ["/// Périodes du circuit AY, à partir du do 2."]
    s += liste("PERIODES", "u16", [round(62500 / (65.406 * 2 ** (o + n / 12))) for o in range(5) for n in range(12)])
    s += ["/// Chaque trame d'un instrument : drapeaux et volume, puis hauteur du bruit ou glissement de la note.",
          "#[rustfmt::skip]", f"pub static INSTRUMENTS: [&[(u8, u8)]; {len(genere_sons.INSTRUMENTS)}] = ["]
    s += [f"    &[{', '.join(f'({a}, {b})' for a, b in t)}], // {nom}" for nom, t in genere_sons.INSTRUMENTS.items()]
    s += ["];", "/// Trames, instrument (0 = l'instrument continue), hauteur dans PERIODES.", "pub type Note = (u8, u8, u8);"]

    def notes(voix):
        return "&[" + ", ".join(f"({d}, {genere_sons.NOMS[i] if i else 0}, {n})" for d, i, n in voix) + "]"
    s += ["/// Effets, dans l'ordre de `son::Effet` : une à trois voix.", "#[rustfmt::skip]",
          f"pub static EFFETS: [&[&[Note]]; {len(genere_sons.EFFETS)}] = ["]
    s += [f"    &[{', '.join(map(notes, v))}], // {nom}" for nom, v in genere_sons.EFFETS.items()] + ["];"]
    s += ["/// Musique du titre, en boucle.", "#[rustfmt::skip]", "pub static MUSIQUE: [&[Note]; 3] = ["]
    s += [f"    {notes(v)}," for v in genere_sons.musique()] + ["];"]
    (ICI / "src/donnees_amstrad.rs").write_bytes(("\n".join(s) + "\n").encode())
    (ICI / "src/amstrad.bin").write_bytes(compresse(bloc))


if __name__ == "__main__":
    main()
