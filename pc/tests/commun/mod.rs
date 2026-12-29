//! Joueur automatique : joue une partie en réseau sans fenêtre, en lisant l'écran.
#![allow(dead_code)]

use std::collections::VecDeque;
use std::time::Duration;

use bataille_navale::ecran::Ecran;
use bataille_navale::jeu::{Jeu, Machine};
use bataille_navale::saisie::{BAS, EFFACE, RETURN};
use bataille_navale::son::Puces;

/// Ce que montre l'écran de fin.
#[derive(Clone, Debug)]
pub struct Bilan {
    pub resultat: String,
    pub adversaire: String,
    /// Plateaux « flotte de l'adversaire » et « votre flotte » : codes et couleurs.
    pub adverse: Vec<u8>,
    pub sienne: Vec<u8>,
}

pub struct Robot {
    menu: VecDeque<u8>,
    touches: VecDeque<u8>,
    case: usize,
    pas: usize,
    trames: usize,
    parties: usize,
    limite: usize,
    /// S'arrête quand le message contient ce texte.
    arret: Option<&'static str>,
    adversaire: String,
    vue: Option<Vec<u8>>,
    pub code: Option<String>,
    annonce: Option<std::sync::mpsc::Sender<String>>,
    pub bilans: Vec<Bilan>,
    pub message: String,
}

fn plateau(e: &Ecran) -> Vec<u8> {
    let zone = || (3..24).flat_map(|l| l * 40 + 2..l * 40 + 23);
    zone().map(|n| e.codes[n]).chain(zone().map(|n| e.couleurs[n])).collect()
}

/// Touches du menu : langue de départ, nom du joueur, puis choix (0 = au hasard, 1 = créer, 2 = rejoindre).
pub fn touches_menu(nom: &str, choix: usize, code: &str) -> Vec<u8> {
    let mut t = vec![RETURN, BAS, RETURN, BAS, BAS, BAS, RETURN];
    t.extend([EFFACE; 8]);
    t.extend(nom.bytes());
    t.push(RETURN);
    t.extend(vec![bataille_navale::saisie::HAUT; 3 - choix]);
    t.push(RETURN);
    if choix == 2 {
        t.extend(code.bytes());
        t.push(RETURN);
    }
    t
}

impl Robot {
    pub fn new(menu: Vec<u8>, parties: usize) -> Self {
        Robot {
            menu: menu.into(),
            touches: VecDeque::new(),
            case: 0,
            pas: 37,
            trames: 0,
            parties,
            limite: 600_000,
            arret: None,
            adversaire: String::new(),
            vue: None,
            code: None,
            annonce: None,
            bilans: Vec::new(),
            message: String::new(),
        }
    }

    /// Ordre des tirs : une case sur `pas`, à partir de `case`.
    pub fn ordre(mut self, case: usize, pas: usize) -> Self {
        (self.case, self.pas) = (case, pas);
        self
    }

    pub fn arret(mut self, texte: &'static str) -> Self {
        self.arret = Some(texte);
        self
    }

    pub fn annonce(mut self, canal: std::sync::mpsc::Sender<String>) -> Self {
        self.annonce = Some(canal);
        self
    }

    pub fn joue(self, adresse: &str) -> Robot {
        let mut jeu = Jeu::new(self);
        jeu.regle_adresse(adresse);
        jeu.lance();
        // Chaque partie finie est dans les records.
        for (partie, bilan) in jeu.records.parties.iter().zip(&jeu.machine.bilans) {
            assert_eq!(partie.adversaire.as_deref(), Some(bilan.adversaire.as_str()));
            assert_eq!(partie.gagnee, bilan.resultat.starts_with("GAGN"));
            assert!((17..=100).contains(&partie.tirs));
        }
        assert!(jeu.records.parties.len() >= jeu.machine.bilans.len());
        jeu.machine
    }

    /// Choisit les prochaines touches d'après le message.
    fn decide(&mut self, e: &Ecran) {
        let m = self.message.clone();
        if e.lit_ligne(9).contains("DONNEZ CE CODE") && self.code.is_none() {
            let code = e.lit_ligne(12).trim().to_string();
            if let Some(canal) = &self.annonce {
                canal.send(code.clone()).unwrap();
            }
            self.code = Some(code);
        }
        if m.ends_with("RETURN = OK") || m.contains("CHOISIR") || m.contains("ECHAP=TITRE") || m.starts_with("TAPEZ") {
            self.touches.extend(self.menu.pop_front());
        } else if m.starts_with("PORTE-AVION RET=") {
            self.adversaire = e.lit_ligne(1).trim_start().trim_start_matches("CONTRE ").to_string();
            self.touches.push_back(b'R');
        } else if m.starts_with("FLOTTE PRETE") {
            self.touches.push_back(RETURN);
        } else if m.starts_with("A VOUS") || m.contains("VOUS REJOUEZ") || m.starts_with("CASE DEJA") {
            self.case = (self.case + self.pas) % 100;
            let (x, y) = (self.case % 10, self.case / 10);
            self.touches.extend([b'A' + 0x80 + y as u8, b'0' + (x as u8 + 1) % 10, RETURN]);
        } else if e.lit_ligne(1).contains("TIRS") {
            self.fin(e);
        }
    }

    fn fin(&mut self, e: &Ecran) {
        let titre = e.lit_ligne(0);
        if titre.contains("ADVERSAIRE") && self.vue.is_none() {
            self.vue = Some(plateau(e));
            self.touches.push_back(b' ');
        } else if titre.contains("VOTRE FLOTTE") {
            if let Some(adverse) = self.vue.take() {
                let resultat = e.lit_ligne(1).trim().to_string();
                let adversaire = self.adversaire.clone();
                self.bilans.push(Bilan { resultat, adversaire, adverse, sienne: plateau(e) });
                self.touches.push_back(RETURN);
            }
        }
    }
}

impl Machine for Robot {
    fn trame(&mut self, e: &Ecran) -> bool {
        self.trames += 1;
        if self.trames % 8 == 0 {
            std::thread::sleep(Duration::from_millis(1)); // bien plus vite que 50 trames par seconde
        }
        self.message = e.lit_ligne(24);
        assert!(self.trames < self.limite, "partie bloquée : {}", self.message);
        if self.arret.is_some_and(|t| self.message.contains(t)) || self.bilans.len() >= self.parties {
            return false;
        }
        if self.trames % 4 == 0 && self.touches.is_empty() {
            self.decide(e);
        }
        true
    }

    fn touche(&mut self) -> Option<u8> {
        self.touches.pop_front()
    }

    fn vide_touches(&mut self) {
        self.touches.clear();
    }

    fn joystick(&mut self) -> u8 {
        0
    }

    fn puces(&mut self, _: &mut dyn FnMut(&mut Puces)) {}
}
