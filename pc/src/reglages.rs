//! Réglages gardés après la fermeture : la langue, le thème, les sons, les animations,
//! et le dernier fichier de records choisi par le joueur.
//!
//! Le fichier a une ligne par réglage, par exemple « langue=FR » et « theme=AMIGA ».
//! Une ligne inconnue est ignorée : un réglage peut s'ajouter plus tard.

use std::path::{Path, PathBuf};

use crate::langues::CODES_LANGUES;
use crate::theme::{Theme, THEMES};

/// Sons et animations. La musique et les animations servent seulement aux thèmes Amiga et Amstrad.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Options {
    pub musique: bool,
    pub effets: bool,
    pub mer: bool,
    pub tirs: bool,
}

impl Default for Options {
    fn default() -> Self {
        Options { musique: true, effets: true, mer: true, tirs: true }
    }
}

impl Options {
    /// Nom dans le fichier, et valeur.
    fn table(&mut self) -> [(&'static str, &mut bool); 4] {
        [
            ("musique", &mut self.musique),
            ("effets", &mut self.effets),
            ("mer", &mut self.mer),
            ("tirs", &mut self.tirs),
        ]
    }
}

#[derive(Default)]
pub struct Reglages {
    pub langue: Option<usize>,
    pub theme: Option<Theme>,
    pub options: Options,
    /// Dernier fichier de records : la fenêtre de choix s'ouvre dans son dossier.
    pub records: Option<PathBuf>,
}

/// Place du fichier dans le dossier de l'utilisateur, selon le système.
pub fn fichier() -> Option<PathBuf> {
    let variable = |nom| std::env::var_os(nom).filter(|v| !v.is_empty()).map(PathBuf::from);
    let dossier = if cfg!(windows) {
        variable("APPDATA")?.join("Sea Battle")
    } else if cfg!(target_os = "macos") {
        variable("HOME")?.join("Library/Application Support/Sea Battle")
    } else {
        variable("XDG_CONFIG_HOME").or_else(|| Some(variable("HOME")?.join(".config")))?.join("sea-battle")
    };
    Some(dossier.join("settings.txt"))
}

impl Reglages {
    /// Un fichier absent ou abîmé donne les réglages de départ.
    pub fn lit(fichier: &Path) -> Self {
        let octets = std::fs::read(fichier).unwrap_or_default();
        let mut r = Reglages::default();
        for ligne in String::from_utf8_lossy(&octets).lines() {
            match ligne.trim().split_once('=') {
                Some(("langue", v)) => r.langue = CODES_LANGUES.iter().position(|&c| c == v),
                Some(("theme", v)) => r.theme = THEMES.into_iter().find(|t| t.nom() == v),
                Some(("records", v)) => r.records = Some(v.into()),
                Some((nom, v @ ("oui" | "non"))) => {
                    if let Some((_, option)) = r.options.table().into_iter().find(|o| o.0 == nom) {
                        *option = v == "oui";
                    }
                }
                _ => {}
            }
        }
        r
    }

    pub fn ecrit(&self, fichier: &Path) -> std::io::Result<()> {
        let mut texte = String::new();
        if let Some(langue) = self.langue {
            texte += &format!("langue={}\n", CODES_LANGUES[langue]);
        }
        if let Some(theme) = self.theme {
            texte += &format!("theme={}\n", theme.nom());
        }
        let mut options = self.options;
        for (nom, active) in options.table() {
            texte += &format!("{nom}={}\n", if *active { "oui" } else { "non" });
        }
        // Un chemin qui n'est pas du texte n'est pas gardé.
        if let Some(records) = self.records.as_ref().and_then(|r| r.to_str()) {
            texte += &format!("records={records}\n");
        }
        if let Some(dossier) = fichier.parent() {
            std::fs::create_dir_all(dossier)?;
        }
        std::fs::write(fichier, texte)
    }
}
