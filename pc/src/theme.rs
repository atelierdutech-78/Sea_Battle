//! Thèmes : le même jeu, dessiné autrement.
//!
//! Pour ajouter un thème : une entrée dans `Theme` et dans `THEMES`, son nom, puis son
//! dessin dans `Ecran::dessine`.

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum Theme {
    #[default]
    C64,
    Amiga,
    Amstrad,
}

/// Ordre du menu des réglages.
pub const THEMES: [Theme; 3] = [Theme::C64, Theme::Amiga, Theme::Amstrad];

impl Theme {
    /// Nom montré dans le menu, dans toutes les langues.
    pub fn nom(self) -> &'static str {
        match self {
            Theme::C64 => "C64",
            Theme::Amiga => "AMIGA",
            Theme::Amstrad => "AMSTRAD",
        }
    }

    pub fn suivant(self) -> Theme {
        let n = THEMES.iter().position(|&t| t == self).unwrap_or(0);
        THEMES[(n + 1) % THEMES.len()]
    }
}
