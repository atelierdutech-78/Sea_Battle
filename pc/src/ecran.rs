//! Écran texte du C64 : 40 x 25 caractères, bords ouverts et viseur.

use crate::donnees::{COULEURS, ECRAN};
use crate::langues::{t, LANGUE_DEPART, LETTRES, TEXTES};
use crate::police::{code_ecran, police};
use crate::reglages::Options;
use crate::regles::{Bateau, TAILLES};
use crate::theme::Theme;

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
pub(crate) const CAR_BLOC: u8 = 160;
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

/// Genre d'écran. Le thème C64 lit seulement les caractères ; un autre thème choisit son décor ici.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Page {
    Texte,
    Titre,
    Langue,
    Plateau,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Aspect {
    Flot,
    Coule,
    /// Bateau à placer, sur des cases libres.
    Apercu,
    /// Bateau à placer, sur une case occupée.
    Refuse,
}

impl Aspect {
    fn couleur(self) -> u8 {
        match self {
            Aspect::Flot => GRIS_CLAIR,
            Aspect::Coule | Aspect::Apercu => JAUNE,
            Aspect::Refuse => ROUGE_CLAIR,
        }
    }
}

/// Tir à animer. Le thème C64 ne le montre pas.
#[derive(Clone, Copy)]
pub struct Eclat {
    pub x: usize,
    pub y: usize,
    pub touche: bool,
    pub debut: usize,
}

#[derive(Clone)]
pub struct Ecran {
    pub theme: Theme,
    pub options: Options,
    pub page: Page,
    /// Trames depuis le départ, pour les animations.
    pub trames: usize,
    /// Contenu du plateau.
    pub bateaux: Vec<(usize, Bateau, Aspect)>,
    pub marques: Vec<(usize, usize, u8)>,
    pub eclat: Option<Eclat>,
    /// Langue des textes : place dans TEXTES.
    pub langue: usize,
    pub codes: [u8; 1000],
    pub couleurs: [u8; 1000],
    /// Case montrée par le viseur.
    pub viseur: Option<(u8, u8)>,
    /// Montre le titre dans le bord haut.
    pub titre: bool,
    /// Résultat montré dans le bord haut, sous le titre.
    pub(crate) resultat: [u8; BORD_COLS],
    pub(crate) police: [[u8; 8]; 256],
}

impl Default for Ecran {
    fn default() -> Self {
        Self::new()
    }
}

impl Ecran {
    pub fn new() -> Self {
        let mut e = Ecran {
            theme: Theme::C64,
            options: Options::default(),
            page: Page::Texte,
            trames: 0,
            bateaux: Vec::new(),
            marques: Vec::new(),
            eclat: None,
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
        self.page = Page::Texte;
        self.oublie_plateau();
        self.montre_resultat();
    }

    /// Plateau vide et légende.
    pub fn plateau(&mut self) {
        self.vide();
        self.page = Page::Plateau;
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
        self.oublie_plateau();
        for ligne in 3..24 {
            let zone = ligne * 40 + 2..ligne * 40 + 23;
            self.codes[zone.clone()].copy_from_slice(&ECRAN[zone.clone()]);
            self.couleurs[zone].fill(BLEU_CLAIR);
        }
    }

    fn oublie_plateau(&mut self) {
        self.bateaux.clear();
        self.marques.clear();
        self.eclat = None;
    }

    /// Anime un tir sur cette case.
    pub fn eclate(&mut self, x: usize, y: usize, touche: bool) {
        self.eclat = Some(Eclat { x, y, touche, debut: self.trames });
    }

    pub fn grand_titre(&mut self) {
        self.page = Page::Titre;
        for (n, lettres) in LETTRES[self.langue].iter().enumerate() {
            let debut = (2 + n + n / 3) * 40 + 8;
            self.codes[debut..debut + 24].copy_from_slice(lettres);
        }
    }

    /// Les quatre bateaux du titre. `y` : ligne du plateau.
    pub fn bateaux_titre(&mut self, y: u8) {
        for (num, x) in [(0, 0), (1, 6), (2, 11), (4, 15)] {
            self.bateau(num, Bateau { x, y, vertical: false }, Aspect::Flot);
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

    /// Écrit un champ, avec un curseur pendant la saisie. Après 24 caractères, il continue sur la ligne du dessous.
    pub fn champ(&mut self, ligne: usize, colonne: usize, texte: &str, curseur: bool) {
        const CHAMP_LIGNE: usize = 24;
        let fin = [if curseur { CAR_BLOC } else { 32 }, 32];
        for (n, code) in texte.chars().map(code_ecran).chain(fin).take(2 * CHAMP_LIGNE).enumerate() {
            let place = (ligne + n / CHAMP_LIGNE) * 40 + colonne + n % CHAMP_LIGNE;
            self.codes[place] = code;
            self.couleurs[place] = BLANC;
        }
    }

    /// Le message est écrit en ligne 24, en bleu sur bleu, puis montré dans le bord bas.
    pub fn message(&mut self, texte: &str) {
        self.codes[LIGNE_MESSAGE..].fill(32);
        for (n, c) in texte.chars().take(40).enumerate() {
            self.codes[LIGNE_MESSAGE + n] = code_ecran(c);
        }
    }

    pub fn bateau(&mut self, num: usize, b: Bateau, aspect: Aspect) {
        self.bateaux.push((num, b, aspect));
        let (x, y) = (b.x as usize, b.y as usize);
        let pas = if b.vertical { 40 } else { 1 };
        let forme = FORMES[num][b.vertical as usize];
        debug_assert_eq!(forme.len(), 2 * TAILLES[num] as usize - 1);
        for (n, code) in forme.iter().enumerate() {
            let place = (4 + 2 * y) * 40 + 3 + 2 * x + n * pas;
            self.codes[place] = *code;
            self.couleurs[place] = aspect.couleur();
        }
    }

    pub fn marque(&mut self, x: usize, y: usize, code: u8, couleur: u8) {
        self.marques.push((x, y, code));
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

    /// Couleur des marges de la fenêtre.
    pub fn fond(&self) -> u32 {
        match self.theme {
            Theme::C64 => rvb(BLEU),
            Theme::Amiga => 0,
            Theme::Amstrad => crate::amstrad::fond(self),
        }
    }

    /// Dessine l'écran complet avec le thème en cours. Rend sa taille en points.
    pub fn dessine(&self, image: &mut Vec<u32>) -> (usize, usize) {
        match self.theme {
            Theme::C64 => self.dessine_c64(image),
            Theme::Amiga => crate::amiga::dessine(self, image),
            Theme::Amstrad => crate::amstrad::dessine(self, image),
        }
    }

    fn dessine_c64(&self, image: &mut Vec<u32>) -> (usize, usize) {
        image.clear();
        image.resize(LARGEUR * HAUTEUR, rvb(BLEU));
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
        (LARGEUR, HAUTEUR)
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
