//! Écran texte du C64 : 40 x 25 caractères, bords ouverts et viseur.

use crate::donnees::{COULEURS, ECRAN};
use crate::langues::{t, LANGUE_DEPART, LETTRES, TEXTES};
use crate::police::{code_ecran, police};
use crate::regles::{Bateau, TAILLES};

pub const LARGEUR: usize = 384;
pub const HAUTEUR: usize = 272;
/// Coin de la zone de texte dans l'image, bords compris.
const TEXTE_X: usize = 32;
const TEXTE_Y: usize = 35;
/// Textes montrés dans les bords : 24 caractères par ligne.
const BORD_COLS: usize = 24;
const BORD_X: usize = 96;

pub const BLANC: u8 = 1;
pub const CYAN: u8 = 3;
pub const BLEU: u8 = 6;
pub const JAUNE: u8 = 7;
pub const ROUGE_CLAIR: u8 = 10;
pub const BLEU_CLAIR: u8 = 14;
pub const GRIS_CLAIR: u8 = 15;

pub const CAR_TOUCHE: u8 = 106;
pub const CAR_EAU: u8 = 111;
const CAR_BLOC: u8 = 160;
const LIGNE_MESSAGE: usize = 24 * 40;

/// Formes des bateaux : horizontal, puis vertical.
const FORMES: [[&[u8]; 2]; 5] = [
    [&[71, 72, 72, 76, 72, 72, 72, 72, 70], &[94, 96, 96, 99, 96, 96, 96, 96, 92]],
    [&[66, 68, 68, 69, 67, 68, 70], &[82, 86, 86, 89, 84, 86, 92]],
    [&[77, 78, 79, 78, 80], &[100, 101, 103, 101, 104]],
    [&[77, 78, 79, 78, 80], &[100, 101, 103, 101, 104]],
    [&[66, 69, 70], &[82, 89, 92]],
];

/// Viseur : 24 x 21 points.
const VISEUR: [u32; 21] = {
    let mut v = [0; 21];
    v[3] = 0x07c3e0;
    v[4] = 0x07c3e0;
    v[5] = 0x060060;
    v[6] = 0x060060;
    v[7] = 0x060060;
    v[12] = 0x060060;
    v[13] = 0x060060;
    v[14] = 0x060060;
    v[15] = 0x07c3e0;
    v[16] = 0x07c3e0;
    v
};

/// Couleurs du C64 utilisées par le jeu, au format 0RVB.
fn rvb(couleur: u8) -> u32 {
    match couleur {
        BLANC => 0xffffff,
        CYAN => 0x7ef3d6,
        BLEU => 0x2c3dec,
        JAUNE => 0xffff46,
        ROUGE_CLAIR => 0xee7b95,
        BLEU_CLAIR => 0x7385ff,
        GRIS_CLAIR => 0xcdcdcd,
        _ => 0,
    }
}

pub struct Ecran {
    /// Langue des textes : place dans TEXTES.
    pub langue: usize,
    pub codes: [u8; 1000],
    pub couleurs: [u8; 1000],
    /// Case montrée par le viseur.
    pub viseur: Option<(u8, u8)>,
    /// Montre le titre dans le bord haut.
    pub titre: bool,
    /// Résultat montré dans le bord haut, sous le titre.
    resultat: [u8; BORD_COLS],
    police: [[u8; 8]; 256],
}

impl Default for Ecran {
    fn default() -> Self {
        Self::new()
    }
}

impl Ecran {
    pub fn new() -> Self {
        let mut e = Ecran {
            langue: LANGUE_DEPART,
            codes: [32; 1000],
            couleurs: [BLEU; 1000],
            viseur: None,
            titre: false,
            resultat: [32; BORD_COLS],
            police: police(),
        };
        e.vide();
        e
    }

    pub fn vide(&mut self) {
        self.codes = [32; 1000];
        self.couleurs = [JAUNE; 1000];
        self.couleurs[LIGNE_MESSAGE..].fill(BLEU);
        self.titre = true;
        self.montre_resultat();
    }

    /// Plateau vide et légende.
    pub fn plateau(&mut self) {
        self.vide();
        self.codes = ECRAN;
        self.couleurs = COULEURS;
        for (ligne, colonne, couleur, numero) in [
            (3, 25, BLANC, t::LEGENDE_PA),
            (7, 25, BLANC, t::LEGENDE_CR),
            (11, 25, BLANC, t::LEGENDE_SM),
            (15, 25, BLANC, t::LEGENDE_TO),
            (19, 27, BLANC, t::LEGENDE_EAU),
            (21, 27, BLANC, t::LEGENDE_TOUCHE),
            (23, 25, CYAN, t::LEGENDE_STOP),
        ] {
            self.ecrit(ligne, colonne, couleur, numero);
        }
    }

    /// Redessine le cadre vide : 21 lignes de 21 caractères.
    pub fn efface_plateau(&mut self) {
        for ligne in 3..24 {
            let zone = ligne * 40 + 2..ligne * 40 + 23;
            self.codes[zone.clone()].copy_from_slice(&ECRAN[zone.clone()]);
            self.couleurs[zone].fill(BLEU_CLAIR);
        }
    }

    pub fn grand_titre(&mut self) {
        for (n, lettres) in LETTRES[self.langue].iter().enumerate() {
            let debut = (2 + n + n / 3) * 40 + 8;
            self.codes[debut..debut + 24].copy_from_slice(lettres);
        }
    }

    /// Les quatre bateaux du titre. `y` : ligne du plateau.
    pub fn bateaux_titre(&mut self, y: u8) {
        for (num, x) in [(0, 0), (1, 6), (2, 11), (4, 15)] {
            self.bateau(num, Bateau { x, y, vertical: false }, GRIS_CLAIR);
        }
    }

    /// Texte de ce numéro (module `langues::t`) dans la langue en cours.
    pub fn dit(&self, numero: usize) -> &'static str {
        TEXTES[self.langue][numero]
    }

    pub fn ecrit(&mut self, ligne: usize, colonne: usize, couleur: u8, numero: usize) -> usize {
        self.texte(ligne, colonne, couleur, self.dit(numero))
    }

    /// Écrit un texte et rend la colonne qui suit.
    pub fn texte(&mut self, ligne: usize, colonne: usize, couleur: u8, texte: &str) -> usize {
        let mut place = ligne * 40 + colonne;
        for c in texte.chars() {
            self.codes[place] = code_ecran(c);
            self.couleurs[place] = couleur;
            place += 1;
        }
        place - ligne * 40
    }

    /// Écrit un champ, avec un curseur pendant la saisie.
    pub fn champ(&mut self, ligne: usize, colonne: usize, texte: &str, curseur: bool) {
        let fin = ligne * 40 + self.texte(ligne, colonne, BLANC, texte);
        self.codes[fin] = if curseur { CAR_BLOC } else { 32 };
        self.codes[fin + 1] = 32;
        self.couleurs[fin..fin + 2].fill(BLANC);
    }

    /// Le message est écrit en ligne 24, en bleu sur bleu, puis montré dans le bord bas.
    pub fn message(&mut self, texte: &str) {
        self.codes[LIGNE_MESSAGE..].fill(32);
        for (n, c) in texte.chars().take(40).enumerate() {
            self.codes[LIGNE_MESSAGE + n] = code_ecran(c);
        }
    }

    pub fn bateau(&mut self, num: usize, b: Bateau, couleur: u8) {
        let (x, y) = (b.x as usize, b.y as usize);
        let pas = if b.vertical { 40 } else { 1 };
        let forme = FORMES[num][b.vertical as usize];
        debug_assert_eq!(forme.len(), 2 * TAILLES[num] as usize - 1);
        for (n, code) in forme.iter().enumerate() {
            let place = (4 + 2 * y) * 40 + 3 + 2 * x + n * pas;
            self.codes[place] = *code;
            self.couleurs[place] = couleur;
        }
    }

    pub fn marque(&mut self, x: usize, y: usize, code: u8, couleur: u8) {
        let place = (4 + 2 * y) * 40 + 3 + 2 * x;
        self.codes[place] = code;
        self.couleurs[place] = couleur;
    }

    /// Copie les colonnes 8 à 31 de la ligne 1 dans le bord haut.
    pub fn montre_resultat(&mut self) {
        self.resultat.copy_from_slice(&self.codes[48..48 + BORD_COLS]);
    }

    /// Texte d'une ligne, pour les tests.
    pub fn lit_ligne(&self, ligne: usize) -> String {
        let codes = &self.codes[ligne * 40..ligne * 40 + 40];
        let texte: String = codes.iter().map(|&c| if (1..27).contains(&c) { c + 64 } else { c } as char).collect();
        texte.trim_end().to_string()
    }

    /// Coupe le message en deux lignes de 24 caractères au plus :
    /// après « ! » ou deux espaces si possible, sinon au dernier espace.
    fn coupe_message(&self) -> (&[u8], &[u8]) {
        let ligne = &self.codes[LIGNE_MESSAGE..];
        let total = ligne.iter().rposition(|&c| c != 32).map_or(0, |n| n + 1);
        if total <= BORD_COLS {
            return (&ligne[..total], &[]);
        }
        let min = (total - BORD_COLS - 1).max(9);
        let coupe = (min..=BORD_COLS)
            .rev()
            .find(|&n| ligne[n] == 32 && matches!(ligne[n - 1], 32 | 33))
            .or_else(|| (1..=BORD_COLS).rev().find(|&n| ligne[n] == 32))
            .unwrap_or(BORD_COLS);
        let debut = (coupe..total).find(|&n| ligne[n] != 32).unwrap_or(total);
        let fin = ligne[..coupe].iter().rposition(|&c| c != 32).map_or(0, |n| n + 1);
        (&ligne[..fin], &ligne[debut..total.min(debut + BORD_COLS)])
    }

    /// Dessine l'écran complet : LARGEUR x HAUTEUR points.
    pub fn dessine(&self, image: &mut [u32]) {
        image.fill(rvb(BLEU));
        for (n, (&code, &couleur)) in self.codes.iter().zip(&self.couleurs).enumerate() {
            self.car(image, TEXTE_X + n % 40 * 8, TEXTE_Y + n / 40 * 8, code, couleur);
        }
        if self.titre {
            let titre: Vec<u8> = self.dit(t::TITRE).chars().map(code_ecran).collect();
            self.ligne_bord(image, 7, &titre, JAUNE);
            self.ligne_bord(image, 20, &self.resultat, JAUNE);
        }
        let (haut, bas) = self.coupe_message();
        self.ligne_bord(image, 240, haut, CYAN);
        self.ligne_bord(image, 251, bas, CYAN);
        if let Some((x, y)) = self.viseur {
            let (gauche, haut) = (48 + 16 * x as usize, 61 + 16 * y as usize);
            for (dy, bits) in VISEUR.iter().enumerate() {
                for dx in (0..24).filter(|dx| bits >> (23 - dx) & 1 == 1) {
                    image[(haut + dy) * LARGEUR + gauche + dx] = rvb(BLANC);
                }
            }
        }
    }

    /// Texte centré sur 24 colonnes dans un bord.
    fn ligne_bord(&self, image: &mut [u32], y: usize, codes: &[u8], couleur: u8) {
        let marge = (BORD_COLS - codes.len()) / 2;
        for (n, &code) in codes.iter().enumerate() {
            self.car(image, BORD_X + (marge + n) * 8, y, code, couleur);
        }
    }

    fn car(&self, image: &mut [u32], x: usize, y: usize, code: u8, couleur: u8) {
        for (dy, octet) in self.police[code as usize].iter().enumerate() {
            for dx in (0..8).filter(|dx| octet >> (7 - dx) & 1 == 1) {
                image[(y + dy) * LARGEUR + x + dx] = rvb(couleur);
            }
        }
    }
}
