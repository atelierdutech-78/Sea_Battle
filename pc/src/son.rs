//! Effets sonores du thème C64 : les mêmes étapes que sur le C64, une étape dure quelques trames.
//! Le thème Amiga a ses effets et sa musique dans `paula`, le thème Amstrad dans `ay`.

use crate::ay::Ay;
use crate::paula::Paula;
use crate::sid::Sid;

/// Les trois circuits sonores. Le thème choisit celui qui joue.
pub struct Puces {
    pub sid: Sid,
    pub paula: Paula,
    pub ay: Ay,
}

impl Puces {
    pub fn new(echantillons: u32) -> Self {
        Puces { sid: Sid::new(echantillons), paula: Paula::new(echantillons), ay: Ay::new(echantillons) }
    }

    /// Échantillon suivant, à gauche et à droite.
    pub fn echantillon(&mut self) -> [f32; 2] {
        let centre = self.sid.echantillon() + self.ay.echantillon();
        self.paula.echantillon().map(|v| (v + centre).clamp(-1.0, 1.0))
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Effet {
    Pose,
    Refus,
    Eau,
    Touche,
    Coule,
    Gagne,
    Perdu,
}

/// Trames, fréquence (bas, haut), contrôle, pente de l'octet haut par trame.
/// Contrôle : $11 triangle, $21 dents de scie, $41 carré, $81 bruit ; bit 0 à 0 = relâchement.
type Etape = (u8, u8, u8, u8, i8);

struct Son {
    ad: u8,
    sr: u8,
    etapes: &'static [Etape],
}

fn son(effet: Effet) -> Son {
    let (ad, sr, etapes): (u8, u8, &[Etape]) = match effet {
        Effet::Pose => (0x00, 0xa4, &[
            (3, 103, 17, 0x41, 0), (2, 103, 17, 0x40, 0), (5, 19, 26, 0x41, 0), (2, 19, 26, 0x40, 0),
        ]),
        Effet::Refus => (0x00, 0xa4, &[(8, 39, 6, 0x21, 0), (6, 39, 6, 0x20, 0)]),
        Effet::Eau => (0x24, 0x68, &[(18, 0, 70, 0x81, -3), (20, 0, 16, 0x80, 0)]),
        Effet::Touche => (0x00, 0xf9, &[(8, 0, 30, 0x81, -2), (30, 0, 12, 0x80, 0)]),
        Effet::Coule => (0x00, 0xf9, &[
            (10, 0, 34, 0x81, -2), (14, 0, 10, 0x81, 0), (26, 0, 30, 0x21, -1), (20, 0, 4, 0x20, 0),
        ]),
        Effet::Gagne => (0x08, 0xa6, &[
            (7, 103, 17, 0x41, 0), (2, 103, 17, 0x40, 0), (7, 237, 21, 0x41, 0), (2, 237, 21, 0x40, 0),
            (7, 19, 26, 0x41, 0), (2, 19, 26, 0x40, 0), (12, 206, 34, 0x41, 0), (2, 206, 34, 0x40, 0),
            (7, 19, 26, 0x41, 0), (2, 19, 26, 0x40, 0), (24, 206, 34, 0x41, 0), (18, 206, 34, 0x40, 0),
        ]),
        Effet::Perdu => (0x08, 0xa6, &[
            (12, 10, 13, 0x41, 0), (2, 10, 13, 0x40, 0), (12, 89, 10, 0x41, 0), (2, 89, 10, 0x40, 0),
            (30, 179, 8, 0x41, 0), (18, 179, 8, 0x40, 0),
        ]),
    };
    Son { ad, sr, etapes }
}

/// Joue un effet à la fois : un nouvel effet remplace l'effet en cours.
#[derive(Default)]
pub struct Lecteur {
    etapes: &'static [Etape],
    reste: u8,
    basse: u8,
    haute: u8,
    pente: i8,
}

impl Lecteur {
    pub fn joue(&mut self, effet: Effet, sid: &mut Sid) {
        let son = son(effet);
        sid.controle(0);
        sid.enveloppe(son.ad, son.sr);
        self.etapes = son.etapes;
        self.reste = 1; // première étape à la prochaine trame
        self.pente = 0;
    }

    pub fn coupe(&mut self, sid: &mut Sid) {
        self.reste = 0;
        sid.controle(0);
    }

    /// Avance d'une trame.
    pub fn trame(&mut self, sid: &mut Sid) {
        if self.reste == 0 {
            return;
        }
        self.reste -= 1;
        if self.reste > 0 {
            self.haute = self.haute.wrapping_add_signed(self.pente);
            sid.frequence(u16::from_le_bytes([self.basse, self.haute]));
        } else if let [(trames, basse, haute, controle, pente), suite @ ..] = self.etapes {
            (self.reste, self.basse, self.haute, self.pente) = (*trames, *basse, *haute, *pente);
            self.etapes = suite;
            sid.frequence(u16::from_le_bytes([*basse, *haute]));
            sid.controle(*controle);
        } else {
            sid.controle(0);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn chaque_effet_finit() {
        for effet in [Effet::Pose, Effet::Refus, Effet::Eau, Effet::Touche, Effet::Coule, Effet::Gagne, Effet::Perdu] {
            let mut sid = Sid::new(44_100);
            let mut lecteur = Lecteur::default();
            lecteur.joue(effet, &mut sid);
            let (mut trames, mut fort) = (0, 0f32);
            while lecteur.reste > 0 {
                lecteur.trame(&mut sid);
                (0..882).for_each(|_| fort = fort.max(sid.echantillon().abs()));
                trames += 1;
            }
            assert!((10..150).contains(&trames), "{effet:?} : {trames} trames");
            assert!(fort > 0.05, "{effet:?} est muet");
        }
    }
}
