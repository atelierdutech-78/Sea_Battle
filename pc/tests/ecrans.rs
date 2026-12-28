//! Compare les écrans avec ceux de la version C64, capturés dans VICE par
//! outils/capture_c64.py. Les mêmes touches doivent donner le même écran.
//!
//! BN_CAPTURES=dossier écrit aussi les images, au format PPM.

use std::collections::VecDeque;
use std::fmt::Write;
use std::path::Path;

use bataille_navale::donnees::{CARACTERES, COULEURS, ECRAN};
use bataille_navale::ecran::{Ecran, HAUTEUR, LARGEUR};
use bataille_navale::jeu::{Jeu, Machine};
use bataille_navale::langues::{t, LANGUE_DEPART, TEXTES};
use bataille_navale::police::code_ecran;
use bataille_navale::regles::Bateau;
use bataille_navale::saisie::{BAS, EFFACE, HAUT, RETURN, STOP};
use bataille_navale::sid::Sid;

/// Frappe une touche toutes les 8 trames, et attend 90 trames après RETURN.
struct Scenario {
    touches: VecDeque<u8>,
    prete: Option<u8>,
    attente: usize,
}

impl Machine for Scenario {
    fn trame(&mut self, _: &Ecran) -> bool {
        if self.attente > 0 {
            self.attente -= 1;
            return true;
        }
        self.prete = self.touches.pop_front();
        self.attente = match self.prete {
            Some(RETURN) => 98,
            Some(_) => 8,
            None => return false,
        };
        true
    }

    fn touche(&mut self) -> Option<u8> {
        self.prete.take()
    }

    fn vide_touches(&mut self) {
        self.prete = None;
    }

    fn joystick(&mut self) -> u8 {
        0
    }

    fn sid(&mut self, _: &mut dyn FnMut(&mut Sid)) {}
}

fn hexa(texte: &str) -> Vec<u8> {
    (0..texte.len() / 2).map(|n| u8::from_str_radix(&texte[2 * n..2 * n + 2], 16).unwrap()).collect()
}

fn image(ecran: &Ecran, chemin: &Path) {
    let mut points = vec![0; LARGEUR * HAUTEUR];
    ecran.dessine(&mut points);
    let mut ppm = format!("P6 {LARGEUR} {HAUTEUR} 255\n").into_bytes();
    ppm.extend(points.iter().flat_map(|p| p.to_be_bytes()[1..].to_vec()));
    std::fs::write(chemin, ppm).unwrap();
}

/// Textes changés exprès : la touche STOP est Échap, le joystick est une manette.
fn adapte(codes: &mut [u8], couleurs: &mut [u8], langue: usize, aide: bool) {
    let echap = if langue == LANGUE_DEPART { "ECHAP" } else { "ESC" };
    let stop: Vec<u8> = "STOP=".chars().map(code_ecran).collect();
    while let Some(n) = codes.windows(5).position(|f| f == stop) {
        // La ligne garde 40 caractères, et le texte sa couleur.
        let fin = n / 40 * 40 + 40;
        let suite: Vec<u8> = echap.chars().map(code_ecran).chain(codes[n + 4..fin].iter().copied()).collect();
        codes[n..fin].fill(32);
        let long = suite.len().min(fin - n);
        codes[n..n + long].copy_from_slice(&suite[..long]);
        if n < 960 {
            couleurs[n..n + 12].fill(3);
        }
    }
    // Page d'aide : la colonne des commandes change.
    for (ligne, texte, couleur) in [
        (9, t::AIDE_STOP, 3),
        (13, t::AIDE_JOYSTICK, 7),
        (16, t::AIDE_FEU, 3),
        (17, t::AIDE_FEU_DIR, 3),
    ] {
        if aide {
            let (debut, long) = (ligne * 40 + 2, 18);
            codes[debut..debut + long].fill(32);
            for (n, c) in TEXTES[langue][texte].chars().enumerate() {
                codes[debut + n] = code_ecran(c);
                couleurs[debut + n] = couleur;
            }
        }
    }
}

#[test]
fn memes_ecrans_que_le_c64() {
    let dossier = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/ecrans_c64");
    let captures = std::env::var_os("BN_CAPTURES");
    let b = |x, y, vertical| Bateau { x, y, vertical };
    let (mut essais, mut erreurs) = (0, String::new());
    for fichier in std::fs::read_dir(dossier).unwrap() {
        let chemin = fichier.unwrap().path();
        let nom = chemin.file_stem().unwrap().to_str().unwrap().to_string();
        let langue = ["en_", "fr_", "es_", "pt_", "it_"].iter().position(|l| nom.starts_with(l)).unwrap_or(LANGUE_DEPART);
        let texte = std::fs::read_to_string(&chemin).unwrap();
        let lignes: Vec<&str> = texte.lines().collect();
        let touches = hexa(&lignes[0].replace("touches ", "").replace(' ', ""));
        let mut codes = hexa(&lignes[2..27].concat());
        let mut couleurs = lignes[27..52].concat().chars().map(|c| c.to_digit(16).unwrap() as u8).collect::<Vec<_>>();
        adapte(&mut codes, &mut couleurs, langue, nom.ends_with("aide"));
        let v: Vec<usize> = lignes[1].split(' ').skip(1).map(|n| n.parse().unwrap()).collect();
        let viseur = (v[0] == 1).then(|| (((v[1] - 40) / 16) as u8, ((v[2] - 76) / 16) as u8));

        let mut jeu = Jeu::new(Scenario { touches: touches.into(), prete: None, attente: 30 });
        // Même flotte adverse que outils/verifie_tir.py.
        jeu.essai.flotte_ordi =
            Some(vec![b(0, 0, false), b(9, 0, true), b(2, 5, false), b(5, 6, true), b(0, 9, false)]);
        jeu.essai.ordi_passe = true;
        jeu.lance();

        if let Some(d) = &captures {
            image(&jeu.ecran, &Path::new(d).join(format!("{nom}.ppm")));
        }
        for n in 0..1000 {
            let (vu, coul) = (jeu.ecran.codes[n], jeu.ecran.couleurs[n]);
            // Un espace n'a pas de couleur visible.
            if vu != codes[n] || (vu != 32 && coul != couleurs[n]) {
                let place = (n / 40, n % 40);
                writeln!(erreurs, "{nom} {place:?} : {vu} {coul}, C64 {} {}", codes[n], couleurs[n]).unwrap();
            }
        }
        if jeu.ecran.viseur != viseur {
            writeln!(erreurs, "{nom} : viseur {:?}, C64 {viseur:?}", jeu.ecran.viseur).unwrap();
        }
        essais += 1;
    }
    assert!(erreurs.is_empty(), "{erreurs}");
    assert_eq!(essais, 77);
}

/// Le menu du titre change la langue. Le nom de départ est traduit, un nom tapé reste le même.
#[test]
fn change_de_langue_depuis_le_titre() {
    let joue = |touches: &[u8]| {
        let mut jeu = Jeu::new(Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 });
        jeu.lance();
        (jeu.ecran.lit_ligne(2).trim().to_string(), jeu.ecran.lit_ligne(12).trim().to_string())
    };
    let attendu = |a: &str, b: &str| (a.to_string(), b.to_string());
    let espagnol = [RETURN, BAS, BAS, RETURN, BAS, RETURN, BAS, RETURN];
    assert_eq!(joue(&espagnol), attendu("DOS JUGADORES EN RED", "NICK: JUGADOR"));

    let mut portugais = vec![RETURN, BAS, RETURN, BAS, BAS, BAS, RETURN];
    portugais.extend([EFFACE; 7]);
    portugais.extend(b"NICO");
    portugais.extend([RETURN, STOP, BAS, BAS, RETURN, BAS, BAS, RETURN]);
    portugais.extend([BAS, BAS, RETURN, HAUT, STOP]); // STOP garde la langue en cours
    portugais.extend([BAS, RETURN]);
    assert_eq!(joue(&portugais), attendu("DOIS JOGADORES EM REDE", "NOME: NICO"));
}

/// src/donnees.rs doit suivre les données de la version C64.
#[test]
fn memes_donnees_que_le_c64() {
    let chemin = Path::new(env!("CARGO_MANIFEST_DIR")).join("../C64/jeu/donnees_ecran.asm");
    let asm = std::fs::read_to_string(chemin).unwrap();
    let octets: Vec<u8> = asm
        .lines()
        .filter_map(|l| l.trim().strip_prefix("!byte "))
        .flat_map(|l| l.split(';').next().unwrap().split(','))
        .map(|v| v.trim().parse().unwrap())
        .collect();
    let mut ici: Vec<u8> = CARACTERES.iter().map(|c| c.0).collect();
    ici.extend(CARACTERES.iter().flat_map(|c| c.1));
    ici.extend(ECRAN);
    ici.extend(COULEURS);
    assert_eq!(octets, ici);
}
