//! Flottes, tirs et hasard.

pub const NB_BATEAUX: usize = 5;
/// Porte-avions, croiseur, sous-marin, sous-marin, torpilleur.
pub const TAILLES: [u8; NB_BATEAUX] = [5, 4, 3, 3, 2];
const CASES_BATEAUX: u8 = 17;
/// Case touchée dont le bateau n'est pas encore connu, en réseau.
const INCONNU: u8 = NB_BATEAUX as u8 + 1;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Bateau {
    pub x: u8,
    pub y: u8,
    pub vertical: bool,
}

impl Bateau {
    /// Index des cases d'un bateau de cette taille, ou None s'il dépasse du plateau.
    pub fn cases(self, taille: u8) -> Option<impl Iterator<Item = usize>> {
        let long = if self.vertical { self.y } else { self.x };
        let pas = if self.vertical { 10 } else { 1 };
        let debut = self.y as usize * 10 + self.x as usize;
        (self.x < 10 && self.y < 10 && long + taille <= 10)
            .then(|| (0..taille as usize).map(move |n| debut + n * pas))
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Tir {
    Refuse,
    Eau,
    Touche,
    /// Numéro du bateau coulé, de 0 à 4.
    Coule(usize),
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Etat {
    PasJoue,
    Eau,
    Touche,
}

/// Flotte d'un camp et tirs qu'il a reçus. Index d'une case = ligne * 10 + colonne.
#[derive(Clone)]
pub struct Camp {
    grille: [u8; 100], // 0 = vide, 1 à 5 = numéro du bateau
    pub tirs: [Etat; 100],
    pub bateaux: Vec<Bateau>,
    reste: [u8; NB_BATEAUX],
    total: u8,
}

impl Default for Camp {
    fn default() -> Self {
        Camp {
            grille: [0; 100],
            tirs: [Etat::PasJoue; 100],
            bateaux: Vec::new(),
            reste: TAILLES,
            total: CASES_BATEAUX,
        }
    }
}

impl Camp {
    /// Numéro du prochain bateau à placer.
    pub fn prochain(&self) -> usize {
        self.bateaux.len()
    }

    pub fn complet(&self) -> bool {
        self.prochain() == NB_BATEAUX
    }

    pub fn place_libre(&self, b: Bateau) -> bool {
        b.cases(TAILLES[self.prochain()]).is_some_and(|mut cases| cases.all(|c| self.grille[c] == 0))
    }

    /// Place le prochain bateau. Rend false si la place est interdite.
    pub fn pose(&mut self, b: Bateau) -> bool {
        let libre = !self.complet() && self.place_libre(b);
        if libre {
            self.ecrit(self.prochain(), b);
            self.bateaux.push(b);
        }
        libre
    }

    fn ecrit(&mut self, num: usize, b: Bateau) {
        for c in b.cases(TAILLES[num]).into_iter().flatten() {
            self.grille[c] = num as u8 + 1;
        }
    }

    pub fn hasard(alea: &mut Alea) -> Self {
        let mut camp = Camp::default();
        while !camp.complet() {
            let b = Bateau { x: alea.nombre(10) as u8, y: alea.nombre(10) as u8, vertical: alea.nombre(2) == 1 };
            camp.pose(b);
        }
        camp
    }

    /// Tir sur une flotte connue.
    pub fn tire(&mut self, case: usize) -> Tir {
        if self.tirs[case] != Etat::PasJoue {
            return Tir::Refuse;
        }
        if self.grille[case] == 0 {
            self.tirs[case] = Etat::Eau;
            return Tir::Eau;
        }
        let num = self.grille[case] as usize - 1;
        self.tirs[case] = Etat::Touche;
        self.total -= 1;
        self.reste[num] -= 1;
        if self.reste[num] == 0 {
            Tir::Coule(num)
        } else {
            Tir::Touche
        }
    }

    /// Retient un tir jugé par le serveur sur une flotte inconnue.
    pub fn note(&mut self, case: usize, tir: Tir) {
        if tir == Tir::Eau {
            self.tirs[case] = Etat::Eau;
            return;
        }
        self.tirs[case] = Etat::Touche;
        self.grille[case] = INCONNU;
        self.total = self.total.saturating_sub(1);
    }

    /// Flotte dont les bateaux arrivent du serveur, un par un.
    pub fn inconnu() -> Self {
        Camp { bateaux: vec![Bateau::default(); NB_BATEAUX], ..Camp::default() }
    }

    /// Bateau montré par le serveur. Rend false s'il dépasse du plateau.
    pub fn devoile(&mut self, num: usize, b: Bateau, coule: bool) -> bool {
        if num >= NB_BATEAUX || b.cases(TAILLES[num]).is_none() {
            return false;
        }
        self.ecrit(num, b);
        self.bateaux[num] = b;
        if coule {
            self.reste[num] = 0;
        }
        true
    }

    pub fn bateau_coule(&self, num: usize) -> bool {
        self.reste[num] == 0
    }

    /// La case appartient à un bateau coulé, déjà dessiné en entier.
    pub fn case_coulee(&self, case: usize) -> bool {
        match self.grille[case] {
            0 | INCONNU => false,
            n => self.bateau_coule(n as usize - 1),
        }
    }

    pub fn coule(&self) -> bool {
        self.total == 0
    }

    pub fn tirs_recus(&self) -> usize {
        self.tirs.iter().filter(|&&t| t != Etat::PasJoue).count()
    }
}

/// Générateur xorshift64*.
pub struct Alea(u64);

impl Alea {
    pub fn new(graine: u64) -> Self {
        Alea(graine.max(1))
    }

    /// Graine différente à chaque lancement.
    pub fn du_systeme() -> Self {
        use std::hash::{BuildHasher, Hasher};
        Alea::new(std::collections::hash_map::RandomState::new().build_hasher().finish())
    }

    /// Nombre de 0 à n - 1.
    pub fn nombre(&mut self, n: usize) -> usize {
        self.0 ^= self.0 >> 12;
        self.0 ^= self.0 << 25;
        self.0 ^= self.0 >> 27;
        let haut = self.0.wrapping_mul(0x2545_F491_4F6C_DD1D) >> 32;
        ((haut * n as u64) >> 32) as usize
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn flottes_au_hasard() {
        let mut alea = Alea::new(1);
        let mut vues = [0u32; 100];
        for _ in 0..2000 {
            let camp = Camp::hasard(&mut alea);
            assert_eq!(camp.grille.iter().filter(|&&n| n > 0).count(), 17);
            for (n, taille) in TAILLES.iter().enumerate() {
                assert_eq!(camp.grille.iter().filter(|&&v| v == n as u8 + 1).count(), *taille as usize);
            }
            (0..100).for_each(|c| vues[c] += (camp.grille[c] > 0) as u32);
        }
        assert!(vues.iter().all(|&v| v > 50), "case presque jamais occupée");
    }

    #[test]
    fn places_interdites() {
        let mut camp = Camp::default();
        let b = |x, y, vertical| Bateau { x, y, vertical };
        assert!(!camp.pose(b(6, 0, false)));
        assert!(!camp.pose(b(0, 6, true)));
        assert!(camp.pose(b(5, 0, false)));
        assert!(!camp.pose(b(9, 0, true)));
        assert!(camp.pose(b(9, 6, true)));
    }

    #[test]
    fn partie_finie_au_17e_coup_au_but() {
        let mut camp = Camp::hasard(&mut Alea::new(3));
        let mut touches = 0;
        for c in 0..100 {
            match camp.tire(c) {
                Tir::Touche | Tir::Coule(_) => touches += 1,
                r => assert_eq!(r, Tir::Eau),
            }
            assert_eq!(camp.tire(c), Tir::Refuse);
            assert_eq!(camp.coule(), touches == 17);
        }
        assert_eq!(camp.tirs_recus(), 100);
    }
}
