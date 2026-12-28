//! Joue une partie en réseau sans fenêtre, et écrit le résultat.
//!
//! Usage : cargo run --example robot -- ADRESSE:PORT [CODE] [--revanche]

#[path = "../tests/commun/mod.rs"]
mod commun;

use commun::{touches_menu, Robot};

fn main() {
    let mut args: Vec<String> = std::env::args().skip(1).collect();
    let parties = if args.last().is_some_and(|a| a == "--revanche") { 2 } else { 1 };
    args.retain(|a| a != "--revanche");
    let adresse = args.first().expect("usage : robot ADRESSE:PORT [CODE] [--revanche]");
    let menu = match args.get(1) {
        Some(code) => touches_menu("RUST", 2, code),
        None => touches_menu("RUST", 0, ""),
    };
    let robot = Robot::new(menu, parties).ordre(11, 7).joue(adresse);
    for b in &robot.bilans {
        println!("contre {} : {}", b.adversaire, b.resultat);
    }
}
