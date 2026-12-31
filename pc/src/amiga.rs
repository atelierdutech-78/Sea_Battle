//! Thème Amiga : décors, bateaux et couleurs de la version Amiga, en 320 x 256.
//!
//! Le jeu écrit toujours l'écran de caractères du C64. Ce module en reprend les textes,
//! et dessine le plateau d'après les bateaux et les tirs gardés dans `Ecran`.

use std::sync::OnceLock;

use crate::donnees_amiga::*;
use crate::ecran::{Aspect, Ecran, Page, BLANC, BLEU_CLAIR, CAR_EAU, CYAN, ROUGE_CLAIR};
use crate::langues::t;
use crate::police::code_ecran;

const PANNEAU_X: usize = 216;
const PANNEAU_Y: usize = 24;
const MENU_X: usize = 56;
const MENU_Y: usize = 168;
const MENU_PAS: usize = 12;
const TRAMES_ECLAT: usize = 4; // par image d'un tir
const FLECHE: u8 = 62;
const CAR_BLOC: u8 = 160;
const TRANSPARENT: u8 = 255;

/// Numéro du bateau : porte-avions, croiseur, deux sous-marins, torpilleur.
const GENRES: [usize; 5] = [0, 1, 2, 2, 3];
const PLACES_TABLEAU: [(usize, usize); 5] = [(4, 12), (4, 46), (4, 80), (52, 80), (4, 114)];

/// Couleur de chaque ligne d'un caractère. L'ombre a la couleur 2.
type Style = [u8; 8];
const STYLE_BLANC: Style = [1, 1, 1, 7, 7, 6, 6, 6];
const STYLE_OR: Style = [26, 26, 26, 25, 25, 27, 27, 27];
const STYLE_CYAN: Style = [1, 12, 12, 12, 13, 13, 13, 13];
const STYLE_BLEU: Style = [12, 12, 12, 30, 30, 30, 30, 30];
const STYLE_MENU: Style = [12; 8];

/// La couleur 21 du viseur bat.
const BATTEMENT: [u16; 8] = [0xf42, 0xf64, 0xf86, 0xfa8, 0xfca, 0xfa8, 0xf86, 0xf64];

/// Toutes les images, un octet par point.
fn images() -> &'static [u8] {
    static IMAGES: OnceLock<Vec<u8>> = OnceLock::new();
    IMAGES.get_or_init(|| decompresse(COMPRESSE, TAILLE))
}

/// Décompresse du ByteRun1.
pub(crate) fn decompresse(mut reste: &[u8], taille: usize) -> Vec<u8> {
    let mut sortie = Vec::with_capacity(taille);
    while let [n, suite @ ..] = reste {
        let n = *n as usize;
        if n < 128 {
            sortie.extend_from_slice(&suite[..n + 1]);
            reste = &suite[n + 1..];
        } else {
            sortie.resize(sortie.len() + 257 - n, suite[0]);
            reste = &suite[1..];
        }
    }
    debug_assert_eq!(sortie.len(), taille);
    sortie
}

/// Image en numéros de couleur.
struct Toile<'a> {
    points: Vec<u8>,
    ecran: &'a Ecran,
}

impl Toile<'_> {
    fn pose(&mut self, image: Image, x0: usize, y0: usize) {
        let source = &images()[image.debut..image.debut + image.l * image.h];
        for (dy, ligne) in source.chunks_exact(image.l).enumerate() {
            for (dx, &c) in ligne.iter().enumerate() {
                self.point(x0 + dx, y0 + dy, c);
            }
        }
    }

    fn point(&mut self, x: usize, y: usize, couleur: u8) {
        if couleur != TRANSPARENT && x < LARGEUR && y < HAUTEUR {
            self.points[y * LARGEUR + x] = couleur;
        }
    }

    /// Un caractère et son ombre, un point plus bas à droite.
    fn car(&mut self, x: usize, y: usize, code: u8, style: &Style) {
        if code == CAR_BLOC {
            (0..7).for_each(|dx| self.point(x + dx, y + 7, 25)); // curseur de saisie
            return;
        }
        let dessin = self.ecran.police[code as usize];
        for (decalage, ombre) in [(1, true), (0, false)] {
            for (dy, octet) in dessin.iter().enumerate() {
                for dx in (0..8).filter(|dx| octet >> (7 - dx) & 1 == 1) {
                    self.point(x + dx + decalage, y + dy + decalage, if ombre { 2 } else { style[dy] });
                }
            }
        }
    }

    fn texte(&mut self, x: usize, y: usize, codes: &[u8], style: &Style) {
        for (n, &code) in codes.iter().enumerate() {
            self.car(x + 8 * n, y, code, style);
        }
    }

    /// Texte centré sur x, sans les espaces des bords.
    fn centre(&mut self, x: usize, y: usize, codes: &[u8], style: &Style) {
        let codes = serre(codes);
        self.texte(x.saturating_sub(4 * codes.len()), y, codes, style);
    }

    fn dit(&mut self, x: usize, y: usize, numero: usize, style: &Style) {
        let codes: Vec<u8> = self.ecran.dit(numero).chars().map(code_ecran).collect();
        self.texte(x, y, &codes, style);
    }

    fn page_titre(&mut self) {
        // Une ligne du menu : flèche ou espace, puis texte. Les bateaux ont des codes à partir de 64.
        let lignes = (12..24).map(|n| serre(ligne(self.ecran, n))).filter(|l| l.iter().any(|&c| c < 64 && c != 32));
        let entrees: Vec<(bool, Vec<u8>)> = lignes
            .map(|l| match l {
                [FLECHE, texte @ ..] => (true, serre(texte).to_vec()),
                _ => (false, l.to_vec()),
            })
            .collect();
        let langue = match entrees.iter().position(|e| e.0) {
            Some(n) if self.ecran.page == Page::Langue => n, // le grand titre suit le menu
            _ => self.ecran.langue,
        };
        self.logo(langue);
        for (n, (choisie, texte)) in entrees.iter().enumerate() {
            let y = MENU_Y + n * if entrees.len() > 5 { MENU_PAS - 1 } else { MENU_PAS };
            if *choisie {
                self.car(MENU_X - 16, y, FLECHE, &STYLE_OR);
            }
            self.texte(MENU_X, y, texte, &STYLE_MENU);
        }
        self.centre(LARGEUR / 2, 241, ligne(self.ecran, 24), &STYLE_MENU);
    }

    fn logo(&mut self, langue: usize) {
        for (n, mot) in LOGOS[langue].iter().enumerate() {
            let lettres = || mot.bytes().filter_map(|c| LETTRES.iter().find(|l| l.0 == c));
            let mut x = (LARGEUR - lettres().map(|l| l.1).sum::<usize>()) / 2;
            for &(_, avance, image) in lettres() {
                self.pose(image, x, LOGO_Y + 38 * n);
                x += avance;
            }
        }
    }

    /// Aide, records et menus du réseau : les mêmes lignes que sur C64, avec un peu plus d'espace.
    fn page_texte(&mut self) {
        let e = self.ecran;
        for (n, (&code, &couleur)) in e.codes[..960].iter().zip(&e.couleurs).enumerate() {
            let style = match couleur {
                _ if code == FLECHE => &STYLE_OR,
                BLANC => &STYLE_BLANC,
                CYAN => &STYLE_CYAN,
                BLEU_CLAIR | ROUGE_CLAIR => &STYLE_BLEU,
                _ => &STYLE_MENU,
            };
            self.car(n % 40 * 8, 8 + n / 40 * 9, code, style);
        }
        self.centre(LARGEUR / 2, 234, ligne(e, 24), &STYLE_CYAN);
    }

    fn page_plateau(&mut self) {
        let e = self.ecran;
        let fin = !serre(&e.resultat).is_empty();
        if fin {
            self.centre(LARGEUR / 2, 3, &e.resultat, &STYLE_MENU);
        } else if !serre(ligne(e, 1)).is_empty() {
            self.centre(LARGEUR / 2, 3, ligne(e, 1), &STYLE_MENU); // nom de l'adversaire
        } else {
            let titre: Vec<u8> = e.dit(t::TITRE).chars().map(code_ecran).collect();
            self.centre(LARGEUR / 2, 3, &titre, &STYLE_MENU);
        }
        for n in 0..10 {
            let nombre: Vec<u8> = (n + 1).to_string().chars().map(code_ecran).collect();
            self.centre(PLATEAU_X + n * CASE + CASE / 2, 14, &nombre, &STYLE_BLANC);
            self.car(2, PLATEAU_Y + n * CASE + 5, n as u8 + 1, &STYLE_BLANC);
        }
        self.tableau_bord();

        for &(num, b, aspect) in &e.bateaux {
            let dessin = NAVIRES[aspect_navire(aspect)][GENRES[num]][b.vertical as usize];
            self.pose_case(dessin, b.x as usize, b.y as usize);
        }
        for &(x, y, code) in &e.marques {
            self.pose_case(if code == CAR_EAU { ROND } else { FLAMME }, x, y);
        }
        if let Some(eclat) = e.eclat.filter(|_| e.options.tirs) {
            let suite: &[Image] = if eclat.touche { &EXPLO } else { &GERBE };
            if let Some(&image) = suite.get((e.trames - eclat.debut) / TRAMES_ECLAT) {
                self.pose(image, PLATEAU_X + eclat.x * CASE - 7, PLATEAU_Y + eclat.y * CASE - 7);
            }
        }
        if let Some((x, y)) = e.viseur {
            self.pose_case(VISEUR, x as usize, y as usize);
        }

        if fin {
            self.centre(LARGEUR / 2, 228, ligne(e, 0), &STYLE_BLANC);
        }
        self.centre(LARGEUR / 2, if fin { 239 } else { 234 }, ligne(e, 24), &STYLE_CYAN);
    }

    fn pose_case(&mut self, image: Image, x: usize, y: usize) {
        self.pose(image, PLATEAU_X + x * CASE, PLATEAU_Y + y * CASE);
    }

    fn tableau_bord(&mut self) {
        for (x, y, numero, style) in [
            (0, 0, t::LEGENDE_PA, &STYLE_BLANC),
            (0, 34, t::LEGENDE_CR, &STYLE_BLANC),
            (0, 68, t::LEGENDE_SM, &STYLE_BLANC),
            (0, 102, t::LEGENDE_TO, &STYLE_BLANC),
            (22, 145, t::LEGENDE_TOUCHE, &STYLE_OR),
            (22, 164, t::LEGENDE_EAU, &STYLE_CYAN),
            (4, 178, t::LEGENDE_STOP, &STYLE_BLEU),
            (4, 187, t::LEGENDE_REGLAGES, &STYLE_BLEU),
        ] {
            self.dit(PANNEAU_X + x, PANNEAU_Y + y, numero, style);
        }
        self.pose(FLAMME, PANNEAU_X - 2, PANNEAU_Y + 139);
        self.pose(ROND, PANNEAU_X - 2, PANNEAU_Y + 158);
        for (num, (x, y)) in PLACES_TABLEAU.into_iter().enumerate() {
            let coule = self.ecran.bateaux.iter().any(|b| b.0 == num && b.2 == Aspect::Coule);
            self.pose(TABLEAU[coule as usize][GENRES[num]], PANNEAU_X + x, PANNEAU_Y + y);
        }
    }
}

fn aspect_navire(aspect: Aspect) -> usize {
    match aspect {
        Aspect::Flot => 0,
        Aspect::Apercu => 1,
        Aspect::Refuse => 2,
        Aspect::Coule => 3,
    }
}

pub(crate) fn ligne(e: &Ecran, n: usize) -> &[u8] {
    &e.codes[n * 40..n * 40 + 40]
}

/// Enlève les espaces des deux bouts.
pub(crate) fn serre(codes: &[u8]) -> &[u8] {
    let debut = codes.iter().position(|&c| c != 32).unwrap_or(codes.len());
    let fin = codes.iter().rposition(|&c| c != 32).map_or(debut, |n| n + 1);
    &codes[debut..fin]
}

fn rvb(couleur: u16) -> u32 {
    let c = couleur as u32;
    ((c & 0xf00) << 8 | (c & 0xf0) << 4 | c & 0xf) * 0x11
}

/// Dessine l'écran et rend sa taille.
pub fn dessine(e: &Ecran, image: &mut Vec<u32>) -> (usize, usize) {
    let (decor, mut palette, fond, mer) = match e.page {
        Page::Titre | Page::Langue => (TITRE, PALETTE_TITRE, &CIEL, &MER_TITRE),
        Page::Plateau => (JEU, PALETTE_JEU, &ABYSSE, &MER_JEU),
        Page::Texte => (AIDE, PALETTE_JEU, &ABYSSE, &MER_JEU),
    };
    let points = images()[decor.debut..decor.debut + LARGEUR * HAUTEUR].to_vec();
    let mut toile = Toile { points, ecran: e };
    match e.page {
        Page::Titre | Page::Langue => toile.page_titre(),
        Page::Plateau => toile.page_plateau(),
        Page::Texte => toile.page_texte(),
    }

    // Couleurs animées toutes les 4 trames : mer, feu et viseur.
    let pas = e.trames / 4;
    for n in 0..4 {
        palette[8 + n] = mer[(if e.options.mer { pas } else { 0 } + 8 * n) % mer.len()];
    }
    if e.page == Page::Plateau {
        if pas % 2 == 1 && e.options.tirs {
            palette.swap(24, 25);
        }
        palette[21] = BATTEMENT[pas % 8];
    }
    let titre = matches!(e.page, Page::Titre | Page::Langue);
    image.clear();
    image.reserve(LARGEUR * HAUTEUR);
    for (y, ligne) in toile.points.chunks_exact(LARGEUR).enumerate() {
        palette[0] = fond[y];
        palette[28] = if titre { CHROME[y] } else { 0xccc };
        // Le reflet du navire ondule sous l'horizon.
        let retard = match y.checked_sub(HORIZON) {
            Some(n) if titre && e.options.mer && n < VAGUES => SINUS[(e.trames + 7 * n) % SINUS.len()],
            _ => 0,
        };
        let couleurs = palette.map(rvb);
        image.extend((0..LARGEUR).map(|x| if x < retard { couleurs[0] } else { couleurs[ligne[x - retard] as usize] }));
    }
    (LARGEUR, HAUTEUR)
}
