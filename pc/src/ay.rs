//! Son du thème Amstrad : le circuit AY-3-8912, les effets et la musique du titre.
//!
//! `Ay` produit le son. `Partition` lit les notes, une fois par trame, comme Amstrad/son.asm.

use crate::donnees_amstrad::{Note, EFFETS, INSTRUMENTS, MUSIQUE, PERIODES};
use crate::son::Effet;

const VOIES: usize = 3;
/// Horloge du CPC, divisée par 8 : une demi-période de note dure `periode` pas.
const PAS: f64 = 1_000_000.0 / 8.0;
const FORCE: f32 = 0.35;
/// Volume de chaque niveau : l'échelle est logarithmique.
const VOLUMES: [f32; 16] = [
    0.0, 0.014, 0.021, 0.029, 0.042, 0.062, 0.085, 0.137, 0.169, 0.265, 0.353, 0.45, 0.57, 0.687, 0.848, 1.0,
];

// Drapeaux d'une trame d'instrument.
const BRUIT: u8 = 0x10;
const SON: u8 = 0x20;
const GLISSE: u8 = 0x40;

#[derive(Clone, Copy, Default)]
struct Voie {
    periode: u16,
    compte: u16,
    haut: bool,
    son: bool,
    bruit: bool,
    volume: u8,
}

pub struct Ay {
    pas: f64, // par échantillon
    avance: f64,
    voies: [Voie; VOIES],
    periode_bruit: u8,
    compte_bruit: u16,
    hasard: u32, // 17 bits
    dernier: f32,
}

impl Ay {
    pub fn new(echantillons: u32) -> Self {
        Ay {
            pas: PAS / echantillons as f64,
            avance: 0.0,
            voies: Default::default(),
            periode_bruit: 0,
            compte_bruit: 0,
            hasard: 1,
            dernier: 0.0,
        }
    }

    fn coupe(&mut self) {
        self.voies.iter_mut().for_each(|v| (v.son, v.bruit, v.volume) = (false, false, 0));
    }

    fn avance(&mut self) -> f32 {
        self.compte_bruit += 1;
        if self.compte_bruit >= 2 * self.periode_bruit.max(1) as u16 {
            self.compte_bruit = 0;
            self.hasard = self.hasard >> 1 | ((self.hasard ^ self.hasard >> 3) & 1) << 16;
        }
        let bruit = self.hasard & 1 == 1;
        let mut total = 0.0;
        for v in self.voies.iter_mut() {
            v.compte += 1;
            if v.compte >= v.periode.max(1) {
                (v.compte, v.haut) = (0, !v.haut);
            }
            if v.son || v.bruit {
                let ouvert = (v.haut || !v.son) && (bruit || !v.bruit);
                total += if ouvert { 0.5 } else { -0.5 } * VOLUMES[v.volume as usize];
            }
        }
        total
    }

    /// Échantillon suivant : la moyenne des pas du circuit, pour adoucir les fronts.
    pub fn echantillon(&mut self) -> f32 {
        self.avance += self.pas;
        let nombre = self.avance as usize;
        self.avance -= nombre as f64;
        if nombre > 0 {
            self.dernier = (0..nombre).map(|_| self.avance()).sum::<f32>() / nombre as f32 * FORCE;
        }
        self.dernier
    }
}

#[derive(Clone, Copy, Default)]
struct Voix {
    notes: &'static [Note],
    suivante: usize,
    reste: u8,
    instrument: &'static [(u8, u8)],
    periode: u16,
}

#[derive(Default)]
pub struct Partition {
    voix: [Voix; VOIES],
    musique: bool,
}

impl Partition {
    pub fn en_musique(&self) -> bool {
        self.musique
    }

    pub fn joue(&self) -> bool {
        self.voix.iter().any(|v| !v.notes.is_empty())
    }

    pub fn lance_musique(&mut self) {
        self.musique = true;
        self.voix = MUSIQUE.map(|notes| Voix { notes, reste: 1, ..Voix::default() });
    }

    /// Un effet prend les trois voix.
    pub fn lance_effet(&mut self, effet: Effet) {
        self.voix = Default::default();
        for (voix, notes) in self.voix.iter_mut().zip(EFFETS[effet as usize]) {
            *voix = Voix { notes, reste: 1, ..Voix::default() };
        }
    }

    pub fn coupe(&mut self, ay: &mut Ay) {
        *self = Self::default();
        ay.coupe();
    }

    /// Avance d'une trame.
    pub fn trame(&mut self, ay: &mut Ay) {
        ay.coupe();
        for (n, voix) in self.voix.iter_mut().enumerate().filter(|(_, v)| !v.notes.is_empty()) {
            voix.reste -= 1;
            if voix.reste == 0 {
                if voix.suivante == voix.notes.len() {
                    if !self.musique {
                        *voix = Voix::default();
                        continue;
                    }
                    voix.suivante = 0;
                }
                let (trames, instrument, hauteur) = voix.notes[voix.suivante];
                voix.suivante += 1;
                voix.reste = trames;
                if instrument > 0 {
                    voix.instrument = INSTRUMENTS[instrument as usize - 1];
                    voix.periode = PERIODES[hauteur as usize];
                }
            }
            let [(drapeaux, valeur), suite @ ..] = voix.instrument else { continue }; // instrument fini
            voix.instrument = suite;
            if drapeaux & BRUIT != 0 {
                ay.periode_bruit = valeur & 31;
            }
            if drapeaux & GLISSE != 0 {
                let periode = voix.periode as i32 + *valeur as i8 as i32;
                voix.periode = if (0..4096).contains(&periode) { periode as u16 } else { 4095 };
            }
            let v = &mut ay.voies[n];
            (v.son, v.bruit, v.volume) = (drapeaux & SON != 0, drapeaux & BRUIT != 0, drapeaux & 15);
            v.periode = voix.periode;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Joue une trame de 1/50 s et rend l'amplitude.
    fn trame(p: &mut Partition, ay: &mut Ay) -> f32 {
        p.trame(ay);
        (0..882).fold(0.0, |fort: f32, _| fort.max(ay.echantillon().abs()))
    }

    #[test]
    fn hauteur_d_une_note() {
        let mut ay = Ay::new(44_100);
        ay.voies[0] = Voie { periode: 142, son: true, volume: 15, ..Voie::default() }; // la 440
        let sons: Vec<f32> = (0..44_100).map(|_| ay.echantillon()).collect();
        let montees = sons.windows(2).filter(|s| s[0] <= 0.0 && s[1] > 0.0).count();
        assert!((438..=442).contains(&montees), "{montees} Hz");
    }

    #[test]
    fn chaque_effet_finit() {
        for effet in [Effet::Pose, Effet::Refus, Effet::Eau, Effet::Touche, Effet::Coule, Effet::Gagne, Effet::Perdu] {
            let (mut p, mut ay) = (Partition::default(), Ay::new(44_100));
            p.lance_effet(effet);
            let (mut trames, mut fort) = (0, 0f32);
            while p.joue() {
                fort = fort.max(trame(&mut p, &mut ay));
                trames += 1;
            }
            assert!((10..150).contains(&trames), "{effet:?} : {trames} trames");
            assert!((0.05..1.0).contains(&fort), "{effet:?} : force {fort}");
            assert!(trame(&mut p, &mut ay) < 0.001, "{effet:?} ne s'arrête pas");
        }
    }

    #[test]
    fn musique_en_boucle() {
        let (mut p, mut ay) = (Partition::default(), Ay::new(44_100));
        let duree: usize = MUSIQUE[0].iter().map(|n| n.0 as usize).sum();
        assert!(MUSIQUE.iter().all(|v| v.iter().map(|n| n.0 as usize).sum::<usize>() == duree));
        p.lance_musique();
        let forces: Vec<f32> = (0..2 * duree).map(|_| trame(&mut p, &mut ay)).collect();
        assert!(forces[duree..duree + 50].iter().any(|&f| f > 0.05), "la musique ne reprend pas");
        assert!(forces.iter().all(|&f| f < 1.0));
        p.coupe(&mut ay);
        assert!(trame(&mut p, &mut ay) < 0.001);
    }
}
