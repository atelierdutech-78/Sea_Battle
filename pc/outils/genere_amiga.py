"""Écrit src/donnees_amiga.rs, src/amiga.bin et src/amiga_sons.bin, pour le thème Amiga, à partir des dessins de la version Amiga.

Sources : Amiga/outils/genere_graphismes.py et genere_sons.py, qui calculent toutes les images et tous les sons.
amiga.bin : un octet par point (numéro de couleur, 255 = transparent), compressé en ByteRun1.
amiga_sons.bin : échantillons signés de 8 bits, à la suite.
"""
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ICI.parent / "C64/outils"), str(ICI.parent / "Amiga/outils")]
import genere_graphismes as g
import genere_sons
import langues


def main():
    bobs, avances = g.dessine_bobs()
    bloc, places = bytearray(), {}

    def ajoute(nom, points):
        places[nom] = f"Image {{ debut: {len(bloc)}, l: {len(points[0])}, h: {len(points)} }}"
        bloc.extend(255 if c is None else c for ligne in points for c in ligne)
    for nom, points in (("titre", g.decor_titre()), ("jeu", g.decor_jeu()), ("aide", g.decor_aide())):
        ajoute(nom, points)
    for nom, (points, _) in bobs.items():
        ajoute(nom, points)
    for nom, lignes in (("viseur", g.VISEUR),):
        ajoute(nom, [[None if c in ".0" else 20 + int(c) for c in l] for l in lignes])

    def liste(noms):
        return "[" + ", ".join(places[n] for n in noms) + "]"
    types = [cle for cle, _ in g.BATEAUX]
    s = ["//! Fichier produit par outils/genere_amiga.py. Ne pas le modifier à la main.", "",
         "/// Place d'une image dans amiga.bin, une fois décompressé.", "#[derive(Clone, Copy)]",
         "pub struct Image {", "    pub debut: usize,", "    pub l: usize,", "    pub h: usize,", "}", "",
         'pub static COMPRESSE: &[u8] = include_bytes!("amiga.bin");',
         f"pub const TAILLE: usize = {len(bloc)};"]
    for nom, v in (("LARGEUR", g.LARGEUR), ("HAUTEUR", g.HAUTEUR), ("CASE", g.CASE), ("PLATEAU_X", g.PLATEAU_X), ("PLATEAU_Y", g.PLATEAU_Y),
                   ("LOGO_Y", g.LOGO_Y), ("HORIZON", g.HORIZON), ("VAGUES", g.VAGUES)):
        s.append(f"pub const {nom}: usize = {v};")
    for nom in ("titre", "jeu", "aide", "flamme", "rond", "viseur"):
        s.append(f"pub const {nom.upper()}: Image = {places[nom]};")
    s += ["/// Aspect (à flot, placement, refusé, coulé), genre, puis horizontal et vertical.", "#[rustfmt::skip]",
          "pub const NAVIRES: [[[Image; 2]; 4]; 4] = ["]
    s += ["    [" + ", ".join(liste([f"{c}_{v}h", f"{c}_{v}v"]) for c in types) + "]," for v in "norc"] + ["];"]
    s += ["/// Petits bateaux du tableau de bord : à flot, puis coulés.", "#[rustfmt::skip]", "pub const TABLEAU: [[Image; 4]; 2] = ["]
    s += [f"    {liste([f'{c}p_{v}h' for c in types])}," for v in "nc"] + ["];"]
    for nom, nb in (("explo", 7), ("gerbe", 6)):
        s += ["#[rustfmt::skip]", f"pub const {nom.upper()}: [Image; {nb}] = {liste([f'{nom}{k}' for k in range(nb)])};"]
    s += ["/// Lettres du grand titre : lettre, avance en points, image.", "#[rustfmt::skip]",
          f"pub const LETTRES: [(u8, usize, Image); {len(avances)}] = ["]
    s += [f"    (b'{c}', {a}, {places[f'lettre_{c.lower()}']})," for c, a in zip(g.LETTRES, avances)] + ["];"]
    s += [f"pub const LOGOS: [[&str; 2]; {len(langues.LANGUES)}] = ["]
    s += [f'    ["{a}", "{b}"],' for a, b in (langues.MOTS[l] for l in langues.LANGUES)] + ["];", "", "// Couleurs de 12 bits."]
    for nom, t in (("PALETTE_TITRE", g.PALETTE_TITRE), ("PALETTE_JEU", g.PALETTE_JEU), ("CIEL", g.CIEL), ("ABYSSE", g.ABYSSE),
                   ("CHROME", g.chromes()), ("MER_TITRE", g.MER_TITRE), ("MER_JEU", g.MER_JEU)):
        s += ["#[rustfmt::skip]", f"pub const {nom}: [u16; {len(t)}] = ["]
        s += ["    " + ", ".join(f"0x{v:03x}" for v in t[k:k + 16]) + "," for k in range(0, len(t), 16)] + ["];"]
    s += ["/// Décalage de chaque ligne du reflet, en points.", "#[rustfmt::skip]",
          f"pub const SINUS: [usize; {len(g.SINUS)}] = [{', '.join(str(v & 15) for v in g.SINUS)}];"]
    sons, son = genere_sons.sons(), b""
    s += ["", 'pub static SONS: &[u8] = include_bytes!("amiga_sons.bin");', "/// Début et longueur de chaque instrument dans SONS.",
          f"pub const INSTRUMENTS: [(usize, usize); {len(sons)}] = ["]
    for nom, e in sons.items():
        s.append(f"    ({len(son)}, {len(e)}), // {nom}")
        son += e
    s += ["];", "/// Trames, instrument (0 = laisse sonner), volume de 0 à 64, note de 0 (do 1) à 35.", "pub type Note = (u8, u8, u8, u8);"]
    numeros = {"": 0} | {nom: n for n, nom in enumerate(sons, 1)}

    def notes(voix):
        return "&[" + ", ".join(f"({d}, {numeros[i]}, {v}, {n})" for d, i, v, n in voix) + "]"
    s += ["/// Effets, dans l'ordre de `son::Effet` : une à trois voix.", "#[rustfmt::skip]",
          f"pub static EFFETS: [&[&[Note]]; {len(genere_sons.EFFETS)}] = ["]
    s += [f"    &[{', '.join(map(notes, v))}], // {nom}" for nom, v in genere_sons.EFFETS.items()] + ["];"]
    s += ["/// Musique du titre, en boucle.", "#[rustfmt::skip]", "pub static MUSIQUE: [&[Note]; 4] = ["]
    s += [f"    {notes(v)}," for v in genere_sons.musique()] + ["];"]
    (ICI / "src/amiga_sons.bin").write_bytes(son)
    (ICI / "src/donnees_amiga.rs").write_bytes(("\n".join(s) + "\n").encode())
    (ICI / "src/amiga.bin").write_bytes(g.compresse(bytes(bloc)))


if __name__ == "__main__":
    main()
