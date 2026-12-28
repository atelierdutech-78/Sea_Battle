"""Lignes numérotées et contrôlées, communes au serveur et aux clients de test."""
from collections import deque

MAX_DONNEES = 40
MAX_LIGNE = 1 + 2 + 1 + MAX_DONNEES + 4
MEMOIRE = 32                # lignes gardées pour un renvoi
HORS_COMPTE = "RKP"


class LiaisonPerdue(Exception):
    """L'autre camp demande une ligne qui n'est plus gardée."""


def controle(octets):
    """Double somme : la seconde additionne les valeurs successives de la première."""
    s1 = s2 = 0
    for o in octets:
        s1 = (s1 + o) & 255
        s2 = (s2 + s1) & 255
    return b"%02X%02X" % (s1, s2)


def code(sens, numero, type_, donnees=""):
    corps = f"{numero:02X}{type_}{donnees}".encode("ascii")
    return sens.encode() + corps + controle(corps) + b"\r"


def _hexa(octets):
    # int() accepterait aussi "+1", " 1" ou "1_".
    if len(octets) != 2 or any(o not in b"0123456789ABCDEF" for o in octets):
        raise ValueError
    return int(octets, 16)


def decode(corps):
    """corps : ligne sans le sens ni CR. Rend (numéro, type, données) ou None."""
    if not 7 <= len(corps) < MAX_LIGNE:
        return None
    try:
        if corps[-4:] != controle(corps[:-4]):
            return None
        texte = corps[2:-4].decode("ascii")
        if not all("0" <= c <= "9" or "A" <= c <= "Z" for c in texte):
            return None
        return _hexa(corps[:2]), texte[0], texte[1:]
    except ValueError:
        return None


class Liaison:
    """Un bout de la liaison. envoie(octets) écrit sur le réseau."""

    def __init__(self, emet, recoit, envoie):
        self.emet, self.recoit, self.envoie = emet, recoit.encode(), envoie
        self.prochain, self.attendu = 0, 0
        self.gardees = deque(maxlen=MEMOIRE)
        self.tampon = None                  # None : hors d'une ligne
        self.demande = False                # R envoyé, pas encore satisfait

    def dit(self, type_, donnees=""):
        if type_ in HORS_COMPTE:
            numero = self.attendu if type_ == "R" else self.prochain
            self.envoie(code(self.emet, numero, type_))
            return
        ligne = code(self.emet, self.prochain, type_, donnees)
        self.gardees.append((self.prochain, ligne))
        self.prochain = (self.prochain + 1) & 255
        self.envoie(ligne)

    def _redemande(self):
        # Une seule demande par trou ; P ou K en relance une autre.
        if not self.demande:
            self.demande = True
            self.dit("R")

    def _renvoie(self, numero):
        if numero == self.prochain:
            return
        numeros = [n for n, _ in self.gardees]
        if numero not in numeros:
            raise LiaisonPerdue
        for _, ligne in list(self.gardees)[numeros.index(numero):]:
            self.envoie(ligne)

    def lit(self, octets):
        """Rend les messages complets, dans l'ordre : liste de (type, données)."""
        messages = []
        for o in octets:
            if o == self.recoit[0]:
                if self.tampon:             # ligne précédente coupée
                    self._redemande()
                self.tampon = bytearray()
            elif self.tampon is None:
                continue
            elif o != 13:
                self.tampon.append(o)
                if len(self.tampon) >= MAX_LIGNE:
                    self.tampon = None
                    self._redemande()
            else:
                m = decode(bytes(self.tampon))
                self.tampon = None
                if m is None:
                    self._redemande()
                    continue
                numero, type_, donnees = m
                if type_ == "R":
                    self._renvoie(numero)
                elif type_ in HORS_COMPTE:
                    self.demande = False
                    if numero != self.attendu:
                        self._redemande()
                    messages.append((type_, ""))
                elif numero == self.attendu:
                    self.attendu = (self.attendu + 1) & 255
                    self.demande = False
                    messages.append((type_, donnees))
                elif (numero - self.attendu) & 255 < 128:
                    self._redemande()
        return messages
