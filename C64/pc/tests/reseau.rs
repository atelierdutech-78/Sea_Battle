//! Joue des parties avec le vrai serveur (Docker_Server/serveur.py). Python 3.9 ou plus récent est nécessaire.

mod commun;

use std::net::TcpStream;
use std::path::Path;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::channel;
use std::thread::{sleep, spawn};
use std::time::Duration;

use bataille_navale::saisie::{BAS, RETURN};
use commun::{touches_menu, Robot};

struct Serveur(Child, u16);

impl Serveur {
    #[allow(clippy::zombie_processes)] // le processus est attendu dans drop
    fn lance(port: u16) -> Self {
        let script = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../Docker_Server/serveur.py");
        let python: &[&str] = if cfg!(windows) { &["py", "-3"] } else { &["python3"] };
        let enfant = Command::new(python[0])
            .args(&python[1..])
            .arg(script)
            .env("BN_PORT", port.to_string())
            .env("BN_PING", "1") // P et K passent souvent
            .stderr(Stdio::null())
            .spawn()
            .expect("Python 3 est nécessaire");
        for _ in 0..100 {
            if TcpStream::connect(("127.0.0.1", port)).is_ok() {
                return Serveur(enfant, port);
            }
            sleep(Duration::from_millis(100));
        }
        panic!("le serveur ne démarre pas");
    }

    fn adresse(&self) -> String {
        format!("127.0.0.1:{}", self.1)
    }
}

impl Drop for Serveur {
    fn drop(&mut self) {
        // py.exe lance python.exe : ferme les deux.
        #[cfg(windows)]
        let _ = Command::new("taskkill")
            .args(["/T", "/F", "/PID", &self.0.id().to_string()])
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

fn verifie(a: &Robot, b: &Robot, parties: usize) {
    assert_eq!((a.bilans.len(), b.bilans.len()), (parties, parties), "{} / {}", a.message, b.message);
    for (x, y) in a.bilans.iter().zip(&b.bilans) {
        assert_eq!((x.adversaire.as_str(), y.adversaire.as_str()), ("BOB", "ALICE"));
        let (gagnant, perdant) = if x.resultat.starts_with("GAGNE") { (x, y) } else { (y, x) };
        let tirs = gagnant.resultat.strip_prefix("GAGNE ! TIRS : ").expect("un gagnant");
        assert_eq!(perdant.resultat, format!("PERDU ! TIRS RECUS : {tirs}"));
        // Chacun voit la flotte de l'autre comme l'autre la voit, avec les mêmes tirs.
        assert!(x.adverse == y.sienne && y.adverse == x.sienne);
    }
}

#[test]
fn partie_privee_puis_revanche() {
    let serveur = Serveur::lance(16470);
    let (envoie, code) = channel();
    let adresse = serveur.adresse();
    let a = spawn(move || Robot::new(touches_menu("ALICE", 1, ""), 2).annonce(envoie).joue(&adresse));
    let code = code.recv_timeout(Duration::from_secs(20)).expect("code de la partie");
    assert_eq!(code.len(), 4);
    let b = Robot::new(touches_menu("BOB", 2, &code), 2).ordre(50, 13).joue(&serveur.adresse());
    verifie(&a.join().unwrap(), &b, 2);
}

#[test]
fn joueur_au_hasard() {
    let serveur = Serveur::lance(16471);
    let adresse = serveur.adresse();
    let a = spawn(move || Robot::new(touches_menu("ALICE", 0, ""), 1).joue(&adresse));
    let b = Robot::new(touches_menu("BOB", 0, ""), 1).ordre(5, 7).joue(&serveur.adresse());
    verifie(&a.join().unwrap(), &b, 1);
}

#[test]
fn code_inconnu_et_depart() {
    let serveur = Serveur::lance(16472);
    let r = Robot::new(touches_menu("BOB", 2, "ZZZZ"), 1).arret("CE CODE").joue(&serveur.adresse());
    assert_eq!(r.message, "CE CODE N'EXISTE PAS");

    // BOB part quand sa flotte est prête : ALICE revient au menu.
    let adresse = serveur.adresse();
    let a = spawn(move || Robot::new(touches_menu("ALICE", 0, ""), 1).arret("EST PARTI").joue(&adresse));
    Robot::new(touches_menu("BOB", 0, ""), 1).arret("FLOTTE PRETE").joue(&serveur.adresse());
    assert_eq!(a.join().unwrap().message, "L'AUTRE JOUEUR EST PARTI");
}

#[test]
fn serveur_absent_ou_arrete() {
    let menu = vec![RETURN, BAS, RETURN, RETURN];
    let r = Robot::new(menu.clone(), 1).arret("NE REPOND PAS").joue("127.0.0.1:16479");
    assert_eq!(r.message, "LE SERVEUR NE REPOND PAS");

    let serveur = Serveur::lance(16473);
    let adresse = serveur.adresse();
    let a = spawn(move || Robot::new(menu, 1).arret("PERDUE").joue(&adresse));
    sleep(Duration::from_secs(2));
    drop(serveur);
    assert_eq!(a.join().unwrap().message, "LIAISON AVEC LE SERVEUR PERDUE");
}
