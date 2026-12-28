//! Voix 1 du SID, le circuit sonore du C64 : oscillateur, bruit et enveloppe.

/// Fréquence du C64 PAL.
const HORLOGE: f64 = 985_248.0;
/// Cycles entre deux pas de l'enveloppe, pour les 16 vitesses.
const VITESSES: [f64; 16] = [
    9.0, 32.0, 63.0, 95.0, 149.0, 220.0, 267.0, 313.0, 392.0, 977.0, 1954.0, 3126.0, 3907.0, 11720.0, 19532.0,
    31251.0,
];

#[derive(Clone, Copy, PartialEq)]
enum Phase {
    Attaque,
    Declin,
    Relachement,
}

pub struct Sid {
    cycles: f64, // par échantillon
    frequence: u16,
    controle: u8,
    ad: u8,
    sr: u8,
    accumulateur: f64, // 24 bits
    bruit: u32,        // 23 bits
    phase: Phase,
    niveau: u8,
    attente: f64,
    lisse: f32,
}

impl Sid {
    pub fn new(echantillons: u32) -> Self {
        Sid {
            cycles: HORLOGE / echantillons as f64,
            frequence: 0,
            controle: 0,
            ad: 0,
            sr: 0,
            accumulateur: 0.0,
            bruit: 0x7ffff8,
            phase: Phase::Relachement,
            niveau: 0,
            attente: 0.0,
            lisse: 0.0,
        }
    }

    pub fn frequence(&mut self, valeur: u16) {
        self.frequence = valeur;
    }

    /// Attaque et déclin, puis maintien et relâchement.
    pub fn enveloppe(&mut self, ad: u8, sr: u8) {
        (self.ad, self.sr) = (ad, sr);
    }

    /// Bit 0 : début ou fin de la note. Bits 4 à 7 : forme d'onde.
    pub fn controle(&mut self, valeur: u8) {
        if valeur & 1 > self.controle & 1 {
            self.phase = Phase::Attaque;
        } else if valeur & 1 == 0 {
            self.phase = Phase::Relachement;
        }
        self.controle = valeur;
    }

    fn avance_enveloppe(&mut self) {
        let vitesse = match self.phase {
            Phase::Attaque => self.ad >> 4,
            Phase::Declin => self.ad & 15,
            Phase::Relachement => self.sr & 15,
        };
        // Le déclin et le relâchement ralentissent quand le niveau baisse.
        let frein = match (self.phase, self.niveau) {
            (Phase::Attaque, _) | (_, 94..) => 1.0,
            (_, 55..) => 2.0,
            (_, 27..) => 4.0,
            (_, 15..) => 8.0,
            (_, 7..) => 16.0,
            _ => 30.0,
        };
        self.attente += 1.0;
        if self.attente < VITESSES[vitesse as usize] * frein {
            return;
        }
        self.attente = 0.0;
        match self.phase {
            Phase::Attaque => {
                self.niveau = self.niveau.saturating_add(1);
                if self.niveau == 255 {
                    self.phase = Phase::Declin;
                }
            }
            Phase::Declin if self.niveau <= (self.sr >> 4) * 17 => {}
            _ => self.niveau = self.niveau.saturating_sub(1),
        }
    }

    /// Échantillon suivant, de -1 à 1.
    pub fn echantillon(&mut self) -> f32 {
        for _ in 0..self.cycles.round() as u32 {
            self.avance_enveloppe();
        }
        let avant = self.accumulateur;
        self.accumulateur += self.frequence as f64 * self.cycles;
        // Le bruit avance chaque fois que le bit 19 passe à 1.
        let pas = |a: f64| ((a + 524_288.0) / 1_048_576.0) as u32;
        for _ in pas(avant)..pas(self.accumulateur) {
            let bit = (self.bruit >> 22 ^ self.bruit >> 17) & 1;
            self.bruit = (self.bruit << 1 | bit) & 0x7fffff;
        }
        self.accumulateur %= 16_777_216.0;

        let position = (self.accumulateur / 16_777_216.0) as f32;
        let onde = match self.controle >> 4 {
            1 => 1.0 - 4.0 * (position - 0.5).abs(),
            2 => 2.0 * position - 1.0,
            4 => if position < 0.5 { 1.0 } else { -1.0 },
            8 => {
                let n = self.bruit;
                let bits = [22, 20, 16, 13, 11, 7, 4, 2].iter().fold(0, |v, b| v << 1 | (n >> b & 1));
                bits as f32 / 127.5 - 1.0
            }
            _ => 0.0,
        };
        // Filtre doux, comme la sortie audio du C64.
        self.lisse += (onde * self.niveau as f32 / 255.0 - self.lisse) * 0.7;
        self.lisse * 0.3
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn note_et_silence() {
        let mut sid = Sid::new(48_000);
        sid.enveloppe(0x00, 0xa4);
        sid.frequence(17 * 256 + 103); // do, 262 Hz
        sid.controle(0x41);
        let onde: Vec<f32> = (0..48_000).map(|_| sid.echantillon()).collect();
        let montees = onde.windows(2).filter(|w| w[0] <= 0.0 && w[1] > 0.0).count();
        assert!((260..=263).contains(&montees), "{montees} Hz");
        assert!(onde.iter().all(|v| v.abs() <= 0.31));
        sid.controle(0x40);
        let fin = (0..48_000).map(|_| sid.echantillon()).last().unwrap();
        assert!(fin.abs() < 0.001, "le son ne s'arrête pas : {fin}");
    }
}
