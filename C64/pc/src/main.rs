// Sans console sous Windows.
#![cfg_attr(windows, windows_subsystem = "windows")]

use bataille_navale::{fenetre::Fenetre, jeu::Jeu};

fn main() {
    let fenetre = match Fenetre::ouvre() {
        Ok(f) => f,
        Err(e) => {
            eprintln!("ERREUR : impossible d'ouvrir la fenêtre : {e}");
            std::process::exit(1);
        }
    };
    let mut jeu = Jeu::new(fenetre);
    // Adresse du serveur en option : bataille-navale 192.168.1.50:6464
    if let Some(adresse) = std::env::args().nth(1) {
        jeu.regle_adresse(&adresse);
    }
    jeu.lance();
}
