//! Clavier et joystick, comme sur le C64.
//!
//! Clavier  : curseurs ou W A S D, lettre A-J (ligne), chiffre 1-9 et 0 (colonne),
//!            SHIFT + A et SHIFT + D pour les lignes A et D,
//!            ESPACE = tourner, RETURN = valider, R = hasard, ECHAP = quitter,
//!            F1, F3, F5, F7 = choix du titre
//! Joystick : direction = déplacer, feu bref = valider,
//!            feu tenu + direction = orienter le bateau, ou changer de vue

/// Touches : codes PETSCII du C64. Une lettre avec SHIFT vaut son code + $80.
pub const HAUT: u8 = 0x91;
pub const BAS: u8 = 0x11;
pub const GAUCHE: u8 = 0x9d;
pub const DROITE: u8 = 0x1d;
pub const RETURN: u8 = 0x0d;
pub const EFFACE: u8 = 0x14;
pub const STOP: u8 = 0x03;
/// F1, F3, F5, F7.
pub const FONCTIONS: [u8; 4] = [0x85, 0x86, 0x87, 0x88];

/// Joystick : un bit par direction, et le feu.
pub const JOY_HAUT: u8 = 1;
pub const JOY_BAS: u8 = 2;
pub const JOY_GAUCHE: u8 = 4;
pub const JOY_DROITE: u8 = 8;
pub const JOY_FEU: u8 = 16;

const DELAI_PREMIER: u8 = 15; // trames avant la répétition
const DELAI_SUIVANT: u8 = 5;

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Action {
    Haut,
    Bas,
    Gauche,
    Droite,
    Valide,
    Tourne,
    Hasard,
    Ligne(u8),
    Colonne(u8),
    /// Feu tenu + direction. `premier` : premier geste depuis l'appui.
    Oriente { vertical: bool, premier: bool },
    Quitte,
    /// 0 à 3 pour F1, F3, F5, F7 : choix du titre.
    Fonction(usize),
}

impl Action {
    /// L'action demande de changer de vue. Feu tenu : seul le premier geste compte.
    pub fn change_vue(self) -> bool {
        matches!(self, Action::Tourne | Action::Oriente { premier: true, .. })
    }
}

/// Action d'une touche pendant la partie.
pub fn action(touche: u8) -> Option<Action> {
    Some(match touche {
        HAUT | b'W' => Action::Haut,
        BAS | b'S' => Action::Bas,
        GAUCHE | b'A' => Action::Gauche,
        DROITE | b'D' => Action::Droite,
        RETURN => Action::Valide,
        b' ' => Action::Tourne,
        b'R' => Action::Hasard,
        STOP => Action::Quitte,
        b'0' => Action::Colonne(9),
        b'1'..=b'9' => Action::Colonne(touche - b'1'),
        b'-' => Action::Colonne(5), // touche 6 d'un clavier AZERTY
        _ if FONCTIONS.contains(&touche) => Action::Fonction(FONCTIONS.iter().position(|&f| f == touche)?),
        _ => match touche & 0x7f {
            c @ b'A'..=b'J' => Action::Ligne(c - b'A'),
            _ => return None,
        },
    })
}

#[derive(Default)]
pub struct Joystick {
    direction: u8, // lue à la trame précédente
    delai: u8,
    feu: bool,
    oriente: bool, // le feu tenu a servi à orienter
}

impl Joystick {
    /// À appeler une fois par trame.
    pub fn lit(&mut self, etat: u8) -> Option<Action> {
        let direction = etat & 15;
        if etat & JOY_FEU != 0 {
            self.feu = true;
            let tenue = self.oriente && direction == self.direction;
            self.direction = direction; // évite un déplacement au relâchement
            if direction == 0 || tenue {
                return None;
            }
            self.delai = DELAI_PREMIER;
            let premier = !std::mem::replace(&mut self.oriente, true);
            return Some(Action::Oriente { vertical: direction & (JOY_HAUT | JOY_BAS) != 0, premier });
        }
        if std::mem::take(&mut self.feu) {
            let oriente = std::mem::take(&mut self.oriente);
            return (!oriente).then_some(Action::Valide);
        }
        if direction != self.direction {
            self.direction = direction;
            self.delai = DELAI_PREMIER;
        } else if direction == 0 {
            return None;
        } else {
            self.delai -= 1;
            if self.delai > 0 {
                return None;
            }
            self.delai = DELAI_SUIVANT;
        }
        match direction {
            0 => None,
            d if d & JOY_HAUT != 0 => Some(Action::Haut),
            d if d & JOY_BAS != 0 => Some(Action::Bas),
            d if d & JOY_GAUCHE != 0 => Some(Action::Gauche),
            _ => Some(Action::Droite),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn feu_bref_et_feu_tenu() {
        let mut j = Joystick::default();
        assert_eq!(j.lit(JOY_FEU), None);
        assert_eq!(j.lit(0), Some(Action::Valide));
        assert_eq!(j.lit(JOY_FEU), None);
        assert_eq!(j.lit(JOY_FEU | JOY_BAS), Some(Action::Oriente { vertical: true, premier: true }));
        assert_eq!(j.lit(JOY_FEU | JOY_BAS), None);
        assert_eq!(j.lit(JOY_FEU | JOY_DROITE), Some(Action::Oriente { vertical: false, premier: false }));
        assert_eq!(j.lit(JOY_DROITE), None, "le relâchement ne déplace pas");
    }

    #[test]
    fn repetition() {
        let mut j = Joystick::default();
        let n = (0..31).filter(|_| j.lit(JOY_HAUT) == Some(Action::Haut)).count();
        assert_eq!(n, 5); // trames 0, 15, 20, 25 et 30
    }

    #[test]
    fn lettres() {
        assert_eq!(action(b'A'), Some(Action::Gauche));
        assert_eq!(action(b'A' + 0x80), Some(Action::Ligne(0)));
        assert_eq!(action(b'J'), Some(Action::Ligne(9)));
        assert_eq!(action(b'K'), None);
        assert_eq!(action(0x86), Some(Action::Fonction(1)));
        assert_eq!(action(0x89), None); // F2
    }
}
