//! Son du thème Amiga : les quatre voies de Paula, les effets et la musique du titre.
//!
//! `Paula` joue les échantillons. `Partition` lit les notes, une fois par trame, comme Amiga/son.asm.

use crate::donnees_amiga::{Note, EFFETS, INSTRUMENTS, MUSIQUE, SONS};
use crate::son::Effet;

const VOIES: usize = 4;
/// Échantillons par seconde du do 2, la note 12.
const TAUX: f64 = 3_546_895.0 / 428.0;
const FORCE: f32 = 0.3;
/// Part de l'autre côté : au casque, une séparation complète fatigue.
const MELANGE: f32 = 0.4;

#[derive(Clone, Copy, Default)]
struct Voie {
    son: &'static [u8],
    position: f64,
    pas: f64,
    volume: f32,
}

pub struct Paula {
    echantillons: f64, // par seconde
    voies: [Voie; VOIES],
    filtre: f32,
    lisse: [f32; 2],
}

impl Paula {
    pub fn new(echantillons: u32) -> Self {
        // Filtre de sortie de l'Amiga 500 : 4,4 kHz environ.
        let filtre = 1.0 - (-std::f32::consts::TAU * 4400.0 / echantillons as f32).exp();
        Paula { echantillons: echantillons as f64, voies: Default::default(), filtre, lisse: [0.0; 2] }
    }

    fn note(&mut self, voie: usize, instrument: usize, volume: u8, note: u8) {
        let (debut, long) = INSTRUMENTS[instrument - 1];
        self.voies[voie] = Voie {
            son: &SONS[debut..debut + long],
            position: 0.0,
            pas: TAUX * ((note as f64 - 12.0) / 12.0).exp2() / self.echantillons,
            volume: volume as f32 / 64.0,
        };
    }

    fn coupe(&mut self) {
        self.voies = Default::default();
    }

    /// Échantillon suivant, à gauche et à droite. Les voies 0 et 3 sortent à gauche, 1 et 2 à droite.
    pub fn echantillon(&mut self) -> [f32; 2] {
        let mut cotes = [0.0; 2];
        for (n, voie) in self.voies.iter_mut().enumerate() {
            if let Some(&octet) = voie.son.get(voie.position as usize) {
                cotes[matches!(n, 1 | 2) as usize] += octet as i8 as f32 / 128.0 * voie.volume;
                voie.position += voie.pas;
            }
        }
        for (lisse, cote) in self.lisse.iter_mut().zip(cotes) {
            *lisse += (cote - *lisse) * self.filtre;
        }
        let [g, d] = self.lisse;
        [(g + MELANGE * d) * FORCE, (d + MELANGE * g) * FORCE]
    }
}

#[derive(Clone, Copy, Default)]
struct Voix {
    notes: &'static [Note],
    suivante: usize,
    reste: u8,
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
        self.voix = MUSIQUE.map(|notes| Voix { notes, suivante: 0, reste: 1 });
    }

    /// Une voix absente de l'effet continue son travail.
    pub fn lance_effet(&mut self, effet: Effet) {
        for (voix, notes) in self.voix.iter_mut().zip(EFFETS[effet as usize]) {
            *voix = Voix { notes, suivante: 0, reste: 1 };
        }
    }

    pub fn coupe(&mut self, paula: &mut Paula) {
        *self = Self::default();
        paula.coupe();
    }

    /// Avance d'une trame.
    pub fn trame(&mut self, paula: &mut Paula) {
        for (n, voix) in self.voix.iter_mut().enumerate().filter(|(_, v)| !v.notes.is_empty()) {
            voix.reste -= 1;
            if voix.reste > 0 {
                continue;
            }
            if voix.suivante == voix.notes.len() {
                if !self.musique {
                    *voix = Voix::default(); // l'échantillon finit seul
                    continue;
                }
                voix.suivante = 0;
            }
            let (trames, instrument, volume, note) = voix.notes[voix.suivante];
            voix.suivante += 1;
            voix.reste = trames;
            if instrument > 0 {
                paula.note(n, instrument as usize, volume, note);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Joue une trame de 1/50 s et rend l'amplitude.
    fn trame(p: &mut Partition, paula: &mut Paula) -> f32 {
        p.trame(paula);
        (0..882).fold(0.0, |fort: f32, _| paula.echantillon().iter().fold(fort, |f, v| f.max(v.abs())))
    }

    #[test]
    fn chaque_effet_finit() {
        for effet in [Effet::Pose, Effet::Refus, Effet::Eau, Effet::Touche, Effet::Coule, Effet::Gagne, Effet::Perdu] {
            let (mut p, mut paula) = (Partition::default(), Paula::new(44_100));
            p.lance_effet(effet);
            let (mut trames, mut fort) = (0, 0f32);
            while p.joue() {
                fort = fort.max(trame(&mut p, &mut paula));
                trames += 1;
            }
            assert!((10..150).contains(&trames), "{effet:?} : {trames} trames");
            assert!((0.05..1.0).contains(&fort), "{effet:?} : force {fort}");
            (0..100).for_each(|_| fort = trame(&mut p, &mut paula));
            assert!(fort < 0.01, "{effet:?} ne s'arrête pas");
        }
    }

    #[test]
    fn musique_en_boucle() {
        let (mut p, mut paula) = (Partition::default(), Paula::new(44_100));
        let duree: usize = MUSIQUE[0].iter().map(|n| n.0 as usize).sum();
        assert!(MUSIQUE.iter().all(|v| v.iter().map(|n| n.0 as usize).sum::<usize>() == duree));
        p.lance_musique();
        let forces: Vec<f32> = (0..2 * duree).map(|_| trame(&mut p, &mut paula)).collect();
        assert!(forces[duree..duree + 50].iter().any(|&f| f > 0.05), "la musique ne reprend pas");
        assert!(forces.iter().all(|&f| f < 1.0));
        p.coupe(&mut paula);
        (0..5).for_each(|_| _ = trame(&mut p, &mut paula));
        assert!(trame(&mut p, &mut paula) < 0.001);
    }
}
