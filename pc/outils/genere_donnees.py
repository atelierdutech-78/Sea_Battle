"""Écrit src/donnees.rs et src/langues.rs à partir du jeu C64.

Sources : C64/BATAILLE_NAVALE_C64.md pour l'écran et les caractères, C64/outils/langues.py pour les textes.
"""
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ICI.parent / "C64/outils"))
import langues
from genere_donnees import lire_spec


def main():
    cars, ecran, couleurs = lire_spec()
    s = ["//! Fichier produit par outils/genere_donnees.py. Ne pas le modifier à la main.", "",
         "/// Caractères redéfinis : code écran, puis 8 octets.",
         f"pub const CARACTERES: [(u8, [u8; 8]); {len(cars)}] = ["]
    s += [f"    ({c}, [{', '.join(map(str, o))}]), // {nom}" for c, nom, o in cars] + ["];"]
    for titre, nom, bloc in (("Codes écran du plateau vide", "ECRAN", ecran), ("Couleurs du plateau vide", "COULEURS", couleurs)):
        s += ["", f"/// {titre}.", "#[rustfmt::skip]", f"pub const {nom}: [u8; 1000] = ["]
        s += ["    " + ", ".join(map(str, l)) + "," for l in bloc] + ["];"]
    (ICI / "src/donnees.rs").write_bytes(("\n".join(s) + "\n").encode())
    ecrit_langues()


def ecrit_langues():
    table = langues.textes_pc()
    langues.controle(table)
    s = ["//! Fichier produit par outils/genere_donnees.py. Ne pas le modifier à la main.", "",
         "/// Numéros des textes.", "pub mod t {"]
    s += [f"    pub const {cle}: usize = {n};" for n, (cle, *_) in enumerate(table)] + ["}", "",
         "pub const NB_LANGUES: usize = %d;" % len(langues.LANGUES),
         "/// Nom de chaque langue dans le fichier des réglages.",
         f"pub const CODES_LANGUES: [&str; NB_LANGUES] = [{', '.join(chr(34) + l + chr(34) for l in langues.LANGUES)}];",
         "/// Langue proposée au départ : le français.", f"pub const LANGUE_DEPART: usize = {langues.DEPART};", "",
         "/// Textes en anglais, français, espagnol, portugais et italien.", "#[rustfmt::skip]",
         f"pub const TEXTES: [[&str; {len(table)}]; NB_LANGUES] = ["]
    for n in range(len(langues.LANGUES)):
        s += ["    ["] + [f'        "{t[2 + n]}",' for t in table] + ["    ],"]
    s += ["];", "", "/// Grand titre en quarts de caractère : deux mots de 3 lignes.", "#[rustfmt::skip]",
          "pub const LETTRES: [[[u8; 24]; 6]; NB_LANGUES] = ["]
    for langue in langues.LANGUES:
        s += ["    ["] + [f"        [{', '.join(map(str, r))}]," for r in langues.grand_titre(langue)] + ["    ],"]
    s += ["];", "", "/// Lettres accentuées, avec leur code écran.",
          f"pub const ACCENTS: [(char, u8); {len(langues.CODES)}] = ["]
    s += [f"    ('{c}', {n})," for c, n in langues.CODES.items()] + ["];"]
    (ICI / "src/langues.rs").write_bytes(("\n".join(s) + "\n").encode())


if __name__ == "__main__":
    main()
