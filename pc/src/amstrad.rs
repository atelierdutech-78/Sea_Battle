//! Thème Amstrad : décors, bateaux et couleurs de la version CPC, avec la bordure de l'écran.
//!
//! Le jeu écrit toujours l'écran de caractères du C64. Ce module en reprend les textes,
//! et dessine le plateau d'après les bateaux et les tirs gardés dans `Ecran`.

use std::sync::OnceLock;

use crate::amiga::{decompresse, ligne, serre};
use crate::donnees_amstrad::*;
use crate::ecran::{Aspect, Ecran, Page, BLANC, CAR_BLOC, CAR_EAU, CYAN, HAUTEUR, JAUNE, LARGEUR, ROUGE_CLAIR};
use crate::langues::t;
use crate::police::code_ecran;

/// Coin de l'écran de 320 x 200 points dans l'image. Le reste est la bordure.
const X0: usize = 32;
const Y0: usize = 44;
/// Titre, sous-titre et message, dans la bordure.
const TITRE_Y: usize = Y0 - 32;
const SOUS_TITRE_Y: usize = Y0 - 16;
const MESSAGE_Y: usize = Y0 + 200;

const PLATEAU_X: usize = X0 + 16;
const PLATEAU_Y: usize = Y0 + 28;
const PANNEAU_X: usize = X0 + 192;
const PANNEAU_Y: usize = PLATEAU_Y;
const MENU_X: usize = X0 + 56;
const TRAMES_TIR: usize = 4; // par image d'un tir
const TRAMES_ECLAIR: usize = 8; // bordure rouge après un tir au but
const FLECHE: u8 = 62;

/// Encres : numéros de la palette du CPC.
const NOIR: u8 = 0;
const BLEU: u8 = 1;
const ROUGE_VIF: u8 = 6;
const TRAIT: u8 = 10;
const GRIS: u8 = 13;
const ORANGE: u8 = 15;
const CYAN_VIF: u8 = 20;
const JAUNE_VIF: u8 = 24;
const BLANC_VIF: u8 = 26;
/// Stylos animés du plateau et de la mer, à la suite des 27 encres.
const ANIMES: u8 = 32;

const VAGUES: [u8; 5] = [2, 11, 2, 1, 2];
const FLAMMES: [u8; 5] = [15, 24, 6, 24, 15];

/// Première image de chaque bateau couché, et ses cases. Un bateau debout est `CASE_V5 - CASE_H5` plus loin.
const NAVIRES: [(usize, usize); 5] = [(CASE_H5, 5), (CASE_H4, 4), (CASE_H3, 3), (CASE_H3, 3), (CASE_H2, 2)];
const PLACES_TABLEAU: [(usize, usize); 5] = [(4, 8), (4, 35), (4, 62), (60, 62), (4, 89)];

/// Un aspect change des stylos du bateau.
fn stylo_navire(stylo: u8, aspect: Aspect) -> u8 {
    match (aspect, stylo) {
        (Aspect::Apercu, 1) => 3,
        (Aspect::Apercu, 7) => 1,
        (Aspect::Apercu, 8) => 11,
        (Aspect::Refuse, 3) => 11,
        (Aspect::Refuse, 7) => 10,
        (Aspect::Refuse, 8) => 9,
        (Aspect::Coule, 1) => 11,
        (Aspect::Coule, 3) => 10,
        (Aspect::Coule, 7) => 9,
        (Aspect::Coule, 8) => 15,
        _ => stylo,
    }
}

/// Image du titre, puis cases : un stylo par point.
fn images() -> &'static [u8] {
    static IMAGES: OnceLock<Vec<u8>> = OnceLock::new();
    IMAGES.get_or_init(|| decompresse(COMPRESSE, TAILLE))
}

/// Encre d'un stylo du plateau ou de la mer du titre.
fn encre(stylo: u8, stylos: &[u8; 16]) -> u8 {
    match stylo {
        5 | 6 => ANIMES + stylo - 5,
        12 | 13 if stylos == &STYLOS_JEU => ANIMES + stylo - 10,
        _ => stylos[stylo as usize],
    }
}

/// Le CPC n'a pas de lettres accentuées.
fn sans_accent(code: u8) -> u8 {
    const LETTRES: [(char, char); 18] = [
        ('À', 'A'), ('Á', 'A'), ('Â', 'A'), ('Ã', 'A'), ('Ç', 'C'), ('È', 'E'), ('É', 'E'), ('Ê', 'E'), ('Í', 'I'),
        ('Î', 'I'), ('Ì', 'I'), ('Ñ', 'N'), ('Ò', 'O'), ('Ó', 'O'), ('Ô', 'O'), ('Õ', 'O'), ('Ù', 'U'), ('Ú', 'U'),
    ];
    let accents = crate::langues::ACCENTS.iter().find(|a| a.1 == code);
    accents.and_then(|a| LETTRES.iter().find(|l| l.0 == a.0)).map_or(code, |l| code_ecran(l.1))
}

fn codes(texte: &str) -> Vec<u8> {
    texte.chars().map(code_ecran).collect()
}

struct Toile<'a> {
    points: Vec<u8>, // encres
    ecran: &'a Ecran,
}

impl Toile<'_> {
    fn boite(&mut self, x: usize, y: usize, l: usize, h: usize, encre: u8) {
        for ligne in y..y + h {
            self.points[ligne * LARGEUR + x..][..l].fill(encre);
        }
    }

    fn car(&mut self, x: usize, y: usize, code: u8, encre: u8) {
        if code == CAR_BLOC {
            self.boite(x, y + 7, 8, 1, encre); // curseur de saisie
            return;
        }
        for (dy, octet) in self.ecran.police[sans_accent(code) as usize].into_iter().enumerate() {
            for dx in (0..8).filter(|dx| octet >> (7 - dx) & 1 == 1) {
                self.points[(y + dy) * LARGEUR + x + dx] = encre;
            }
        }
    }

    fn texte(&mut self, x: usize, y: usize, codes: &[u8], encre: u8) {
        for (n, &code) in codes.iter().enumerate() {
            self.car(x + 8 * n, y, code, encre);
        }
    }

    /// Texte centré, sans les espaces des bords.
    fn centre(&mut self, y: usize, codes: &[u8], encre: u8) {
        let codes = serre(codes);
        self.texte(LARGEUR / 2 - 4 * codes.len(), y, codes, encre);
    }

    /// Petite police du tableau de bord : 3 points de mode 0 par lettre.
    fn petit(&mut self, x: usize, y: usize, texte: &str, encre: u8) {
        for (n, c) in texte.bytes().enumerate() {
            let Some((_, dessin)) = PETITE.iter().find(|p| p.0 == c) else { continue };
            for (dy, bits) in dessin.iter().enumerate() {
                for dx in (0..3).filter(|dx| bits >> (2 - dx) & 1 == 1) {
                    self.boite(x + 8 * n + 2 * dx, y + dy, 2, 1, encre);
                }
            }
        }
    }

    /// Une case, sans ses points transparents.
    fn case(&mut self, numero: usize, x: usize, y: usize, aspect: Aspect) {
        let debut = 160 * TITRE_H + 128 * numero;
        for (n, &stylo) in images()[debut..debut + 128].iter().enumerate().filter(|(_, &s)| s != 0) {
            let encre = encre(stylo_navire(stylo, aspect), &STYLOS_JEU);
            self.boite(x + n % 8 * 2, y + n / 8, 2, 1, encre);
        }
    }

    fn navire(&mut self, num: usize, x: usize, y: usize, vertical: bool, aspect: Aspect) {
        let (premiere, cases) = NAVIRES[num];
        for n in 0..cases {
            if vertical {
                self.case(premiere + CASE_V5 - CASE_H5 + n, x, y + 16 * n, aspect);
            } else {
                self.case(premiere + n, x + 16 * n, y, aspect);
            }
        }
    }

    fn titre(&mut self, sous_titre: &[u8], encre: u8) {
        self.centre(TITRE_Y, &codes(self.ecran.dit(t::TITRE)), JAUNE_VIF);
        self.centre(SOUS_TITRE_Y, sous_titre, encre);
    }

    fn page_titre(&mut self) {
        let e = self.ecran;
        self.boite(X0, Y0, 320, 200, NOIR);
        for (n, &stylo) in images()[..160 * TITRE_H].iter().enumerate() {
            let (x, y) = (n % 160, n / 160);
            let encre = if stylo == 0 && y < HORIZON { CIEL[y] } else { encre(stylo, &STYLOS_TITRE) };
            self.boite(X0 + 2 * x, Y0 + y, 2, 1, encre);
        }
        // Une ligne du menu : flèche ou espace, puis texte. Les bateaux ont des codes à partir de 64.
        let entrees: Vec<(bool, &[u8])> = (12..24)
            .map(|n| serre(ligne(e, n)))
            .filter(|l| l.iter().any(|&c| c < 64 && c != 32))
            .map(|l| match l {
                [FLECHE, texte @ ..] => (true, serre(texte)),
                _ => (false, l),
            })
            .collect();
        let mut langue = e.langue;
        let mut haut = Y0 + MENU_Y;
        if e.page == Page::Langue {
            self.centre(haut, &codes(e.dit(t::LANGUE_TITRE)), JAUNE_VIF);
            haut += 12;
            langue = entrees.iter().position(|l| l.0).unwrap_or(langue); // le grand titre suit le menu
        }
        self.logo(langue);
        for (n, &(choisie, texte)) in entrees.iter().enumerate() {
            let (y, encre) = (haut + 9 * n, if choisie { JAUNE_VIF } else { BLANC_VIF });
            if choisie {
                self.car(MENU_X - 16, y, FLECHE, encre);
            }
            self.texte(MENU_X, y, texte, encre);
        }
        self.centre(Y0 + 192, ligne(e, 24), BLANC_VIF);
    }

    /// Deux mots, avec leur ombre. Un point du dessin fait 4 x 4 points.
    fn logo(&mut self, langue: usize) {
        for (n, mot) in LOGOS[langue].iter().enumerate() {
            let lettres = || mot.bytes().filter_map(|c| LETTRES.iter().find(|l| l.0 == c));
            let large = lettres().map(|l| l.1 + 1).sum::<usize>() - 1;
            for (decale, encre) in [(1, NOIR), (0, JAUNE_VIF)] {
                let mut x = X0 + 4 * ((80 - large) / 2 + decale);
                let y = Y0 + 4 + 26 * n + 2 * decale;
                for (_, l, rangees) in lettres() {
                    for (dy, bits) in rangees.iter().enumerate() {
                        for dx in (0..*l).filter(|dx| bits >> (7 - dx) & 1 == 1) {
                            self.boite(x + 4 * dx, y + 4 * dy, 4, 4, encre);
                        }
                    }
                    x += 4 * (l + 1);
                }
            }
        }
    }

    /// Aide, records et menus du réseau : les lignes du C64. Le nom de la page monte sous le titre.
    fn page_texte(&mut self) {
        let e = self.ecran;
        let est = |n: usize, numero: usize| serre(ligne(e, n)) == serre(&codes(e.dit(numero)));
        let (nom, ligne_nom) = if est(1, t::REC_TITRE) {
            (codes(e.dit(t::REC_TITRE)), 1)
        } else if est(2, t::RESEAU_TITRE) {
            (codes(e.dit(t::RESEAU_TITRE)), 2)
        } else if est(1, t::AIDE_CLAVIER) {
            (codes(e.dit(t::F1))[4..].to_vec(), 0) // « F1  AIDE »
        } else if est(9, t::DONNEZ) {
            (codes(e.dit(t::CREER)), 0)
        } else {
            (Vec::new(), 0)
        };
        self.titre(&nom, JAUNE_VIF);
        let lignes = e.codes[..960].chunks_exact(40).zip(e.couleurs.chunks_exact(40)).enumerate();
        let menu = e.codes[..960].contains(&FLECHE);
        for (n, (codes, couleurs)) in lignes.filter(|l| l.0 != ligne_nom || ligne_nom == 0) {
            let choisie = codes.contains(&FLECHE);
            // Un nom en cyan devant sa valeur : seul le nom montre le choix.
            let valeur = codes.iter().zip(couleurs).any(|(&c, &k)| c != 32 && k == CYAN);
            for (x, (&code, &couleur)) in codes.iter().zip(couleurs).enumerate() {
                let encre = match couleur {
                    BLANC if choisie && !valeur => JAUNE_VIF,
                    CYAN if choisie => JAUNE_VIF,
                    CYAN if menu => BLANC_VIF,
                    BLANC => BLANC_VIF,
                    JAUNE => JAUNE_VIF,
                    ROUGE_CLAIR => ORANGE,
                    _ => CYAN_VIF,
                };
                self.car(X0 + 8 * x, Y0 + 8 * n, code, encre);
            }
        }
        self.centre(MESSAGE_Y, ligne(e, 24), BLANC_VIF);
    }

    fn page_plateau(&mut self) {
        let e = self.ecran;
        let fin = !serre(&e.resultat).is_empty();
        self.titre(if fin { &e.resultat } else { ligne(e, 1) }, BLANC_VIF);
        if fin {
            self.texte(PLATEAU_X, Y0 + 18, serre(ligne(e, 0)), JAUNE_VIF); // nom de la flotte
        }
        for n in 0..10 {
            let nombre = codes(&(n + 1).to_string());
            if !fin {
                self.texte(PLATEAU_X + 16 * n + 8 - 4 * nombre.len(), Y0 + 18, &nombre, BLANC_VIF);
            }
            self.petit(X0 + 4, PLATEAU_Y + 16 * n + 4, &char::from(b'A' + n as u8).to_string(), BLANC_VIF);
        }
        for n in 0..100 {
            self.case_plateau(CASE_MER, n % 10, n / 10);
        }
        self.boite(PLATEAU_X + 160, PLATEAU_Y, 2, 161, TRAIT);
        self.boite(PLATEAU_X, PLATEAU_Y + 160, 160, 1, TRAIT);
        self.tableau_bord();

        for &(num, b, aspect) in &e.bateaux {
            self.navire(num, PLATEAU_X + 16 * b.x as usize, PLATEAU_Y + 16 * b.y as usize, b.vertical, aspect);
        }
        let tir = e.eclat.filter(|_| e.options.tirs).and_then(|c| {
            let (premiere, nombre) = if c.touche { (CASE_EXPLOSION, NB_EXPLOSION) } else { (CASE_GERBE, NB_GERBE) };
            let image = (e.trames - c.debut) / TRAMES_TIR;
            (image < nombre).then_some((premiere + image, c.x, c.y))
        });
        for &(x, y, code) in &e.marques {
            // L'animation remplace la marque de sa case.
            if tir.is_none_or(|t| (t.1, t.2) != (x, y)) {
                self.case_plateau(if code == CAR_EAU { CASE_RATE } else { CASE_FLAMME }, x, y);
            }
        }
        if let Some((image, x, y)) = tir {
            self.case_plateau(image, x, y);
        }
        if let Some((x, y)) = e.viseur {
            self.case_plateau(CASE_VISEUR, x as usize, y as usize);
        }
        self.centre(MESSAGE_Y, ligne(e, 24), BLANC_VIF);
    }

    fn case_plateau(&mut self, numero: usize, x: usize, y: usize) {
        self.case(numero, PLATEAU_X + 16 * x, PLATEAU_Y + 16 * y, Aspect::Flot);
    }

    fn tableau_bord(&mut self) {
        for (x, y, encre, numero) in [
            (0, 0, BLANC_VIF, t::LEGENDE_PA),
            (0, 27, BLANC_VIF, t::LEGENDE_CR),
            (0, 54, BLANC_VIF, t::LEGENDE_SM),
            (0, 81, BLANC_VIF, t::LEGENDE_TO),
            (24, 113, JAUNE_VIF, t::LEGENDE_TOUCHE),
            (24, 130, CYAN_VIF, t::LEGENDE_EAU),
            (0, 143, GRIS, t::LEGENDE_STOP),
            (0, 152, GRIS, t::LEGENDE_REGLAGES),
        ] {
            self.petit(PANNEAU_X + x, PANNEAU_Y + y, self.ecran.dit(numero), encre);
        }
        self.case(CASE_FLAMME, PANNEAU_X, PANNEAU_Y + 108, Aspect::Flot);
        self.case(CASE_RATE, PANNEAU_X, PANNEAU_Y + 126, Aspect::Flot);
        for (num, (x, y)) in PLACES_TABLEAU.into_iter().enumerate() {
            let coule = self.ecran.bateaux.iter().any(|b| b.0 == num && b.2 == Aspect::Coule);
            let aspect = if coule { Aspect::Coule } else { Aspect::Flot };
            self.navire(num, PANNEAU_X + x, PANNEAU_Y + y, false, aspect);
        }
    }
}

/// Couleur 0RVB d'une encre : chaque composante vaut 0, 1/2 ou 1.
fn rvb(encre: u8) -> u32 {
    let niveau = |n: u8| [0, 128, 255][n as usize % 3];
    niveau(encre / 3) << 16 | niveau(encre / 9) << 8 | niveau(encre)
}

/// Encre de la bordure : rouge un court moment après un tir au but. Sur CPC, elle clignote.
fn bordure(e: &Ecran) -> u8 {
    let eclair = |c: &crate::ecran::Eclat| c.touche && e.options.tirs && e.trames - c.debut < TRAMES_ECLAIR;
    if e.page == Page::Plateau && e.eclat.as_ref().is_some_and(eclair) {
        ROUGE_VIF
    } else {
        BLEU
    }
}

/// Couleur des marges de la fenêtre.
pub fn fond(e: &Ecran) -> u32 {
    rvb(bordure(e))
}

/// Dessine l'écran et rend sa taille.
pub fn dessine(e: &Ecran, image: &mut Vec<u32>) -> (usize, usize) {
    let mut toile = Toile { points: vec![bordure(e); LARGEUR * HAUTEUR], ecran: e };
    if e.page == Page::Plateau {
        toile.boite(X0, Y0 + 16, 320, 176, BLEU);
    }
    match e.page {
        Page::Titre | Page::Langue => toile.page_titre(),
        Page::Plateau => toile.page_plateau(),
        Page::Texte => toile.page_texte(),
    }

    let mut couleurs = [0; ANIMES as usize + 4];
    (0..27).for_each(|n| couleurs[n as usize] = rvb(n));
    let vague = e.trames / 16 % 4;
    let flamme = e.trames / 4 % 4;
    let mer = if e.options.mer { [VAGUES[vague], VAGUES[vague + 1]] } else { [STYLOS_JEU[5], STYLOS_JEU[6]] };
    let feu = if e.options.tirs { [FLAMMES[flamme], FLAMMES[flamme + 1]] } else { [STYLOS_JEU[12], STYLOS_JEU[13]] };
    for (n, encre) in mer.into_iter().chain(feu).enumerate() {
        couleurs[ANIMES as usize + n] = rvb(encre);
    }
    image.clear();
    image.extend(toile.points.iter().map(|&p| couleurs[p as usize]));
    (LARGEUR, HAUTEUR)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn couleurs_du_cpc() {
        assert_eq!([0, 1, 6, 11, 13, 24, 26].map(rvb), [0, 0x80, 0xff0000, 0x80ff, 0x808080, 0xffff00, 0xffffff]);
    }

    /// Le tableau de bord tient dans l'écran, et sa petite police a toutes les lettres, dans chaque langue.
    #[test]
    fn textes_du_tableau_de_bord() {
        for textes in crate::langues::TEXTES {
            for (numero, x) in [
                (t::LEGENDE_PA, 0), (t::LEGENDE_CR, 0), (t::LEGENDE_SM, 0), (t::LEGENDE_TO, 0), (t::LEGENDE_TOUCHE, 24),
                (t::LEGENDE_EAU, 24), (t::LEGENDE_STOP, 0), (t::LEGENDE_REGLAGES, 0),
            ] {
                let texte = textes[numero].trim_end();
                assert!(PANNEAU_X + x + 8 * texte.len() <= X0 + 320, "{texte} est trop long");
                assert!(texte.bytes().all(|c| PETITE.iter().any(|p| p.0 == c)), "{texte} : lettre absente");
            }
        }
    }
}
