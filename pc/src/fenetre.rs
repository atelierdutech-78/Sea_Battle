//! Fenêtre, clavier, manette et son du PC.

use std::cell::RefCell;
use std::collections::VecDeque;
use std::path::{Path, PathBuf};
use std::rc::Rc;
use std::sync::{Arc, Mutex};

use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use gilrs::{Axis, Button, Gilrs};
use minifb::{InputCallback, Key, KeyRepeat, Scale, ScaleMode, Window, WindowOptions};

use crate::ecran::{Ecran, HAUTEUR, LARGEUR};
use crate::jeu::Machine;
use crate::records::NOM_FICHIER;
use crate::saisie::*;
use crate::son::Puces;

const TOUCHES_MAX: usize = 10; // comme la file du C64
const IMAGES: usize = 50; // par seconde, comme un C64 PAL

type File = Rc<RefCell<VecDeque<u8>>>;
type PucesPartagees = Arc<Mutex<Puces>>;

/// Reçoit les caractères : la disposition du clavier est respectée.
struct Clavier {
    file: File,
    shift: [bool; 2],
}

impl InputCallback for Clavier {
    fn add_char(&mut self, code: u32) {
        let Some(c) = char::from_u32(code) else { return };
        // Chiffres d'un clavier AZERTY, sans SHIFT.
        let c = match c {
            '&' => '1',
            'é' => '2',
            '"' => '3',
            '\'' => '4',
            '(' => '5',
            '§' => '6',
            'è' => '7',
            '_' | '!' => '8',
            'ç' => '9',
            'à' => '0',
            c => c.to_ascii_uppercase(),
        };
        if c.is_ascii_uppercase() && self.shift.contains(&true) {
            ajoute(&self.file, c as u8 + 0x80);
        } else if c.is_ascii_graphic() {
            ajoute(&self.file, c as u8);
        }
    }

    fn set_key_state(&mut self, touche: Key, appuyee: bool) {
        match touche {
            Key::LeftShift => self.shift[0] = appuyee,
            Key::RightShift => self.shift[1] = appuyee,
            _ => {}
        }
    }
}

fn ajoute(file: &File, touche: u8) {
    let mut file = file.borrow_mut();
    if file.len() < TOUCHES_MAX {
        file.push_back(touche);
    }
}

/// Centre l'écran, de taille (le, he), dans une image de la forme de la fenêtre, et rend la taille de l'image.
/// Les marges ont la couleur du fond. Celles de minifb ont un contour noir sur Windows.
fn avec_marges(ecran: &[u32], (le, he): (usize, usize), (l, h): (usize, usize), fond: u32, image: &mut Vec<u32>) -> (usize, usize) {
    let (l, h) = (l.max(1), h.max(1));
    // Une fenêtre très plate ou très étroite déforme l'écran, au lieu de demander une image énorme.
    let largeur = (he * l).div_ceil(h).clamp(le, 8 * le);
    let hauteur = (le * h).div_ceil(l).clamp(he, 8 * he);
    let (gauche, haut) = ((largeur - le) / 2, (hauteur - he) / 2);
    image.clear();
    image.resize(largeur * hauteur, fond);
    for (y, ligne) in ecran.chunks_exact(le).enumerate() {
        let debut = (haut + y) * largeur + gauche;
        image[debut..debut + le].copy_from_slice(ligne);
    }
    (largeur, hauteur)
}

pub struct Fenetre {
    fenetre: Window,
    ecran: Vec<u32>,
    image: Vec<u32>, // écran et marges
    touches: File,
    manettes: Option<Gilrs>,
    puces: PucesPartagees,
    _son: Option<cpal::Stream>,
}

impl Fenetre {
    pub fn ouvre() -> Result<Self, minifb::Error> {
        let options = WindowOptions {
            resize: true,
            scale: Scale::X2,
            scale_mode: ScaleMode::Stretch, // voir avec_marges
            ..WindowOptions::default()
        };
        let mut fenetre = Window::new("Sea Battle", LARGEUR, HAUTEUR, options)?;
        #[cfg(windows)]
        met_icone(fenetre.get_window_handle());
        fenetre.set_target_fps(IMAGES);
        let touches = File::default();
        fenetre.set_input_callback(Box::new(Clavier { file: touches.clone(), shift: [false; 2] }));
        // Sans carte son ou sans manette, le jeu continue.
        let (puces, son) = match ouvre_son() {
            Ok((puces, son)) => (puces, Some(son)),
            Err(e) => {
                eprintln!("Pas de son : {e}");
                (Arc::new(Mutex::new(Puces::new(44_100))), None)
            }
        };
        let manettes = Gilrs::new().ok();
        Ok(Fenetre { fenetre, ecran: Vec::new(), image: Vec::new(), touches, manettes, puces, _son: son })
    }
}

/// Donne à la fenêtre et à la barre des tâches l'icône mise dans le programme par build.rs.
#[cfg(windows)]
fn met_icone(fenetre: *mut std::ffi::c_void) {
    use std::ffi::c_void;
    #[link(name = "kernel32")]
    extern "system" {
        fn GetModuleHandleW(nom: *const u16) -> *mut c_void;
    }
    #[link(name = "user32")]
    extern "system" {
        fn GetSystemMetrics(numero: i32) -> i32;
        fn LoadImageW(module: *mut c_void, nom: *const u16, genre: u32, l: i32, h: i32, options: u32) -> *mut c_void;
        fn SendMessageW(fenetre: *mut c_void, message: u32, w: usize, l: isize) -> isize;
    }
    const WM_SETICON: u32 = 0x80;
    const IMAGE_ICON: u32 = 1;
    // Petite icône : SM_CXSMICON, SM_CYSMICON. Grande icône : SM_CXICON, SM_CYICON.
    for (genre, l, h) in [(0, 49, 50), (1, 11, 12)] {
        // SAFETY : la fenêtre existe, et l'icône numéro 1 reste chargée jusqu'à la fin du programme.
        unsafe {
            let icone = LoadImageW(GetModuleHandleW(std::ptr::null()), 1 as *const u16, IMAGE_ICON,
                                   GetSystemMetrics(l), GetSystemMetrics(h), 0);
            if !icone.is_null() {
                SendMessageW(fenetre, WM_SETICON, genre, icone as isize);
            }
        }
    }
}

fn ouvre_son() -> Result<(PucesPartagees, cpal::Stream), Box<dyn std::error::Error>> {
    let sortie = cpal::default_host().default_output_device().ok_or("aucune sortie audio")?;
    let choix = sortie.default_output_config()?;
    let format = choix.sample_format();
    let config: cpal::StreamConfig = choix.into();
    let puces = Arc::new(Mutex::new(Puces::new(config.sample_rate)));
    let flux = match format {
        cpal::SampleFormat::F32 => flux::<f32>(&sortie, config, puces.clone()),
        cpal::SampleFormat::I16 => flux::<i16>(&sortie, config, puces.clone()),
        cpal::SampleFormat::U16 => flux::<u16>(&sortie, config, puces.clone()),
        cpal::SampleFormat::I32 => flux::<i32>(&sortie, config, puces.clone()),
        f => return Err(format!("format audio inconnu : {f}").into()),
    }?;
    flux.play()?;
    Ok((puces, flux))
}

fn flux<T: cpal::SizedSample + cpal::FromSample<f32>>(
    sortie: &cpal::Device,
    config: cpal::StreamConfig,
    puces: PucesPartagees,
) -> Result<cpal::Stream, cpal::Error> {
    let voies = config.channels as usize;
    let remplit = move |donnees: &mut [T], _: &cpal::OutputCallbackInfo| {
        let mut puces = puces.lock().unwrap_or_else(|e| e.into_inner());
        for voix in donnees.chunks_mut(voies) {
            let [gauche, droite] = puces.echantillon();
            if let [seule] = voix {
                *seule = T::from_sample((gauche + droite) / 2.0);
                continue;
            }
            for (n, sortie) in voix.iter_mut().enumerate() {
                *sortie = T::from_sample(if n % 2 == 0 { gauche } else { droite });
            }
        }
    };
    sortie.build_output_stream(config, remplit, |e| eprintln!("Son : {e}"), None)
}

impl Machine for Fenetre {
    fn trame(&mut self, ecran: &Ecran) -> bool {
        let taille = ecran.dessine(&mut self.ecran);
        let (largeur, hauteur) =
            avec_marges(&self.ecran, taille, self.fenetre.get_size(), ecran.fond(), &mut self.image);
        if self.fenetre.update_with_buffer(&self.image, largeur, hauteur).is_err() || !self.fenetre.is_open() {
            return false;
        }
        for (touche, code, repete) in [
            (Key::Up, HAUT, true),
            (Key::Down, BAS, true),
            (Key::Left, GAUCHE, true),
            (Key::Right, DROITE, true),
            (Key::Backspace, EFFACE, true),
            (Key::Delete, EFFACE, true),
            (Key::Enter, RETURN, false),
            (Key::NumPadEnter, RETURN, false),
            (Key::Space, b' ', false),
            (Key::Escape, STOP, false),
            (Key::F1, FONCTIONS[0], false),
            (Key::F2, FONCTIONS[1], false),
            (Key::F3, FONCTIONS[2], false),
            (Key::F4, FONCTIONS[3], false),
            (Key::F5, FONCTIONS[4], false),
            (Key::F6, FONCTIONS[5], false),
        ] {
            let repetition = if repete { KeyRepeat::Yes } else { KeyRepeat::No };
            if self.fenetre.is_key_pressed(touche, repetition) {
                ajoute(&self.touches, code);
            }
        }
        true
    }

    fn touche(&mut self) -> Option<u8> {
        self.touches.borrow_mut().pop_front()
    }

    fn vide_touches(&mut self) {
        self.touches.borrow_mut().clear();
    }

    /// Croix ou stick gauche ; tous les boutons de façade servent de feu.
    fn joystick(&mut self) -> u8 {
        let Some(manettes) = &mut self.manettes else { return 0 };
        while manettes.next_event().is_some() {}
        let mut etat = 0;
        for (_, m) in manettes.gamepads() {
            let (x, y) = (m.value(Axis::LeftStickX), m.value(Axis::LeftStickY));
            let bouton = |b| m.is_pressed(b);
            for (bit, actif) in [
                (JOY_HAUT, bouton(Button::DPadUp) || y > 0.5),
                (JOY_BAS, bouton(Button::DPadDown) || y < -0.5),
                (JOY_GAUCHE, bouton(Button::DPadLeft) || x < -0.5),
                (JOY_DROITE, bouton(Button::DPadRight) || x > 0.5),
                (JOY_FEU, [Button::South, Button::East, Button::North, Button::West].into_iter().any(bouton)),
            ] {
                if actif {
                    etat |= bit;
                }
            }
        }
        etat
    }

    fn choisit_fichier(&mut self, ecrit: bool, titre: &str, depart: Option<&Path>) -> Option<PathBuf> {
        let mut dialogue = rfd::FileDialog::new().set_title(titre).set_parent(&self.fenetre);
        if let Some(dossier) = depart.and_then(Path::parent).filter(|d| d.is_dir()) {
            dialogue = dialogue.set_directory(dossier);
        }
        if !ecrit {
            return dialogue.pick_file();
        }
        let nom = depart.and_then(Path::file_name).map_or(NOM_FICHIER.into(), |n| n.to_string_lossy());
        dialogue.set_file_name(nom).save_file()
    }

    fn puces(&mut self, change: &mut dyn FnMut(&mut Puces)) {
        change(&mut self.puces.lock().unwrap_or_else(|e| e.into_inner()));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn marges_sans_trait() {
        let mut ecran = vec![7; LARGEUR * HAUTEUR];
        ecran[LARGEUR + 1] = 9;
        let mut image = Vec::new();
        for (fenetre, taille) in [
            ((768, 544), (384, 272)),
            ((1920, 1080), (484, 272)),
            ((600, 1200), (384, 768)),
            ((0, 0), (384, 384)),
            ((5000, 1), (8 * LARGEUR, 272)),
        ] {
            let (l, h) = avec_marges(&ecran, (LARGEUR, HAUTEUR), fenetre, 7, &mut image);
            assert_eq!((l, h), taille);
            assert_eq!(image.len(), l * h);
            assert_eq!(image.iter().filter(|&&c| c != 7).count(), 1);
            assert_eq!(image[((h - HAUTEUR) / 2 + 1) * l + (l - LARGEUR) / 2 + 1], 9);
        }
    }
}
