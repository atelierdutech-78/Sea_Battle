"""Règles de la bataille navale, sans réseau."""

TAILLES = (5, 4, 3, 3, 2)
EAU, TOUCHE, COULE = 0, 1, 2


class Refus(Exception):
    """Demande refusée. args[0] : code d'erreur du protocole."""


class Flotte:
    def __init__(self, donnees):
        """donnees : 15 chiffres, trois par bateau (colonne, ligne, sens)."""
        if len(donnees) != 15 or any(c not in "0123456789" for c in donnees):
            raise Refus("5")
        self.donnees = donnees
        self.cases = {}
        for n, taille in enumerate(TAILLES):
            x, y, sens = (int(c) for c in donnees[3 * n:3 * n + 3])
            if sens > 1 or (y if sens else x) + taille > 10:
                raise Refus("5")
            for k in range(taille):
                case = (x, y + k) if sens else (x + k, y)
                if case in self.cases:
                    raise Refus("5")
                self.cases[case] = n
        self.restes = list(TAILLES)
        self.tirs = set()

    def recoit(self, case):
        """Rend le résultat du protocole, par exemple "0", "1" ou "2" suivi du bateau."""
        if case in self.tirs:
            raise Refus("6")
        self.tirs.add(case)
        n = self.cases.get(case)
        if n is None:
            return str(EAU)
        self.restes[n] -= 1
        if self.restes[n]:
            return str(TOUCHE)
        return f"{COULE}{n}{self.donnees[3 * n:3 * n + 3]}"

    @property
    def coulee(self):
        return not any(self.restes)


class Partie:
    """Une partie entre les joueurs 0 et 1."""

    def __init__(self, premier):
        self.flottes = [None, None]
        self.tour = self.premier = premier
        self.finie = False

    @property
    def commencee(self):
        return None not in self.flottes

    def place(self, joueur, donnees):
        if self.flottes[joueur]:
            raise Refus("4")
        self.flottes[joueur] = Flotte(donnees)

    def tire(self, joueur, donnees):
        if not self.commencee or self.finie or joueur != self.tour:
            raise Refus("4")
        if len(donnees) != 2 or any(c not in "0123456789" for c in donnees):
            raise Refus("2")
        cible = self.flottes[1 - joueur]
        resultat = cible.recoit((int(donnees[0]), int(donnees[1])))
        if resultat == str(EAU):
            self.tour = 1 - joueur
        self.finie = cible.coulee
        return resultat
