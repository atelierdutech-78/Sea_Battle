//! Déroulement du jeu, contre l'ordinateur ou en réseau.
//!
//! Le jeu est écrit comme sur le C64 : une suite d'étapes qui attendent la trame
//! suivante. Une étape s'arrête par l'erreur `Fin`, par exemple avec la touche STOP.

use std::path::{Path, PathBuf};
use std::time::Instant;

use crate::ay;
use crate::ecran::*;
use crate::langues::{t, NB_LANGUES};
use crate::ordinateur::Ordinateur;
use crate::paula::Partition;
use crate::records::{Partie, Records};
use crate::reglages::{Options, Reglages};
use crate::regles::{Alea, Bateau, Camp, Etat, Tir, NB_BATEAUX, TAILLES};
use crate::reseau::{Lien, Message};
use crate::saisie::{action, Action, Joystick, BAS, EFFACE, FONCTIONS, HAUT, RETURN, STOP};
use crate::son::{Effet, Lecteur, Puces};
use crate::theme::Theme;

/// Ce que le jeu demande au PC. Les tests en donnent une version sans fenêtre.
pub trait Machine {
    /// Montre l'écran et attend la trame suivante. Rend false si la fenêtre est fermée.
    fn trame(&mut self, ecran: &Ecran) -> bool;
    fn touche(&mut self) -> Option<u8>;
    fn vide_touches(&mut self);
    fn joystick(&mut self) -> u8;
    fn puces(&mut self, change: &mut dyn FnMut(&mut Puces));
    /// Demande au joueur où écrire ou lire les records. `depart` : dernier fichier choisi.
    fn choisit_fichier(&mut self, _ecrit: bool, _titre: &str, _depart: Option<&Path>) -> Option<PathBuf> {
        None
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Raison {
    Aucune,
    Parti,
    Perdu,
    Code,
    Plein,
    Refus,
    Appel,
}

#[derive(Debug)]
enum Fin {
    Titre,
    MenuReseau(Raison),
    Fenetre,
}

type Suite<T = ()> = Result<T, Fin>;

/// Qui tire, ou qui a perdu.
#[derive(Clone, Copy, PartialEq)]
enum Cote {
    Joueur,
    Adverse,
}

const DELAI_EAU: usize = 60; // trames
const DELAI_VISE: usize = 40;
const DELAI_RESULTAT: usize = 75;

const NOM_MAX: usize = 8;
const ADRESSE_MAX: usize = 47; // deux lignes de 24, avec le curseur
const CODE_MAX: usize = 4;
const ADRESSE_DEFAUT: &str = "192.168.1.20:6464";

const MENU_TITRE: &[(usize, usize)] = &[(13, 4), (15, 4), (17, 4), (19, 4), (21, 4), (23, 4)];
const MENU_RESEAU: &[(usize, usize)] = &[(6, 3), (8, 3), (10, 3), (12, 3), (14, 3), (17, 3)];
const MENU_LANGUE: &[(usize, usize); NB_LANGUES] = &[(12, 14), (14, 14), (16, 14), (18, 14), (20, 14)];

// Choix du titre, de F1 à F6. F4 change la langue.
const AIDE: usize = 0;
const ORDINATEUR: usize = 1;
const RESEAU: usize = 2;
const REGLAGES: usize = 4;
const RECORDS: usize = 5;

const PARTIES_PAR_PAGE: usize = 12;

/// Page d'aide : ligne, colonne, couleur, texte.
#[rustfmt::skip]
const PAGE_AIDE: &[(usize, usize, u8, usize)] = &[
    (1, 2, JAUNE, t::AIDE_CLAVIER),
    (3, 2, CYAN, t::AIDE_CURSEURS),
    (3, 20, BLANC, t::AIDE_DEPLACE),
    (4, 2, CYAN, t::AIDE_CASE),
    (4, 20, BLANC, t::AIDE_CHOISIT),
    (5, 2, CYAN, t::AIDE_SHIFT),
    (5, 20, BLANC, t::AIDE_LIGNES),
    (6, 2, CYAN, t::AIDE_RETURN),
    (6, 20, BLANC, t::AIDE_TIRE),
    (7, 2, CYAN, t::AIDE_ESPACE),
    (7, 20, BLANC, t::AIDE_TOURNE),
    (8, 2, CYAN, t::AIDE_R),
    (8, 20, BLANC, t::AIDE_HASARD),
    (9, 2, CYAN, t::AIDE_STOP),
    (9, 20, BLANC, t::AIDE_QUITTE),
    (11, 2, BLEU_CLAIR, t::AIDE_F),
    (13, 2, JAUNE, t::AIDE_JOYSTICK),
    (15, 2, CYAN, t::AIDE_DIRECTION),
    (15, 20, BLANC, t::AIDE_DEPLACE),
    (16, 2, CYAN, t::AIDE_FEU),
    (16, 20, BLANC, t::AIDE_TIRE),
    (17, 2, CYAN, t::AIDE_FEU_DIR),
    (17, 20, BLANC, t::AIDE_TOURNE),
    (19, 2, JAUNE, t::AIDE_REGLES),
    (21, 2, BLANC, t::AIDE_REGLE_1),
    (22, 2, BLANC, t::AIDE_REGLE_2),
];

// Textes de chaque bateau : porte-avions, croiseur, deux sous-marins, torpilleur.
const PLACE: [usize; NB_BATEAUX] = [t::PLACE_PA, t::PLACE_CR, t::PLACE_SM, t::PLACE_SM, t::PLACE_TO];
const COULE: [usize; NB_BATEAUX] = [t::COULE_PA, t::COULE_CR, t::COULE_SM, t::COULE_SM, t::COULE_TO];
const O_COULE: [usize; NB_BATEAUX] = [t::O_COULE_PA, t::O_COULE_CR, t::O_COULE_SM, t::O_COULE_SM, t::O_COULE_TO];

/// Réglages réservés aux tests.
#[doc(hidden)]
#[derive(Default)]
pub struct Essai {
    pub flotte_ordi: Option<Vec<Bateau>>,
    pub ordi_passe: bool,
}

pub struct Jeu<M: Machine> {
    pub machine: M,
    pub ecran: Ecran,
    #[doc(hidden)]
    pub essai: Essai,
    /// Fichier des réglages. Les tests n'en ont pas.
    fichier: Option<PathBuf>,
    #[doc(hidden)]
    pub records: Records,
    fichier_records: Option<PathBuf>, // dernier fichier choisi
    langue_connue: bool, // lue dans le fichier : le jeu commence au titre
    son: Lecteur,
    partition: Partition,
    partition_ay: ay::Partition,
    au_titre: bool, // la musique joue au titre et dans ses menus
    joystick: Joystick,
    alea: Alea,
    joueur: Camp,
    adverse: Camp,
    ordi: Ordinateur,
    x: u8, // bateau à placer, puis viseur du joueur
    y: u8,
    vertical: bool,
    lien: Option<Lien>,
    choix_reseau: usize,
    nom: String,
    nom_saisi: bool, // un nom tapé reste le même après un changement de langue
    adresse: String,
    code: String,
    informe: u8, // message montré sur l'écran de fin en réseau
}

impl<M: Machine> Jeu<M> {
    pub fn new(machine: M) -> Self {
        let ecran = Ecran::new();
        Jeu {
            machine,
            nom: ecran.dit(t::NOM_DEFAUT).into(),
            nom_saisi: false,
            ecran,
            essai: Essai::default(),
            fichier: None,
            records: Records::default(),
            fichier_records: None,
            langue_connue: false,
            son: Lecteur::default(),
            partition: Partition::default(),
            partition_ay: ay::Partition::default(),
            au_titre: true,
            joystick: Joystick::default(),
            alea: Alea::du_systeme(),
            joueur: Camp::default(),
            adverse: Camp::default(),
            ordi: Ordinateur::default(),
            x: 0,
            y: 0,
            vertical: false,
            lien: None,
            choix_reseau: 0,
            adresse: ADRESSE_DEFAUT.into(),
            code: String::new(),
            informe: 0,
        }
    }

    pub fn regle_adresse(&mut self, adresse: &str) {
        let permis = adresse.to_ascii_uppercase().into_bytes().into_iter().filter(|&c| car_permis(c, true));
        let adresse: String = permis.take(ADRESSE_MAX).map(char::from).collect();
        if !adresse.is_empty() {
            self.adresse = adresse;
        }
    }

    /// Reprend les réglages de ce fichier, puis y écrit chaque changement.
    pub fn garde_reglages(&mut self, fichier: PathBuf) {
        let lus = Reglages::lit(&fichier);
        if let Some(langue) = lus.langue {
            self.ecran.langue = langue;
            self.nom = self.ecran.dit(t::NOM_DEFAUT).into();
            self.langue_connue = true;
        }
        self.ecran.theme = lus.theme.unwrap_or_default();
        self.ecran.options = lus.options;
        self.fichier_records = lus.records;
        self.fichier = Some(fichier);
    }

    fn ecrit_reglages(&self) {
        let Some(fichier) = &self.fichier else { return };
        let e = &self.ecran;
        let records = self.fichier_records.clone();
        let reglages = Reglages { langue: Some(e.langue), theme: Some(e.theme), options: e.options, records };
        if let Err(e) = reglages.ecrit(fichier) {
            eprintln!("Réglages non gardés : {e}"); // le jeu continue
        }
    }

    /// Joue jusqu'à la fermeture de la fenêtre.
    pub fn lance(&mut self) {
        let mut fin = if self.langue_connue { Ok(()) } else { self.choisit_langue() };
        while !matches!(fin, Err(Fin::Fenetre)) {
            self.ecran.viseur = None;
            fin = self.depuis_titre();
        }
    }

    fn depuis_titre(&mut self) -> Suite {
        self.au_titre = true;
        let mut choix = self.ecran_titre()?;
        while choix == AIDE {
            choix = match self.ecran_aide()? {
                Some(c) => c, // F2 à F6 depuis l'aide
                None => self.ecran_titre()?,
            };
        }
        self.au_titre = !matches!(choix, ORDINATEUR | RESEAU);
        match choix {
            ORDINATEUR => loop {
                self.partie_ordinateur()?;
            },
            RESEAU => self.reseau(),
            REGLAGES => self.ecran_reglages(),
            RECORDS => self.ecran_records(),
            _ => self.choisit_langue(),
        }
    }

    /// Écrit en ligne 24 le texte de ce numéro.
    fn message(&mut self, numero: usize) {
        self.ecran.message(self.ecran.dit(numero));
    }

    /// Choisit entre le texte contre l'ordinateur et le texte en réseau.
    fn selon_lien(&self, ordinateur: usize, reseau: usize) -> usize {
        if self.lien.is_some() {
            reseau
        } else {
            ordinateur
        }
    }

    // --- Attente ---

    fn trame(&mut self) -> Suite {
        if let Some(lien) = &mut self.lien {
            lien.trame();
        }
        self.ecran.trames += 1;
        let Options { musique, effets, .. } = self.ecran.options;
        let theme = self.ecran.theme;
        let musique_de = |t| musique && self.au_titre && theme == t;
        let (musique, musique_ay) = (musique_de(Theme::Amiga), musique_de(Theme::Amstrad));
        let (son, partition, partition_ay) = (&mut self.son, &mut self.partition, &mut self.partition_ay);
        self.machine.puces(&mut |puces| {
            // Un thème se tait quand l'autre joue.
            if theme != Theme::C64 || !effets {
                son.coupe(&mut puces.sid);
            }
            if partition.en_musique() != musique || theme != Theme::Amiga && partition.joue() {
                partition.coupe(&mut puces.paula);
                if musique {
                    partition.lance_musique();
                }
            }
            if partition_ay.en_musique() != musique_ay || theme != Theme::Amstrad && partition_ay.joue() {
                partition_ay.coupe(&mut puces.ay);
                if musique_ay {
                    partition_ay.lance_musique();
                }
            }
            son.trame(&mut puces.sid);
            partition.trame(&mut puces.paula);
            partition_ay.trame(&mut puces.ay);
        });
        if self.machine.trame(&self.ecran) {
            Ok(())
        } else {
            Err(Fin::Fenetre)
        }
    }

    fn pause(&mut self, trames: usize) -> Suite {
        (0..trames).try_for_each(|_| self.trame())
    }

    fn joue_son(&mut self, effet: Effet) {
        if !self.ecran.options.effets {
            return;
        }
        match self.ecran.theme {
            Theme::Amiga => self.partition.lance_effet(effet),
            Theme::Amstrad => self.partition_ay.lance_effet(effet),
            Theme::C64 => {
                let son = &mut self.son;
                self.machine.puces(&mut |puces| son.joue(effet, &mut puces.sid));
            }
        }
    }

    fn attend_action(&mut self) -> Suite<Action> {
        loop {
            self.trame()?;
            self.surveille_lien()?;
            let vue = match self.machine.touche() {
                Some(t) => action(t),
                None => {
                    let etat = self.machine.joystick();
                    self.joystick.lit(etat)
                }
            };
            match vue {
                None => {}
                Some(Action::Quitte) => return Err(self.fin_stop()),
                Some(Action::Fonction(REGLAGES)) if self.ecran.page == Page::Plateau => self.reglages_en_partie()?,
                Some(a) => return Ok(a),
            }
        }
    }

    fn fin_stop(&self) -> Fin {
        if self.lien.is_some() {
            Fin::MenuReseau(Raison::Aucune)
        } else {
            Fin::Titre
        }
    }

    // --- Menus ---

    /// Au départ, puis depuis le titre. STOP garde la langue en cours.
    fn choisit_langue(&mut self) -> Suite {
        let e = &mut self.ecran;
        e.vide();
        e.titre = false;
        e.page = Page::Langue;
        e.bateaux_titre(2);
        e.ecrit(4, 4, JAUNE, t::LANGUE_TITRE);
        for (n, &(ligne, colonne)) in MENU_LANGUE.iter().enumerate() {
            e.ecrit(ligne, colonne + 2, BLANC, t::LANGUE_0 + n);
        }
        self.message(t::LANGUE_BAS);
        self.ecran.langue = self.menu(MENU_LANGUE, self.ecran.langue)?;
        self.ecrit_reglages();
        if !self.nom_saisi {
            self.nom = self.ecran.dit(t::NOM_DEFAUT).into();
        }
        Ok(())
    }

    /// Rend None pour revenir au titre, ou le choix d'une touche F2 à F6.
    fn ecran_aide(&mut self) -> Suite<Option<usize>> {
        self.ecran.vide();
        for &(ligne, colonne, couleur, texte) in PAGE_AIDE {
            self.ecran.ecrit(ligne, colonne, couleur, texte);
        }
        self.message(t::AIDE_BAS);
        self.machine.vide_touches();
        loop {
            match self.attend_action()? {
                Action::Valide | Action::Tourne | Action::Fonction(AIDE) => return Ok(None),
                Action::Fonction(n) => return Ok(Some(n)),
                _ => {}
            }
        }
    }

    /// Rend le choix : AIDE, ORDINATEUR, RESEAU, REGLAGES, RECORDS, ou la langue.
    fn ecran_titre(&mut self) -> Suite<usize> {
        let e = &mut self.ecran;
        e.vide();
        e.titre = false; // le titre est déjà en grand au centre
        e.grand_titre();
        e.bateaux_titre(3);
        for (n, &(ligne, colonne)) in MENU_TITRE.iter().enumerate() {
            e.ecrit(ligne, colonne + 2, BLANC, t::F1 + n);
        }
        self.message(t::TITRE_BAS);
        self.menu(MENU_TITRE, ORDINATEUR)
    }

    /// RETURN change le réglage choisi, et le montre tout de suite. Le thème C64 a seulement les effets sonores.
    fn ecran_reglages(&mut self) -> Suite {
        let mut choix = 0;
        loop {
            let options = self.ecran.options;
            let oui_non = |active| self.ecran.dit(if active { t::OUI } else { t::NON });
            let effets = (t::EFFETS, oui_non(options.effets));
            let theme = (t::THEME, self.ecran.theme.nom());
            let (premiere, lignes) = match self.ecran.theme {
                Theme::C64 => (16, vec![theme, effets, (t::RETOUR, "")]),
                Theme::Amiga | Theme::Amstrad => (
                    13,
                    vec![
                        theme,
                        (t::MUSIQUE, oui_non(options.musique)),
                        effets,
                        (t::MER, oui_non(options.mer)),
                        (t::TIRS, oui_non(options.tirs)),
                        (t::RETOUR, ""),
                    ],
                ),
            };
            let e = &mut self.ecran;
            e.vide();
            e.titre = false;
            e.grand_titre();
            e.bateaux_titre(4);
            let places: Vec<_> = (0..lignes.len()).map(|n| (premiere + 2 * n, 4)).collect();
            for (&(numero, valeur), &(ligne, _)) in lignes.iter().zip(&places) {
                let colonne = e.ecrit(ligne, 6, BLANC, numero);
                e.texte(ligne, colonne, BLANC, valeur);
            }
            self.message(t::REGLAGES);
            choix = self.menu(&places, choix)?;
            let e = &mut self.ecran;
            match lignes[choix].0 {
                t::THEME => e.theme = e.theme.suivant(),
                t::MUSIQUE => e.options.musique ^= true,
                t::EFFETS => e.options.effets ^= true,
                t::MER => e.options.mer ^= true,
                t::TIRS => e.options.tirs ^= true,
                _ => return Ok(()),
            }
            self.ecrit_reglages();
        }
    }

    /// F5 pendant la bataille : montre les réglages, puis reprend. STOP revient aussi à la bataille.
    fn reglages_en_partie(&mut self) -> Suite {
        let (bataille, informe) = (self.ecran.clone(), self.informe);
        let fin = self.ecran_reglages();
        let Ecran { theme, options, trames, .. } = self.ecran;
        self.ecran = Ecran { theme, options, trames, ..bataille };
        if self.informe != informe {
            self.message(if self.informe == 1 { t::ENCORE } else { t::PARTI }); // arrivé pendant les réglages
        }
        match fin {
            Err(Fin::Titre | Fin::MenuReseau(Raison::Aucune)) => Ok(()),
            fin => fin,
        }
    }

    fn menu(&mut self, places: &[(usize, usize)], mut choix: usize) -> Suite<usize> {
        self.machine.vide_touches();
        loop {
            for (n, &(ligne, colonne)) in places.iter().enumerate() {
                self.ecran.texte(ligne, colonne, JAUNE, if n == choix { ">" } else { " " });
            }
            match self.attend_action()? {
                Action::Valide => return Ok(choix),
                // F1 à F6 choisissent directement, au titre seulement.
                Action::Fonction(n) if places == MENU_TITRE => return Ok(n),
                Action::Haut => choix = choix.saturating_sub(1),
                Action::Bas => choix = (choix + 1).min(places.len() - 1),
                _ => {}
            }
        }
    }

    /// Rend false avec RETOUR.
    fn menu_reseau(&mut self, mut raison: Raison) -> Suite<bool> {
        loop {
            let e = &mut self.ecran;
            e.vide();
            e.ecrit(2, 8, JAUNE, t::RESEAU_TITRE);
            e.ecrit(6, 5, BLANC, t::HASARD);
            e.ecrit(8, 5, BLANC, t::CREER);
            e.ecrit(10, 5, BLANC, t::REJOINDRE);
            e.ecrit(12, 5, CYAN, t::NOM);
            e.ecrit(14, 5, CYAN, t::SERVEUR);
            e.ecrit(17, 5, BLANC, t::RETOUR);
            e.champ(12, 12, &self.nom, false);
            e.champ(14, 12, &self.adresse, false);
            self.message(match raison {
                Raison::Aucune => t::MENU_BAS,
                Raison::Parti => t::PARTI_MENU,
                Raison::Perdu => t::PERDUE,
                Raison::Code => t::CODE_FAUX,
                Raison::Plein => t::PLEIN,
                Raison::Refus => t::REFUS,
                Raison::Appel => t::ECHEC,
            });
            if raison != Raison::Aucune {
                self.joue_son(Effet::Refus);
                self.pause(50)?; // laisse lire, et oublie les touches de la partie
                raison = Raison::Aucune;
            }
            self.choix_reseau = self.menu(MENU_RESEAU, self.choix_reseau)?;
            match self.choix_reseau {
                2 => {
                    self.code = self.saisit(String::new(), CODE_MAX, 10, 29)?;
                    if self.code.len() == CODE_MAX {
                        return Ok(true);
                    }
                    raison = Raison::Code;
                }
                3 => {
                    self.nom = self.saisit(self.nom.clone(), NOM_MAX, 12, 12)?;
                    self.nom_saisi = !self.nom.is_empty();
                    if !self.nom_saisi {
                        self.nom = self.ecran.dit(t::NOM_DEFAUT).into();
                    }
                }
                4 => {
                    self.adresse = self.saisit(self.adresse.clone(), ADRESSE_MAX, 14, 12)?;
                    if self.adresse.is_empty() {
                        self.adresse = ADRESSE_DEFAUT.into();
                    }
                }
                5 => return Ok(false),
                _ => return Ok(true),
            }
        }
    }

    fn saisit(&mut self, mut texte: String, max: usize, ligne: usize, colonne: usize) -> Suite<String> {
        self.message(t::SAISIE);
        self.machine.vide_touches();
        loop {
            self.ecran.champ(ligne, colonne, &texte, true);
            self.trame()?;
            let Some(touche) = self.machine.touche() else {
                let etat = self.machine.joystick();
                if self.joystick.lit(etat) == Some(Action::Valide) {
                    return Ok(texte);
                }
                continue;
            };
            match touche {
                RETURN => return Ok(texte),
                STOP => return Err(Fin::Titre),
                EFFACE => {
                    texte.pop();
                }
                _ => {
                    // Une lettre avec SHIFT vaut la même lettre.
                    let c = if touche >= 0xc1 { touche & 0x7f } else { touche };
                    if texte.len() < max && car_permis(c, max == ADRESSE_MAX) {
                        texte.push(c as char);
                    }
                }
            }
        }
    }

    // --- Partie contre l'ordinateur ---

    fn partie_ordinateur(&mut self) -> Suite {
        self.ecran.plateau();
        self.place_joueur()?;
        self.adverse = Camp::hasard(&mut self.alea);
        if let Some(flotte) = &self.essai.flotte_ordi {
            self.adverse = Camp::default();
            flotte.iter().for_each(|&b| assert!(self.adverse.pose(b)));
        }
        self.ordi = Ordinateur::default();
        let debut = Instant::now();
        let perdant = self.tours(Cote::Joueur)?;
        self.retient(None, perdant, debut);
        self.ecran_fin(perdant)
    }

    /// Joue les tours jusqu'à la fin. Rend le perdant.
    fn tours(&mut self, premier: Cote) -> Suite<Cote> {
        (self.x, self.y) = (4, 4); // viseur au centre
        let mut tour = premier;
        loop {
            if tour == Cote::Joueur {
                self.tour_joueur()?;
                if self.adverse.coule() {
                    return Ok(Cote::Adverse);
                }
                tour = Cote::Adverse;
            } else {
                self.tour_adverse()?;
                if self.joueur.coule() {
                    return Ok(Cote::Joueur);
                }
                tour = Cote::Joueur;
            }
        }
    }

    // --- Placement ---

    fn place_joueur(&mut self) -> Suite {
        self.machine.vide_touches();
        self.joueur = Camp::default();
        (self.x, self.y, self.vertical) = (0, 0, false);
        while !self.joueur.complet() {
            let num = self.joueur.prochain();
            self.borne_bateau(TAILLES[num]);
            let bateau = Bateau { x: self.x, y: self.y, vertical: self.vertical };
            self.montre_placement(Some(bateau))?;
            self.message(PLACE[num]);
            loop {
                match self.attend_action()? {
                    Action::Valide if self.joueur.pose(bateau) => self.joue_son(Effet::Pose),
                    Action::Valide => {
                        self.joue_son(Effet::Refus);
                        self.message(t::REFUSE);
                        continue;
                    }
                    Action::Hasard => {
                        self.joue_son(Effet::Pose);
                        self.joueur = Camp::hasard(&mut self.alea);
                    }
                    a => self.applique(a),
                }
                break;
            }
        }
        loop {
            self.montre_placement(None)?;
            self.message(t::PRETE);
            loop {
                match self.attend_action()? {
                    Action::Valide => return Ok(()),
                    Action::Hasard => break,
                    _ => {}
                }
            }
            self.joue_son(Effet::Pose);
            self.joueur = Camp::hasard(&mut self.alea);
        }
    }

    /// Déplace ou tourne le bateau, ou déplace le viseur.
    fn applique(&mut self, a: Action) {
        match a {
            Action::Haut => self.y = self.y.saturating_sub(1),
            Action::Bas => self.y += 1,
            Action::Gauche => self.x = self.x.saturating_sub(1),
            Action::Droite => self.x += 1,
            Action::Tourne => self.vertical = !self.vertical,
            Action::Ligne(y) => self.y = y,
            Action::Colonne(x) => self.x = x,
            Action::Oriente { vertical, .. } => self.vertical = vertical,
            Action::Valide | Action::Hasard | Action::Quitte | Action::Fonction(_) => {}
        }
    }

    /// Garde le bateau entier sur le plateau.
    fn borne_bateau(&mut self, taille: u8) {
        let (max_x, max_y) = if self.vertical { (9, 10 - taille) } else { (10 - taille, 9) };
        (self.x, self.y) = (self.x.min(max_x), self.y.min(max_y));
    }

    /// Bateau en cours : jaune = placement permis, rouge clair = case occupée.
    fn montre_placement(&mut self, apercu: Option<Bateau>) -> Suite {
        self.trame()?;
        self.ecran.efface_plateau();
        for (num, &b) in self.joueur.bateaux.iter().enumerate() {
            self.ecran.bateau(num, b, Aspect::Flot);
        }
        if let Some(b) = apercu {
            let aspect = if self.joueur.place_libre(b) { Aspect::Apercu } else { Aspect::Refuse };
            self.ecran.bateau(self.joueur.prochain(), b, aspect);
        }
        Ok(())
    }

    // --- Tours ---

    /// Rend la main après un tir à l'eau, ou quand la flotte adverse est coulée.
    fn tour_joueur(&mut self) -> Suite {
        self.machine.vide_touches(); // oublie les touches frappées pendant l'attente
        self.montre_camp(Cote::Adverse, false)?;
        self.message(t::A_VOUS);
        loop {
            self.ecran.viseur = Some((self.x, self.y));
            let a = self.attend_action()?;
            if a.change_vue() {
                self.regarde_flotte()?;
                self.montre_camp(Cote::Adverse, false)?;
                self.message(t::A_VOUS);
                continue;
            }
            match a {
                Action::Valide => {}
                Action::Oriente { .. } => continue,
                a => {
                    self.applique(a);
                    (self.x, self.y) = (self.x.min(9), self.y.min(9));
                    continue;
                }
            }
            let tir = self.tire_adverse()?;
            if tir != Tir::Refuse {
                self.montre_camp(Cote::Adverse, false)?;
                self.ecran.eclate(self.x as usize, self.y as usize, tir != Tir::Eau);
            }
            match tir {
                Tir::Refuse => {
                    self.joue_son(Effet::Refus);
                    self.message(t::DEJA);
                }
                Tir::Eau => {
                    self.joue_son(Effet::Eau);
                    self.message(self.selon_lien(t::EAU, t::R_EAU));
                    return self.pause(DELAI_EAU);
                }
                Tir::Touche => {
                    self.joue_son(Effet::Touche);
                    self.message(t::TOUCHE);
                }
                Tir::Coule(num) => {
                    self.joue_son(Effet::Coule);
                    self.message(COULE[num]);
                    if self.adverse.coule() {
                        return Ok(());
                    }
                }
            }
        }
    }

    /// Montre la flotte du joueur jusqu'au prochain changement de vue.
    fn regarde_flotte(&mut self) -> Suite {
        self.montre_camp(Cote::Joueur, true)?;
        self.message(t::MA_FLOTTE);
        while !self.attend_action()?.change_vue() {}
        Ok(())
    }

    fn tour_adverse(&mut self) -> Suite {
        if self.essai.ordi_passe {
            return Ok(());
        }
        self.montre_camp(Cote::Joueur, true)?;
        self.message(self.selon_lien(t::VISE, t::R_VISE));
        loop {
            let case = self.choisit_adverse()?;
            let (x, y) = (case % 10, case / 10);
            self.ecran.viseur = Some((x as u8, y as u8));
            self.pause(DELAI_VISE)?;
            let tir = self.joueur.tire(case);
            self.ordi.retient(case, tir, &self.joueur.bateaux);
            self.montre_camp(Cote::Joueur, true)?;
            self.ecran.viseur = Some((x as u8, y as u8)); // montre encore la case jouée
            self.ecran.eclate(x, y, tir != Tir::Eau);
            let (son, texte) = match tir {
                Tir::Eau => (Effet::Eau, self.selon_lien(t::O_EAU, t::R_O_EAU)),
                Tir::Touche => (Effet::Touche, self.selon_lien(t::O_TOUCHE, t::R_O_TOUCHE)),
                Tir::Coule(num) => (Effet::Coule, O_COULE[num]),
                Tir::Refuse => return Err(Fin::MenuReseau(Raison::Perdu)), // serveur incohérent
            };
            self.joue_son(son);
            let nom_case = format!("{}{}", (b'A' + y as u8) as char, x + 1);
            // Les 4 premiers caractères du texte reçoivent la case, de A1 à J10.
            self.ecran.message(&format!("{nom_case:<4}{}", &self.ecran.dit(texte)[4..]));
            self.pause(DELAI_RESULTAT)?;
            if let Some(lien) = &mut self.lien {
                lien.confirme_tir();
            }
            if tir == Tir::Eau || self.joueur.coule() {
                return Ok(());
            }
        }
    }

    /// Dessine un camp. `tout` : montre aussi les bateaux à flot. Un bateau coulé est en jaune.
    fn montre_camp(&mut self, cote: Cote, tout: bool) -> Suite {
        self.trame()?;
        let camp = if cote == Cote::Joueur { &self.joueur } else { &self.adverse };
        let e = &mut self.ecran;
        e.viseur = None;
        e.efface_plateau();
        for (num, &b) in camp.bateaux.iter().enumerate() {
            if camp.bateau_coule(num) {
                e.bateau(num, b, Aspect::Coule);
            } else if tout {
                e.bateau(num, b, Aspect::Flot);
            }
        }
        for (case, tir) in camp.tirs.iter().enumerate() {
            match tir {
                Etat::Eau => e.marque(case % 10, case / 10, CAR_EAU, CYAN),
                Etat::Touche if !camp.case_coulee(case) => e.marque(case % 10, case / 10, CAR_TOUCHE, JAUNE),
                _ => {}
            }
        }
        Ok(())
    }

    // --- Records ---

    /// Ajoute aux records une partie finie, qui a commencé à `debut`.
    fn retient(&mut self, adversaire: Option<&str>, perdant: Cote, debut: Instant) {
        let gagnee = perdant == Cote::Adverse;
        self.records.ajoute(Partie::new(adversaire, gagnee, self.adverse.tirs_recus(), debut.elapsed()));
    }

    /// Les parties dans l'ordre où elles ont été jouées. S sauve, C charge, haut et bas changent de page.
    fn ecran_records(&mut self) -> Suite {
        let derniere = |r: &Records| r.parties.len().saturating_sub(1) / PARTIES_PAR_PAGE;
        let mut page = derniere(&self.records); // les parties les plus récentes
        let mut message = t::REC_BAS;
        loop {
            self.page_records(page, derniere(&self.records));
            self.message(message);
            self.machine.vide_touches();
            let touche = loop {
                self.trame()?;
                if let Some(touche) = self.machine.touche() {
                    break touche;
                }
                let etat = self.machine.joystick();
                match self.joystick.lit(etat) {
                    Some(Action::Haut) => break HAUT,
                    Some(Action::Bas) => break BAS,
                    Some(Action::Valide) => break RETURN,
                    _ => {}
                }
            };
            message = t::REC_BAS;
            // Une lettre avec SHIFT vaut la même lettre.
            match if touche >= 0xc1 { touche & 0x7f } else { touche } {
                HAUT => page = page.saturating_sub(1),
                BAS => page = (page + 1).min(derniere(&self.records)),
                b'S' if self.records.parties.is_empty() => {
                    self.joue_son(Effet::Refus);
                    message = t::REC_VIDE;
                }
                b'S' => message = self.fichier_des_records(true),
                b'C' | b'L' => {
                    message = self.fichier_des_records(false);
                    page = derniere(&self.records);
                }
                RETURN | STOP => return Ok(()),
                touche if touche == FONCTIONS[RECORDS] => return Ok(()),
                _ => {}
            }
        }
    }

    fn page_records(&mut self, page: usize, derniere: usize) {
        let (e, records) = (&mut self.ecran, &self.records);
        e.vide();
        e.titre = false;
        e.ecrit(1, 16, JAUNE, t::REC_TITRE);
        e.ecrit(3, 1, CYAN, t::REC_ENTETE);
        if records.parties.is_empty() {
            e.ecrit(10, 13, BLANC, t::REC_VIDE);
        }
        let lignes = records.parties.iter().enumerate().skip(page * PARTIES_PAR_PAGE).take(PARTIES_PAR_PAGE);
        for (n, partie) in lignes {
            let ligne = 5 + n % PARTIES_PAR_PAGE;
            e.texte(ligne, 0, BLEU_CLAIR, &format!("{:>3}", records.numero(n)));
            e.texte(ligne, 5, BLANC, partie.adversaire.as_deref().unwrap_or(e.dit(t::REC_ORDI)));
            let (couleur, resultat) = if partie.gagnee { (JAUNE, t::REC_GAGNE) } else { (ROUGE_CLAIR, t::REC_PERDU) };
            e.ecrit(ligne, 17, couleur, resultat);
            e.texte(ligne, 28, BLANC, &format!("{:>3}", partie.tirs));
            e.texte(ligne, 33, BLANC, &format!("{:02}:{:02}", partie.minutes, partie.secondes));
        }
        let gagnees = records.parties.iter().filter(|p| p.gagnee).count();
        let total = records.parties.len();
        let mut colonne = 1;
        for (nombre, texte) in
            [(total, t::REC_PARTIES), (gagnees, t::REC_GAGNEES), (total - gagnees, t::REC_PERDUES)]
        {
            colonne = e.texte(18, colonne, CYAN, &nombre.to_string());
            colonne = e.ecrit(18, colonne, CYAN, texte);
        }
        e.ecrit(20, 1, BLANC, t::REC_SAUVE);
        e.ecrit(20, 14, BLANC, t::REC_CHARGE);
        let colonne = e.ecrit(20, 28, BLANC, t::REC_PAGE);
        e.texte(20, colonne, BLANC, &format!("{}/{}", page + 1, derniere + 1));
    }

    /// Sauve ou charge les records à l'endroit choisi par le joueur. Rend le message à montrer.
    fn fichier_des_records(&mut self, ecrit: bool) -> usize {
        // Le jeu s'arrête pendant le choix : sans ce silence, une note resterait tenue.
        let (son, partition) = (&mut self.son, &mut self.partition);
        self.machine.puces(&mut |puces| {
            son.coupe(&mut puces.sid);
            partition.coupe(&mut puces.paula);
        });
        let titre = self.ecran.dit(if ecrit { t::SAUVER_TITRE } else { t::CHARGER_TITRE });
        let Some(fichier) = self.machine.choisit_fichier(ecrit, titre, self.fichier_records.as_deref()) else {
            return t::REC_BAS;
        };
        let fait = if ecrit { self.records.sauve(&fichier).map(|_| true) } else { self.records.charge(&fichier) };
        let message = match fait {
            Ok(true) => {
                self.fichier_records = Some(fichier);
                self.ecrit_reglages();
                return if ecrit { t::SAUVES } else { t::CHARGES };
            }
            Ok(false) => t::ABIME,
            Err(e) => {
                eprintln!("Records, {} : {e}", fichier.display());
                t::DISQUE_ERREUR
            }
        };
        self.joue_son(Effet::Refus);
        message
    }

    // --- Fin de partie ---

    /// Montre la flotte adverse, puis l'autre à chaque changement de vue.
    fn ecran_fin(&mut self, perdant: Cote) -> Suite {
        self.ecran.codes[..80].fill(32);
        let (son, texte, tirs) = if perdant == Cote::Joueur {
            (Effet::Perdu, t::PERDU, self.joueur.tirs_recus())
        } else {
            (Effet::Gagne, t::GAGNE, self.adverse.tirs_recus())
        };
        self.joue_son(son);
        // Bleu sur bleu : le bord haut montre ce texte.
        self.ecran.texte(1, 8, BLEU, &format!("{}{tirs}", self.ecran.dit(texte)));
        self.ecran.montre_resultat();
        self.message(t::FIN);
        self.machine.vide_touches();
        let mut vue = Cote::Adverse;
        loop {
            self.montre_camp(vue, true)?;
            let titre = match vue {
                Cote::Joueur => t::VUE_JOUEUR,
                Cote::Adverse => self.selon_lien(t::VUE_ORDI, t::VUE_ADVERSE),
            };
            self.ecran.ecrit(0, 2, BLANC, titre);
            loop {
                let a = self.attend_action()?;
                if a == Action::Valide {
                    return Ok(());
                }
                if a.change_vue() {
                    break;
                }
            }
            vue = if vue == Cote::Joueur { Cote::Adverse } else { Cote::Joueur };
        }
    }

    // --- Réseau ---

    fn reseau(&mut self) -> Suite {
        let mut raison = Raison::Aucune;
        self.choix_reseau = 0;
        while self.menu_reseau(raison)? {
            let fin = self.partie_reseau();
            self.lien = None; // raccroche
            self.ecran.viseur = None;
            raison = match fin {
                Err(Fin::MenuReseau(r)) => r,
                Err(f) => return Err(f),
                Ok(()) => Raison::Aucune,
            };
        }
        Ok(())
    }

    fn lien(&mut self) -> &mut Lien {
        self.lien.as_mut().expect("partie en réseau")
    }

    fn partie_reseau(&mut self) -> Suite {
        self.message(t::APPEL);
        self.lien = Some(Lien::appelle(&self.adresse));
        while !self.lien().connecte() {
            self.trame()?;
            if self.lien().perdu() {
                return Err(Fin::MenuReseau(Raison::Appel));
            }
            self.stop_frappe()?;
        }
        let nom = format!("1{}", self.nom); // version du protocole, puis nom
        self.lien().dit('H', &nom);
        if self.attend_message('H')?.donnees.ends_with('S') {
            self.lien().active_confirmation();
        }
        match self.choix_reseau {
            0 => self.lien().dit('A', ""),
            1 => self.lien().dit('C', ""),
            _ => {
                let code = self.code.clone();
                self.lien().dit('J', &code);
            }
        }
        self.message(t::ATTENTE);
        if self.choix_reseau == 1 {
            let code = self.attend_message('C')?.donnees;
            self.ecran.vide();
            self.ecran.ecrit(9, 4, BLANC, t::DONNEZ);
            self.ecran.champ(12, 18, &code[..code.len().min(CODE_MAX)], false);
            self.message(t::ATTENTE);
        }
        loop {
            let nom = self.attend_message('D')?.donnees;
            self.manche(&nom[..nom.len().min(NOM_MAX)])?;
        }
    }

    /// Une partie en réseau, de D à N.
    fn manche(&mut self, adversaire: &str) -> Suite {
        self.ecran.plateau();
        self.ecran.ecrit(1, 2, CYAN, t::CONTRE);
        self.ecran.champ(1, 9, adversaire, false);
        self.place_joueur()?;
        let flotte: String =
            self.joueur.bateaux.iter().map(|b| format!("{}{}{}", b.x, b.y, b.vertical as u8)).collect();
        self.lien().dit('F', &flotte);
        self.message(t::ATTENTE);
        let premier = self.attend_message('G')?.donnees == "1";
        self.adverse = Camp::inconnu();
        self.ordi = Ordinateur::default();
        let debut = Instant::now();
        let perdant = self.tours(if premier { Cote::Joueur } else { Cote::Adverse })?;
        self.retient(Some(adversaire), perdant, debut);

        let fin = self.attend_message('V')?;
        for num in 0..NB_BATEAUX {
            self.devoile(&fin, num, 1 + 3 * num, false)?;
        }
        self.informe = 0;
        self.ecran_fin(perdant)?;
        self.lien().fini = false;
        self.lien().encore = false;
        self.surveille_lien()?;
        self.lien().dit('N', "");
        self.message(t::ATTENTE);
        Ok(())
    }

    /// Lit un bateau adverse (colonne, ligne, sens) dans un message du serveur.
    fn devoile(&mut self, m: &Message, num: usize, place: usize, coule: bool) -> Suite {
        let bateau = (|| {
            let vertical = m.chiffre(place + 2)? == 1;
            Some(Bateau { x: m.chiffre(place)?, y: m.chiffre(place + 1)?, vertical })
        })();
        match bateau {
            Some(b) if self.adverse.devoile(num, b, coule) => Ok(()),
            _ => Err(Fin::MenuReseau(Raison::Perdu)),
        }
    }

    /// Tire sur la case du viseur. En réseau, le serveur juge.
    fn tire_adverse(&mut self) -> Suite<Tir> {
        let case = self.y as usize * 10 + self.x as usize;
        if self.lien.is_none() {
            return Ok(self.adverse.tire(case));
        }
        if self.adverse.tirs[case] != Etat::PasJoue {
            return Ok(Tir::Refuse);
        }
        let donnees = format!("{}{}", self.x, self.y);
        self.lien().dit('T', &donnees);
        let m = self.attend_message('T')?;
        let tir = match (m.chiffre(2), m.chiffre(3)) {
            (Some(0), _) => Tir::Eau,
            (Some(1), _) => Tir::Touche,
            (Some(2), Some(num)) => Tir::Coule(num as usize),
            _ => return Err(Fin::MenuReseau(Raison::Perdu)),
        };
        self.adverse.note(case, tir);
        if let Tir::Coule(num) = tir {
            self.devoile(&m, num, 4, true)?;
        }
        Ok(tir)
    }

    /// Case jouée par l'ordinateur ou par l'adversaire.
    fn choisit_adverse(&mut self) -> Suite<usize> {
        if self.lien.is_none() {
            return Ok(self.ordi.choisit(&mut self.alea));
        }
        let m = self.attend_message('O')?;
        match (m.chiffre(0), m.chiffre(1)) {
            (Some(x), Some(y)) => Ok(y as usize * 10 + x as usize),
            _ => Err(Fin::MenuReseau(Raison::Perdu)),
        }
    }

    /// Attend un message de ce type. Ignore les autres, sauf une erreur.
    fn attend_message(&mut self, type_: char) -> Suite<Message> {
        loop {
            self.trame()?;
            while let Some(m) = self.lien().prend() {
                if m.type_ == type_ {
                    return Ok(m);
                }
                if m.type_ == 'E' {
                    return Err(Fin::MenuReseau(match m.donnees.as_str() {
                        "3" => Raison::Code,
                        "7" => Raison::Plein,
                        _ => Raison::Refus,
                    }));
                }
            }
            self.verifie_lien()?;
            self.stop_frappe()?;
        }
    }

    fn stop_frappe(&mut self) -> Suite {
        match self.machine.touche() {
            Some(STOP) => Err(self.fin_stop()),
            _ => Ok(()),
        }
    }

    /// Quitte la partie si l'adversaire est parti ou si la liaison est coupée.
    fn verifie_lien(&self) -> Suite {
        match &self.lien {
            Some(l) if l.parti => Err(Fin::MenuReseau(Raison::Parti)),
            Some(l) if l.perdu() => Err(Fin::MenuReseau(Raison::Perdu)),
            _ => Ok(()),
        }
    }

    /// Pendant une action du joueur. L'écran de fin informe sans quitter.
    fn surveille_lien(&mut self) -> Suite {
        let Some(lien) = &self.lien else { return Ok(()) };
        if !lien.fini {
            return self.verifie_lien();
        }
        if (lien.parti || lien.perdu()) && self.informe < 2 {
            self.informe = 2;
            self.message(t::PARTI);
        } else if lien.encore && self.informe == 0 {
            self.informe = 1;
            self.message(t::ENCORE);
        }
        Ok(())
    }
}

/// Lettres et chiffres, et « . - : » pour l'adresse.
fn car_permis(c: u8, adresse: bool) -> bool {
    c.is_ascii_uppercase() || c.is_ascii_digit() || adresse && b".-:".contains(&c)
}
