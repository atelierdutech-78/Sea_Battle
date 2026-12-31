//! Compare les écrans avec ceux de la version C64, capturés dans VICE par
//! outils/capture_c64.py. Les mêmes touches doivent donner le même écran.
//!
//! BN_CAPTURES=dossier écrit aussi les images, au format PPM.

use std::collections::VecDeque;
use std::fmt::Write;
use std::path::{Path, PathBuf};

use bataille_navale::donnees::{CARACTERES, COULEURS, ECRAN};
use bataille_navale::ecran::{Ecran, Page};
use bataille_navale::jeu::{Jeu, Machine};
use bataille_navale::langues::{t, LANGUE_DEPART, TEXTES};
use bataille_navale::police::code_ecran;
use bataille_navale::regles::Bateau;
use bataille_navale::saisie::{BAS, EFFACE, FONCTIONS, HAUT, RETURN, STOP};
use bataille_navale::son::Puces;
use bataille_navale::theme::Theme;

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

    fn puces(&mut self, _: &mut dyn FnMut(&mut Puces)) {}
}

fn hexa(texte: &str) -> Vec<u8> {
    (0..texte.len() / 2).map(|n| u8::from_str_radix(&texte[2 * n..2 * n + 2], 16).unwrap()).collect()
}

fn image(ecran: &Ecran, chemin: &Path) {
    let mut points = Vec::new();
    let (largeur, hauteur) = ecran.dessine(&mut points);
    let mut ppm = format!("P6 {largeur} {hauteur} 255\n").into_bytes();
    ppm.extend(points.iter().flat_map(|p| p.to_be_bytes()[1..].to_vec()));
    std::fs::write(chemin, ppm).unwrap();
}

/// Textes changés exprès : la touche STOP est Échap, le joystick est une manette.
fn adapte(codes: &mut [u8], couleurs: &mut [u8], langue: usize, aide: bool, titre: bool) {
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
    // Menu du titre : F1 à F6 au lieu de F1, F2, F3, F5 et F7, avec les réglages en plus et les records à la fin.
    // Les bateaux montent de deux lignes.
    if titre {
        let choix = (0..5).find(|n| codes[(15 + 2 * n) * 40 + 4] == code_ecran('>')).map(|n| [0, 5, 1, 2, 3][n]);
        codes.copy_within(12 * 40..13 * 40, 10 * 40);
        couleurs.copy_within(12 * 40..13 * 40, 10 * 40);
        codes[12 * 40..24 * 40].fill(32);
        if let Some(n) = choix {
            codes[(13 + 2 * n) * 40 + 4] = code_ecran('>');
            couleurs[(13 + 2 * n) * 40 + 4] = 7;
        }
    }
    let mut ecrit = |ligne: usize, colonne: usize, long: usize, texte: usize, couleur: u8| {
        codes[ligne * 40 + colonne..][..long].fill(32);
        for (n, c) in TEXTES[langue][texte].chars().enumerate() {
            codes[ligne * 40 + colonne + n] = code_ecran(c);
            couleurs[ligne * 40 + colonne + n] = couleur;
        }
    };
    if titre {
        for n in 0..6 {
            ecrit(13 + 2 * n, 6, 34, t::F1 + n, 1);
        }
    }
    // Page d'aide : la colonne des commandes change.
    for (ligne, long, texte, couleur) in [
        (9, 18, t::AIDE_STOP, 3),
        (11, 38, t::AIDE_F, 14),
        (13, 18, t::AIDE_JOYSTICK, 7),
        (16, 18, t::AIDE_FEU, 3),
        (17, 18, t::AIDE_FEU_DIR, 3),
    ] {
        if aide {
            ecrit(ligne, 2, long, texte, couleur);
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
        // Le C64 a F1, F3, F5 et F7. Le PC a F1 à F4 pour les mêmes choix. F2 est F6.
        let touches: Vec<u8> = touches
            .iter()
            .map(|c| (0x85..=0x89).position(|f| f == *c).map_or(*c, |n| FONCTIONS[[0, 1, 2, 3, 5][n]]))
            .collect();
        let mut codes = hexa(&lignes[2..27].concat());
        let titre = codes[15 * 40 + 6..15 * 40 + 8] == [code_ecran('F'), code_ecran('1')];
        let mut couleurs = lignes[27..52].concat().chars().map(|c| c.to_digit(16).unwrap() as u8).collect::<Vec<_>>();
        adapte(&mut codes, &mut couleurs, langue, nom.ends_with("aide"), titre);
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
            jeu.ecran.theme = Theme::Amiga;
            image(&jeu.ecran, &Path::new(d).join(format!("amiga_{nom}.ppm")));
            jeu.ecran.theme = Theme::Amstrad;
            image(&jeu.ecran, &Path::new(d).join(format!("amstrad_{nom}.ppm")));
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
    assert_eq!(essais, 84);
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
    assert_eq!(joue(&espagnol), attendu("DOS JUGADORES EN RED", "NICK:  JUGADOR"));

    let mut portugais = vec![RETURN, BAS, RETURN, BAS, BAS, BAS, RETURN];
    portugais.extend([EFFACE; 7]);
    portugais.extend(b"NICO");
    portugais.extend([RETURN, STOP, BAS, BAS, RETURN, BAS, BAS, RETURN]);
    portugais.extend([BAS, BAS, RETURN, HAUT, STOP]); // STOP garde la langue en cours
    portugais.extend([BAS, RETURN]);
    assert_eq!(joue(&portugais), attendu("DOIS JOGADORES EM REDE", "NOME:  NICO"));
}

/// src/donnees.rs doit suivre les données de la version C64.
#[test]
fn memes_donnees_que_le_c64() {
    let chemin = Path::new(env!("CARGO_MANIFEST_DIR")).join("../C64/donnees_ecran.asm");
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

/// Écoute les puces : la force du son de chaque trame.
struct Ecoute {
    scenario: Scenario,
    puces: Puces,
    forces: Vec<f32>,
}

impl Machine for Ecoute {
    fn trame(&mut self, ecran: &Ecran) -> bool {
        let force = (0..882).fold(0.0, |f: f32, _| self.puces.echantillon().iter().fold(f, |f, v| f.max(v.abs())));
        self.forces.push(force);
        self.scenario.trame(ecran)
    }

    fn touche(&mut self) -> Option<u8> {
        self.scenario.touche()
    }

    fn vide_touches(&mut self) {
        self.scenario.vide_touches();
    }

    fn joystick(&mut self) -> u8 {
        0
    }

    fn puces(&mut self, change: &mut dyn FnMut(&mut Puces)) {
        change(&mut self.puces);
    }
}

/// Le son suit le thème : musique au titre Amiga et Amstrad, effets dans tous les thèmes, et options.
#[test]
fn son_du_theme() {
    // Force du son après ces touches. RETURN attend 98 trames : un effet joue au début, et le silence
    // se juge à partir de la dixième.
    let force = |touches: &[u8]| {
        let scenario = Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 };
        let mut jeu = Jeu::new(Ecoute { scenario, puces: Puces::new(44_100), forces: Vec::new() });
        jeu.lance();
        let f = &jeu.machine.forces;
        let fort = |n: usize| f[f.len() - n..].iter().fold(0.0, |a: f32, &b| a.max(b));
        (fort(100), fort(if touches.last() == Some(&RETURN) { 88 } else { 1 }))
    };
    let f5 = FONCTIONS[4];
    let amiga = [RETURN, f5, RETURN];
    let avec = |suite: &[u8]| force(&[&amiga[..], suite].concat());
    assert!(force(&[RETURN]).1 < 0.001, "pas de musique au titre C64");
    assert!(avec(&[]).0 > 0.05, "musique avec le thème Amiga");
    assert!(avec(&[RETURN]).0 > 0.05, "musique avec le thème Amstrad");
    assert!(avec(&[RETURN, RETURN]).1 < 0.001, "le thème C64 coupe la musique");
    assert!(avec(&[RETURN, BAS, RETURN]).1 < 0.001, "MUSIQUE : NON, thème Amstrad");
    assert!(avec(&[RETURN, STOP, RETURN]).1 < 0.001, "pas de musique Amstrad pendant la bataille");
    assert!(avec(&[RETURN, STOP, RETURN, RETURN]).0 > 0.05, "effet Amstrad");
    assert!(avec(&[RETURN, BAS, BAS, RETURN, STOP, RETURN, RETURN]).0 < 0.001, "EFFETS SONORES : NON, thème Amstrad");
    assert!(avec(&[BAS, RETURN]).1 < 0.001, "MUSIQUE : NON");
    assert!(avec(&[BAS, RETURN, RETURN]).0 > 0.05, "MUSIQUE : OUI");
    // RETURN au titre lance une partie, puis RETURN pose le premier bateau.
    assert!(avec(&[STOP, RETURN]).1 < 0.001, "pas de musique pendant la bataille");
    assert!(avec(&[STOP, RETURN, f5]).1 < 0.001, "ni dans ses réglages");
    assert!(avec(&[STOP, RETURN, RETURN]).0 > 0.05, "effet Amiga");
    assert!(avec(&[BAS, BAS, RETURN, STOP, RETURN, RETURN]).0 < 0.001, "EFFETS SONORES : NON, thème Amiga");
    assert!(force(&[RETURN, RETURN, RETURN]).0 > 0.05, "effet C64");
    assert!(force(&[RETURN, f5, BAS, RETURN, STOP, RETURN, RETURN]).0 < 0.001, "EFFETS SONORES : NON, thème C64");
}

/// F5 pendant la bataille ouvre les réglages, puis la bataille reprend sans changement.
#[test]
fn reglages_pendant_la_bataille() {
    let joue = |touches: &[u8]| {
        let mut jeu = Jeu::new(Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 });
        jeu.lance();
        jeu.ecran
    };
    let bataille = [RETURN, RETURN, RETURN, BAS, RETURN, BAS];
    let avant = joue(&bataille);
    let f5 = FONCTIONS[4];
    for suite in [&[f5, RETURN, STOP][..], &[f5, RETURN, BAS, BAS, BAS, BAS, BAS, RETURN]] {
        let apres = joue(&[&bataille[..], suite].concat());
        assert_eq!((apres.theme, apres.page), (Theme::Amiga, Page::Plateau));
        assert!(apres.codes == avant.codes && apres.couleurs == avant.couleurs);
        assert_eq!(apres.bateaux, avant.bateaux);
    }
    // Les touches suivantes agissent sur la bataille.
    let suite = [&bataille[..], &[f5, STOP, BAS]].concat();
    assert_ne!(joue(&suite).codes[..960], avant.codes[..960]);
}

/// La langue et le thème restent après la fermeture. Au second départ, le jeu commence au titre.
#[test]
fn reglages_gardes() {
    let dossier = std::env::temp_dir().join(format!("bataille-navale-{}", std::process::id()));
    let fichier = dossier.join("sous-dossier/settings.txt");
    let joue = |touches: &[u8]| {
        let mut jeu = Jeu::new(Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 });
        jeu.garde_reglages(fichier.clone());
        jeu.lance();
        (jeu.ecran.lit_ligne(13).trim().to_string(), jeu.ecran.theme)
    };
    let titre = |texte: &str, theme| (texte.to_string(), theme);
    assert_eq!(joue(&[BAS, RETURN, FONCTIONS[4], RETURN, STOP]), titre("F1  AYUDA", Theme::Amiga));
    assert_eq!(joue(&[]), titre("F1  AYUDA", Theme::Amiga));
    assert_eq!(joue(&[FONCTIONS[3], BAS, BAS, RETURN]), titre("F1  AIUTO", Theme::Amiga));
    assert_eq!(joue(&[]), titre("F1  AIUTO", Theme::Amiga));
    joue(&[FONCTIONS[4], BAS, RETURN]); // coupe la musique
    let texte = std::fs::read_to_string(&fichier).unwrap();
    assert_eq!(texte, "langue=IT\ntheme=AMIGA\nmusique=non\neffets=oui\nmer=oui\ntirs=oui\n");
    joue(&[FONCTIONS[4], BAS, BAS, RETURN]); // garde la musique coupée
    assert!(std::fs::read_to_string(&fichier).unwrap().contains("musique=non\neffets=non"));
    // Une valeur inconnue ou un fichier abîmé ne bloque pas le jeu.
    std::fs::write(&fichier, b"langue=XX\ntheme=AMIGA\n\xff\xfe").unwrap();
    assert_eq!(joue(&[RETURN]), titre("F1  AIDE", Theme::Amiga));
    std::fs::remove_dir_all(dossier).unwrap();
}

/// F5 ouvre les réglages. RETURN change le thème, qui reste le même pendant la partie.
#[test]
fn theme_dans_les_reglages() {
    let joue = |touches: &[u8]| {
        let mut jeu = Jeu::new(Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 });
        jeu.lance();
        jeu
    };
    let f5 = FONCTIONS[4];
    let jeu = joue(&[RETURN, f5]);
    assert_eq!((jeu.ecran.theme, jeu.ecran.lit_ligne(16).trim()), (Theme::C64, "> THEME : C64"));
    let jeu = joue(&[RETURN, f5, RETURN]);
    assert_eq!((jeu.ecran.theme, jeu.ecran.lit_ligne(13).trim()), (Theme::Amiga, "> THEME : AMIGA"));
    assert_eq!(jeu.ecran.dessine(&mut Vec::new()), (320, 256));
    let jeu = joue(&[RETURN, f5, RETURN, RETURN]);
    assert_eq!((jeu.ecran.theme, jeu.ecran.lit_ligne(13).trim()), (Theme::Amstrad, "> THEME : AMSTRAD"));
    assert_eq!(jeu.ecran.dessine(&mut Vec::new()), (384, 272));
    assert_eq!(joue(&[RETURN, f5, RETURN, RETURN, RETURN]).ecran.theme, Theme::C64);

    // Le thème ne change pas le contenu de l'écran.
    let fin = [RETURN, BAS, RETURN, BAS];
    let mut jeu = joue(&[&[RETURN, f5, RETURN, BAS, BAS, BAS, BAS, BAS, RETURN][..], &fin].concat());
    assert_eq!(jeu.ecran.theme, Theme::Amiga);
    assert_eq!(jeu.ecran.codes[..960], joue(&[&[RETURN][..], &fin].concat()).ecran.codes[..960]);

    // L'animation d'un tir se voit, puis s'arrête.
    for theme in [Theme::Amstrad, Theme::Amiga] {
        jeu.ecran.theme = theme;
        let mut points = [Vec::new(), Vec::new(), Vec::new()];
        jeu.ecran.eclat = None;
        jeu.ecran.trames = 0;
        jeu.ecran.dessine(&mut points[0]);
        jeu.ecran.eclate(9, 9, true);
        jeu.ecran.dessine(&mut points[1]);
        jeu.ecran.trames = 64 * 4; // toutes les couleurs animées reviennent au départ
        jeu.ecran.dessine(&mut points[2]);
        assert!(points[0] != points[1] && points[0] == points[2], "{theme:?}");
    }
    if let Some(d) = std::env::var_os("BN_CAPTURES") {
        jeu.ecran.trames = 8;
        image(&jeu.ecran, &Path::new(&d).join("tir_anime.ppm"));
        jeu.ecran.theme = Theme::Amstrad;
        image(&jeu.ecran, &Path::new(&d).join("tir_anime_amstrad.ppm"));
        image(&joue(&[RETURN, f5, RETURN, RETURN]).ecran, &Path::new(&d).join("reglages_amstrad.ppm"));
        image(&joue(&[RETURN, BAS, BAS, BAS, RETURN]).ecran, &Path::new(&d).join("langue_c64.ppm"));
        image(&joue(&[RETURN, f5]).ecran, &Path::new(&d).join("reglages_c64.ppm"));
        image(&joue(&[RETURN, f5, RETURN]).ecran, &Path::new(&d).join("reglages_amiga.ppm"));
    }
}

/// Joue les scénarios, et répond au choix du fichier avec `fichier`.
struct Disque {
    scenario: Scenario,
    fichier: Option<PathBuf>,
    demandes: Vec<(bool, String, Option<PathBuf>)>,
}

impl Machine for Disque {
    fn trame(&mut self, ecran: &Ecran) -> bool {
        self.scenario.trame(ecran)
    }

    fn touche(&mut self) -> Option<u8> {
        self.scenario.touche()
    }

    fn vide_touches(&mut self) {
        self.scenario.vide_touches();
    }

    fn joystick(&mut self) -> u8 {
        0
    }

    fn puces(&mut self, _: &mut dyn FnMut(&mut Puces)) {}

    fn choisit_fichier(&mut self, ecrit: bool, titre: &str, depart: Option<&Path>) -> Option<PathBuf> {
        self.demandes.push((ecrit, titre.into(), depart.map(Into::into)));
        self.fichier.clone()
    }
}

/// Une partie gagnée entre dans les records. S les écrit à l'endroit choisi, C les reprend après la fermeture.
#[test]
fn records_sauves_puis_charges() {
    let dossier = std::env::temp_dir().join(format!("bataille-navale-records-{}", std::process::id()));
    std::fs::create_dir_all(&dossier).unwrap();
    let fichier = dossier.join("mes records");
    let joue = |touches: &[u8], choisi: bool| {
        let scenario = Scenario { touches: touches.to_vec().into(), prete: None, attente: 30 };
        let fichier = choisi.then(|| fichier.clone());
        let mut jeu = Jeu::new(Disque { scenario, fichier, demandes: Vec::new() });
        jeu.garde_reglages(dossier.join("settings.txt"));
        let b = |x, y, vertical| Bateau { x, y, vertical };
        jeu.essai.flotte_ordi =
            Some(vec![b(0, 0, false), b(9, 0, true), b(2, 5, false), b(5, 6, true), b(0, 9, false)]);
        jeu.essai.ordi_passe = true;
        jeu.lance();
        jeu
    };
    // Un tir à l'eau, puis les 17 cases de la flotte.
    let mut partie = vec![RETURN, b'R', RETURN];
    let cases = [(4, 4)]
        .into_iter()
        .chain((0..5).map(|x| (x, 0)))
        .chain((0..4).map(|y| (9, y)))
        .chain((2..5).map(|x| (x, 5)))
        .chain((6..9).map(|y| (5, y)))
        .chain((0..2).map(|x| (x, 9)));
    for (x, y) in cases {
        partie.extend([b'A' + 0x80 + y, b'0' + (x + 1) % 10, RETURN]);
    }
    partie.push(STOP);
    let f6 = FONCTIONS[5];

    let vide = joue(&[RETURN, f6, b'S'], true);
    assert_eq!(vide.ecran.lit_ligne(10).trim(), "AUCUNE PARTIE");
    assert!(vide.machine.demandes.is_empty(), "rien à sauver");

    let mut touches = partie.clone();
    touches.extend([f6, b'S']);
    let annule = joue(&touches, false);
    assert_eq!(annule.ecran.lit_ligne(5), "  1  ORDINATEUR  GAGNE       18  00:00");
    assert_eq!(annule.ecran.lit_ligne(18), " 1 PARTIES   1 GAGNEES   0 PERDUES");
    assert_eq!(annule.machine.demandes, [(true, "SAUVER LES RECORDS".into(), None)]);
    assert!(!fichier.exists());

    let sauve = joue(&touches, true);
    assert_eq!(sauve.ecran.lit_ligne(24), "RECORDS SAUVES");
    assert_eq!(std::fs::read(&fichier).unwrap().len(), 8 + 16);

    // Après la fermeture : la liste est vide, puis C reprend le fichier. Son endroit est gardé.
    assert_eq!(joue(&[f6], true).ecran.lit_ligne(10).trim(), "AUCUNE PARTIE");
    let charge = joue(&[f6, b'C'], true);
    assert_eq!(charge.ecran.lit_ligne(24), "RECORDS CHARGES");
    assert_eq!(charge.ecran.lit_ligne(5), annule.ecran.lit_ligne(5));
    assert_eq!(charge.machine.demandes, [(false, "CHARGER LES RECORDS".into(), Some(fichier.clone()))]);

    // 13 autres parties : la page 2 s'ouvre, HAUT montre la page 1.
    let mut o = std::fs::read(&fichier).unwrap();
    let une = o[8..].to_vec();
    (0..13).for_each(|_| o.extend(&une));
    (o[5], o[6]) = (14, 14);
    o[7] = o[4..7].iter().chain(&o[8..]).fold(0, |s: u8, &c| s.wrapping_add(c));
    std::fs::write(&fichier, &o).unwrap();
    let deux = joue(&[f6, b'C'], true).ecran;
    assert_eq!((deux.lit_ligne(6).as_str(), &deux.lit_ligne(20)[28..]), (" 14  ORDINATEUR  GAGNE       18  00:00", "PAGE 2/2"));
    let une = joue(&[f6, b'C', HAUT], true).ecran;
    assert!(une.lit_ligne(5).starts_with("  1  ") && une.lit_ligne(20).ends_with("PAGE 1/2"));

    o[20] ^= 1;
    std::fs::write(&fichier, &o).unwrap();
    assert_eq!(joue(&[f6, b'C'], true).ecran.lit_ligne(24), "CE FICHIER EST ABIME");
    std::fs::remove_file(&fichier).unwrap();
    assert_eq!(joue(&[f6, b'C'], true).ecran.lit_ligne(24), "ERREUR DE FICHIER");
    if let Some(d) = std::env::var_os("BN_CAPTURES") {
        for (nom, theme) in [("c64", Theme::C64), ("amiga", Theme::Amiga), ("amstrad", Theme::Amstrad)] {
            let mut e = deux.clone();
            e.theme = theme;
            image(&e, &Path::new(&d).join(format!("records_{nom}.ppm")));
            let mut e = joue(&[], true).ecran;
            e.theme = theme;
            image(&e, &Path::new(&d).join(format!("titre_{nom}.ppm")));
        }
    }
    std::fs::remove_dir_all(dossier).unwrap();
}
