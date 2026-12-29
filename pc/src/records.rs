//! Tableau de records : les 48 dernières parties, dans l'ordre où elles ont été jouées.
//!
//! Le fichier est le même sur C64, Amiga et PC :
//!   0-3  « BNR1 »
//!   4-5  nombre de parties jouées depuis le début, octet fort en premier
//!   6    nombre de parties dans le fichier, 48 au plus
//!   7    somme des octets 4 à 6 et de toutes les parties, modulo 256
//! puis 16 octets par partie :
//!   0-7  nom de l'adversaire, complété par des 0
//!   8    1 = gagnée    9 = tirs du joueur    10 = minutes    11 = secondes
//!   12   1 = en réseau, 0 = contre l'ordinateur    13-15 = 0

use std::io;
use std::path::Path;
use std::time::Duration;

pub const MAX: usize = 48;
/// Nom proposé pour le fichier.
pub const NOM_FICHIER: &str = "BN-RECORDS";
const MARQUE: &[u8; 4] = b"BNR1";
const ENTETE: usize = 8;
const TAILLE: usize = 16;
const NOM: usize = 8;

#[derive(Clone, Debug, PartialEq)]
pub struct Partie {
    /// Nom de l'adversaire en réseau. None = l'ordinateur.
    pub adversaire: Option<String>,
    pub gagnee: bool,
    pub tirs: u8,
    pub minutes: u8,
    pub secondes: u8,
}

impl Partie {
    pub fn new(adversaire: Option<&str>, gagnee: bool, tirs: usize, duree: Duration) -> Self {
        let secondes = duree.as_secs().min(99 * 60 + 59);
        Partie {
            adversaire: adversaire.map(Into::into),
            gagnee,
            tirs: tirs as u8,
            minutes: (secondes / 60) as u8,
            secondes: (secondes % 60) as u8,
        }
    }

    fn octets(&self) -> [u8; TAILLE] {
        let mut o = [0; TAILLE];
        for (place, c) in o[..NOM].iter_mut().zip(self.adversaire.iter().flat_map(|n| n.bytes())) {
            *place = c;
        }
        o[8..13].copy_from_slice(&[
            self.gagnee as u8,
            self.tirs,
            self.minutes,
            self.secondes,
            self.adversaire.is_some() as u8,
        ]);
        o
    }

    fn lit(o: &[u8]) -> Option<Self> {
        let nom = o[..NOM].split(|&c| c == 0).next()?;
        let juste = o[8] < 2 && o[9] <= 100 && o[10] < 100 && o[11] < 60 && o[12] < 2;
        (juste && nom.iter().all(|c| (32..91).contains(c))).then(|| Partie {
            adversaire: (o[12] == 1).then(|| nom.iter().map(|&c| c as char).collect()),
            gagnee: o[8] == 1,
            tirs: o[9],
            minutes: o[10],
            secondes: o[11],
        })
    }
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Records {
    pub parties: Vec<Partie>,
    /// Parties jouées depuis le début, même celles qui ne sont plus dans la liste.
    total: u16,
    /// Dernières parties de la liste, pas encore dans un fichier.
    neuves: usize,
}

impl Records {
    pub fn ajoute(&mut self, partie: Partie) {
        self.parties.push(partie);
        self.total = self.total.wrapping_add(1);
        self.neuves += 1;
        self.borne();
    }

    fn borne(&mut self) {
        let trop = self.parties.len().saturating_sub(MAX);
        self.parties.drain(..trop);
        self.neuves = self.neuves.min(MAX);
    }

    /// Numéro montré pour la partie à cette place, sur trois chiffres.
    pub fn numero(&self, place: usize) -> usize {
        (self.total as usize + 1 + place).wrapping_sub(self.parties.len()) % 1000
    }

    pub fn octets(&self) -> Vec<u8> {
        let mut o = MARQUE.to_vec();
        o.extend(self.total.to_be_bytes());
        o.extend([self.parties.len() as u8, 0]);
        o.extend(self.parties.iter().flat_map(Partie::octets));
        o[7] = somme(&o);
        o
    }

    /// None si le fichier est abîmé, ou n'est pas un fichier de records.
    pub fn lit(o: &[u8]) -> Option<Self> {
        let nombre = *o.get(6)? as usize;
        if !o.starts_with(MARQUE) || nombre > MAX || o.len() != ENTETE + nombre * TAILLE || o[7] != somme(o) {
            return None;
        }
        let parties = o[ENTETE..].chunks_exact(TAILLE).map(Partie::lit).collect::<Option<Vec<_>>>()?;
        let total = u16::from_be_bytes([o[4], o[5]]);
        (total as usize >= nombre).then_some(Records { parties, total, neuves: 0 })
    }

    pub fn sauve(&mut self, fichier: &Path) -> io::Result<()> {
        std::fs::write(fichier, self.octets())?;
        self.neuves = 0;
        Ok(())
    }

    /// Prend les parties du fichier, puis remet à la fin celles qui ne sont pas encore sauvées.
    /// Rend false si le fichier est abîmé : la liste ne change pas.
    pub fn charge(&mut self, fichier: &Path) -> io::Result<bool> {
        // Un fichier de records est petit : ne lit pas un gros fichier choisi par erreur.
        if std::fs::metadata(fichier)?.len() > (ENTETE + MAX * TAILLE) as u64 {
            return Ok(false);
        }
        let Some(mut lus) = Records::lit(&std::fs::read(fichier)?) else { return Ok(false) };
        for partie in self.parties.drain(self.parties.len() - self.neuves..) {
            lus.ajoute(partie);
        }
        *self = lus;
        Ok(true)
    }
}

fn somme(o: &[u8]) -> u8 {
    o[4..7].iter().chain(&o[ENTETE..]).fold(0, |s, &c| s.wrapping_add(c))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn partie(n: usize) -> Partie {
        let nom = format!("JOUEUR{}", n % 10);
        Partie::new((n % 2 == 0).then_some(nom.as_str()), n % 3 == 0, 17 + n % 84, Duration::from_secs(61 * n as u64))
    }

    #[test]
    fn garde_les_48_dernieres() {
        let mut r = Records::default();
        (0..60).for_each(|n| r.ajoute(partie(n)));
        assert_eq!((r.parties.len(), r.numero(0), r.numero(47)), (48, 13, 60));
        assert_eq!(r.parties[47], partie(59));
        assert_eq!((partie(59).minutes, partie(59).secondes), (59, 59));
        let longue = Partie::new(None, true, 17, Duration::from_secs(9999));
        assert_eq!((longue.minutes, longue.secondes), (99, 59));
    }

    #[test]
    fn sauve_puis_charge() {
        let fichier = std::env::temp_dir().join(format!("bn-records-{}", std::process::id()));
        let mut ancien = Records::default();
        (0..3).for_each(|n| ancien.ajoute(partie(n)));
        ancien.sauve(&fichier).unwrap();
        // Au départ suivant : deux parties, puis CHARGER. Rien n'est perdu ni compté deux fois.
        let mut r = Records::default();
        (3..5).for_each(|n| r.ajoute(partie(n)));
        for _ in 0..2 {
            assert!(r.charge(&fichier).unwrap());
            assert_eq!(r.parties, (0..5).map(partie).collect::<Vec<_>>());
            assert_eq!(r.numero(4), 5);
        }
        r.sauve(&fichier).unwrap();
        assert!(r.charge(&fichier).unwrap());
        assert_eq!(r.parties.len(), 5);

        // Un fichier abîmé, coupé ou trop gros ne change rien.
        let (bon, avant) = (r.octets(), r.clone());
        let mut faux = bon.clone();
        faux[30] ^= 1;
        for octets in [&faux[..], &bon[..20], b"", &vec![0; 5000]] {
            std::fs::write(&fichier, octets).unwrap();
            assert!(!r.charge(&fichier).unwrap());
        }
        std::fs::remove_file(&fichier).unwrap();
        assert!(r.charge(&fichier).is_err());
        assert_eq!(r, avant);
    }
}
