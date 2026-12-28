//! Choix du tir de l'ordinateur.
//!
//! Il lit seulement ses propres tirs et leurs résultats, jamais la flotte du joueur.
//! Chaque case non jouée reçoit une note. Il tire au hasard parmi les meilleures :
//!   1  chasse, (colonne + ligne) impair
//!   2  chasse, (colonne + ligne) pair
//!   3  poursuite, voisine d'une case touchée
//!   4  poursuite, au bout de deux cases touchées alignées
//!   5  comme 4, à côté de la dernière case touchée

use crate::regles::{Alea, Bateau, Tir, TAILLES};

#[derive(Clone, Copy, PartialEq)]
enum Connu {
    Rien,
    Eau,
    Touche,
    Coule,
}

pub struct Ordinateur {
    connu: [Connu; 100],
    dernier: Option<usize>,
}

impl Default for Ordinateur {
    fn default() -> Self {
        Ordinateur { connu: [Connu::Rien; 100], dernier: None }
    }
}

/// Case voisine dans une direction, ou None hors du plateau.
fn voisine(case: usize, (dx, dy): (i32, i32)) -> Option<usize> {
    let (x, y) = (case as i32 % 10 + dx, case as i32 / 10 + dy);
    ((0..10).contains(&x) && (0..10).contains(&y)).then_some((y * 10 + x) as usize)
}

impl Ordinateur {
    fn note(&self, case: usize) -> u8 {
        let mut note = if (case % 10 + case / 10) % 2 == 0 { 2 } else { 1 };
        for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
            let touchee = |c: &usize| self.connu[*c] == Connu::Touche;
            let Some(v) = voisine(case, d).filter(touchee) else { continue };
            let essai = match voisine(v, d).filter(touchee) {
                None => 3,
                Some(_) if self.dernier == Some(v) => 5,
                Some(_) => 4,
            };
            note = note.max(essai);
        }
        note
    }

    /// Choisit une case jamais jouée.
    pub fn choisit(&self, alea: &mut Alea) -> usize {
        let libres = || (0..100).filter(|&c| self.connu[c] == Connu::Rien);
        let max = libres().map(|c| self.note(c)).max().expect("il reste une case à jouer");
        let candidats: Vec<usize> = libres().filter(|&c| self.note(c) == max).collect();
        candidats[alea.nombre(candidats.len())]
    }

    /// Retient le résultat. Un bateau coulé est montré en entier : ses cases sont connues.
    pub fn retient(&mut self, case: usize, tir: Tir, bateaux: &[Bateau]) {
        match tir {
            Tir::Refuse => {}
            Tir::Eau => self.connu[case] = Connu::Eau,
            Tir::Touche => {
                self.connu[case] = Connu::Touche;
                self.dernier = Some(case);
            }
            Tir::Coule(n) => {
                for c in bateaux[n].cases(TAILLES[n]).into_iter().flatten() {
                    self.connu[c] = Connu::Coule;
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::regles::Camp;

    #[test]
    fn parties_simulees() {
        let mut alea = Alea::new(7);
        let mut total = 0;
        for _ in 0..1000 {
            let mut camp = Camp::hasard(&mut alea);
            let mut ordi = Ordinateur::default();
            while !camp.coule() {
                let case = ordi.choisit(&mut alea);
                let tir = camp.tire(case);
                assert_ne!(tir, Tir::Refuse, "l'ordinateur rejoue une case");
                ordi.retient(case, tir, &camp.bateaux);
            }
            total += camp.tirs_recus();
        }
        let moyenne = total as f64 / 1000.0;
        assert!((40.0..60.0).contains(&moyenne), "{moyenne} tirs en moyenne");
    }

    #[test]
    fn poursuite() {
        let mut alea = Alea::new(9);
        let mut ordi = Ordinateur::default();
        ordi.retient(44, Tir::Touche, &[]);
        for _ in 0..50 {
            assert!([34, 43, 45, 54].contains(&ordi.choisit(&mut alea)));
        }
        ordi.retient(45, Tir::Touche, &[]);
        assert_eq!(ordi.choisit(&mut alea), 46);
        ordi.retient(46, Tir::Eau, &[]);
        assert_eq!(ordi.choisit(&mut alea), 43);
    }
}
