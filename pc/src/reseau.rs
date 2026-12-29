//! Liaison avec le serveur : lignes numérotées et contrôlées.
//!
//! Protocole : Docker_Server/PROTOCOLE.md. Ce programme prend la place du C64 et de son modem :
//! le serveur ne fait pas la différence, et les deux versions jouent ensemble.

use std::collections::VecDeque;
use std::io::{ErrorKind, Read, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::sync::mpsc::{channel, Receiver, TryRecvError};
use std::time::{Duration, Instant};

const PORT: &str = "6464";
/// Le serveur envoie P toutes les 10 secondes.
const SILENCE_MAX: Duration = Duration::from_secs(35);
const APPEL_MAX: Duration = Duration::from_secs(20);
const LIGNE_MAX: usize = 48;
/// Lignes gardées pour un renvoi.
const MEMOIRE: usize = 32;

/// Double somme : la seconde additionne les valeurs successives de la première.
fn controle(octets: &[u8]) -> String {
    let (s1, s2) = octets.iter().fold((0u8, 0u8), |(s1, s2), &o| {
        let s1 = s1.wrapping_add(o);
        (s1, s2.wrapping_add(s1))
    });
    format!("{s1:02X}{s2:02X}")
}

fn code(numero: u8, type_: char, donnees: &str) -> Vec<u8> {
    let corps = format!("{numero:02X}{type_}{donnees}");
    format!("<{corps}{}\r", controle(corps.as_bytes())).into_bytes()
}

/// Ligne sans « > » ni CR. Rend le numéro, le type et les données.
fn decode(ligne: &[u8]) -> Option<(u8, char, String)> {
    let texte = std::str::from_utf8(ligne).ok()?;
    if texte.len() < 7 || !texte.bytes().all(|c| c.is_ascii_digit() || c.is_ascii_uppercase()) {
        return None;
    }
    let (corps, somme) = texte.split_at(texte.len() - 4);
    if controle(corps.as_bytes()) != somme {
        return None;
    }
    let numero = u8::from_str_radix(&corps[..2], 16).ok()?;
    Some((numero, corps.as_bytes()[2] as char, corps[3..].to_string()))
}

#[derive(Clone, Debug, PartialEq)]
pub struct Message {
    pub type_: char,
    pub donnees: String,
}

impl Message {
    /// Chiffre des données à cette place.
    pub fn chiffre(&self, place: usize) -> Option<u8> {
        self.donnees.as_bytes().get(place).filter(|c| c.is_ascii_digit()).map(|c| c - b'0')
    }
}

/// Numérotation, contrôle et renvois. Ne connaît pas le réseau.
#[derive(Default)]
struct Lignes {
    prochain: u8,
    attendu: u8,
    gardees: VecDeque<(u8, Vec<u8>)>,
    tampon: Option<Vec<u8>>, // None : hors d'une ligne
    demande: bool,           // R envoyé, pas encore satisfait
    sortie: Vec<u8>,
    perdu: bool,
}

impl Lignes {
    fn dit(&mut self, type_: char, donnees: &str) {
        let ligne = code(self.prochain, type_, donnees);
        self.sortie.extend(&ligne);
        self.gardees.push_back((self.prochain, ligne));
        if self.gardees.len() > MEMOIRE {
            self.gardees.pop_front();
        }
        self.prochain = self.prochain.wrapping_add(1);
    }

    /// Demande la ligne attendue, une seule fois par trou.
    fn redemande(&mut self) {
        if !self.demande {
            self.demande = true;
            self.sortie.extend(code(self.attendu, 'R', ""));
        }
    }

    fn renvoie(&mut self, numero: u8) {
        if numero == self.prochain {
            return;
        }
        match self.gardees.iter().position(|(n, _)| *n == numero) {
            Some(debut) => self.gardees.iter().skip(debut).for_each(|(_, l)| self.sortie.extend(l)),
            None => self.perdu = true,
        }
    }

    fn lit(&mut self, octets: &[u8]) -> Vec<Message> {
        let mut messages = Vec::new();
        for &o in octets {
            match (o, &mut self.tampon) {
                (b'>', tampon) => {
                    let coupee = tampon.replace(Vec::new()).is_some_and(|l| !l.is_empty());
                    if coupee {
                        self.redemande();
                    }
                }
                (_, None) => {}
                (13, _) => {
                    let ligne = self.tampon.take().unwrap_or_default();
                    messages.extend(self.ligne(&ligne));
                }
                (_, Some(ligne)) if ligne.len() < LIGNE_MAX => ligne.push(o),
                _ => {
                    self.tampon = None;
                    self.redemande();
                }
            }
        }
        messages
    }

    fn ligne(&mut self, ligne: &[u8]) -> Option<Message> {
        let Some((numero, type_, donnees)) = decode(ligne) else {
            self.redemande();
            return None;
        };
        match type_ {
            'R' => self.renvoie(numero),
            'P' => {
                self.demande = false;
                if numero != self.attendu {
                    self.redemande();
                }
                self.sortie.extend(code(self.prochain, 'K', ""));
            }
            _ if numero == self.attendu => {
                self.attendu = self.attendu.wrapping_add(1);
                self.demande = false;
                return Some(Message { type_, donnees });
            }
            _ if numero.wrapping_sub(self.attendu) < 128 => self.redemande(),
            _ => {} // déjà vue
        }
        None
    }
}

enum Etat {
    Appel(Receiver<Option<TcpStream>>),
    Connecte(TcpStream),
    Coupe,
}

/// Appel en cours ou partie en réseau.
pub struct Lien {
    etat: Etat,
    lignes: Lignes,
    messages: VecDeque<Message>,
    dernier: Instant,
    /// Le serveur comprend S.
    confirme: bool,
    /// L'adversaire est parti.
    pub parti: bool,
    /// La partie est finie.
    pub fini: bool,
    /// L'adversaire veut rejouer.
    pub encore: bool,
}

impl Lien {
    /// Appelle « hôte:port » sans bloquer le jeu.
    pub fn appelle(adresse: &str) -> Self {
        let adresse = if adresse.contains(':') { adresse.to_string() } else { format!("{adresse}:{PORT}") };
        let (envoie, recoit) = channel();
        std::thread::spawn(move || {
            let adresses = adresse.to_socket_addrs().into_iter().flatten();
            let flux = adresses.into_iter().find_map(|a| TcpStream::connect_timeout(&a, APPEL_MAX).ok());
            let _ = envoie.send(flux);
        });
        Lien {
            etat: Etat::Appel(recoit),
            lignes: Lignes::default(),
            messages: VecDeque::new(),
            dernier: Instant::now(),
            confirme: false,
            parti: false,
            fini: false,
            encore: false,
        }
    }

    pub fn connecte(&self) -> bool {
        matches!(self.etat, Etat::Connecte(_))
    }

    /// Liaison coupée, ou serveur sans réponse.
    pub fn perdu(&self) -> bool {
        matches!(self.etat, Etat::Coupe)
    }

    pub fn dit(&mut self, type_: char, donnees: &str) {
        self.lignes.dit(type_, donnees);
        self.envoie();
    }

    /// Annonce au serveur que chaque tir reçu sera confirmé.
    pub fn active_confirmation(&mut self) {
        self.confirme = true;
        self.confirme_tir();
    }

    /// Le dernier tir reçu est montré : l'adversaire peut tirer de nouveau.
    pub fn confirme_tir(&mut self) {
        if self.confirme {
            self.dit('S', "");
        }
    }

    pub fn prend(&mut self) -> Option<Message> {
        self.messages.pop_front()
    }

    /// À appeler à chaque trame : reçoit, répond et envoie.
    pub fn trame(&mut self) {
        match &mut self.etat {
            Etat::Appel(recoit) => match recoit.try_recv() {
                Ok(Some(flux)) if flux.set_nonblocking(true).is_ok() => {
                    let _ = flux.set_nodelay(true);
                    self.dernier = Instant::now();
                    self.etat = Etat::Connecte(flux);
                }
                Err(TryRecvError::Empty) if self.dernier.elapsed() < APPEL_MAX => {}
                _ => self.etat = Etat::Coupe,
            },
            Etat::Connecte(flux) => {
                let mut octets = [0; 512];
                let recu = match flux.read(&mut octets) {
                    Ok(0) => None,
                    Ok(n) => Some(n),
                    Err(e) if matches!(e.kind(), ErrorKind::WouldBlock | ErrorKind::Interrupted) => Some(0),
                    Err(_) => None,
                };
                let Some(n) = recu else {
                    self.etat = Etat::Coupe;
                    return;
                };
                if n > 0 {
                    self.dernier = Instant::now();
                }
                for m in self.lignes.lit(&octets[..n]) {
                    match m.type_ {
                        'X' => self.parti = true,
                        'N' => self.encore = true,
                        _ => {
                            self.fini |= m.type_ == 'V';
                            self.messages.push_back(m);
                        }
                    }
                }
                self.envoie();
                if self.lignes.perdu || self.dernier.elapsed() > SILENCE_MAX {
                    self.etat = Etat::Coupe;
                }
            }
            Etat::Coupe => {}
        }
    }

    fn envoie(&mut self) {
        let Etat::Connecte(flux) = &mut self.etat else { return };
        while !self.lignes.sortie.is_empty() {
            match flux.write(&self.lignes.sortie) {
                Ok(n) if n > 0 => drop(self.lignes.sortie.drain(..n)),
                Err(e) if e.kind() == ErrorKind::Interrupted => {}
                Err(e) if e.kind() == ErrorKind::WouldBlock => return, // la suite à la prochaine trame
                _ => {
                    self.etat = Etat::Coupe;
                    return;
                }
            }
        }
    }
}

impl Drop for Lien {
    /// B : le serveur ferme la liaison et prévient l'autre joueur.
    fn drop(&mut self) {
        self.dit('B', "");
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn recue(numero: u8, type_: char, donnees: &str) -> Vec<u8> {
        let mut l = code(numero, type_, donnees);
        l[0] = b'>';
        l
    }

    fn texte(l: &mut Lignes) -> String {
        String::from_utf8(std::mem::take(&mut l.sortie)).unwrap()
    }

    #[test]
    fn exemple_du_protocole() {
        let mut l = Lignes::default();
        l.dit('H', "1NICO");
        assert_eq!(texte(&mut l), "<00H1NICO025D\r");
    }

    #[test]
    fn ligne_perdue_puis_renvoyee() {
        let mut l = Lignes::default();
        assert_eq!(l.lit(&recue(0, 'H', "1")).len(), 1);
        assert!(l.lit(&recue(2, 'F', "")).is_empty());
        assert!(l.lit(&recue(3, 'G', "1")).is_empty());
        assert_eq!(texte(&mut l).as_bytes(), code(1, 'R', ""), "un seul R par trou");
        let suite = [recue(1, 'D', "PAUL"), recue(2, 'F', ""), recue(3, 'G', "1"), recue(3, 'G', "1")].concat();
        let types: String = l.lit(&suite).iter().map(|m| m.type_).collect();
        assert_eq!(types, "DFG");
    }

    #[test]
    fn lignes_abimees() {
        let mut l = Lignes::default();
        let mut fausse = recue(0, 'H', "1");
        fausse[4] = b'2';
        assert!(l.lit(&fausse).is_empty());
        assert_eq!(texte(&mut l).as_bytes(), code(0, 'R', ""));
        l.lit(&recue(1, 'P', "")); // P relance la demande
        assert_eq!(texte(&mut l).as_bytes(), [code(0, 'R', ""), code(0, 'K', "")].concat());
        l.lit(&[b'>'; 3]);
        l.lit(&[b'A'; 100]);
        l.lit("é\r>\u{e9}\u{e9}\u{e9}\u{e9}\r".as_bytes());
        assert_eq!(l.lit(&recue(0, 'H', "1")).len(), 1);
    }

    #[test]
    fn renvoi_demande() {
        let mut l = Lignes::default();
        l.dit('H', "1A");
        l.dit('A', "");
        texte(&mut l);
        l.lit(&recue(1, 'R', ""));
        assert_eq!(texte(&mut l).as_bytes(), code(1, 'A', ""));
        l.lit(&recue(2, 'R', ""));
        assert!(!l.perdu && l.sortie.is_empty());
        l.lit(&recue(9, 'R', ""));
        assert!(l.perdu);
    }

    #[test]
    fn numeros_apres_ff() {
        let mut l = Lignes::default();
        for n in 0..600 {
            assert_eq!(l.lit(&recue(n as u8, 'T', "000")).len(), 1);
        }
    }
}
