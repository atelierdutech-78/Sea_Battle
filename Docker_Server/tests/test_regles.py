"""Tests des règles et des lignes, sans réseau : python -m unittest tests.test_regles"""
import random
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from lignes import MEMOIRE, Liaison, LiaisonPerdue, code, controle, decode
from partie import Flotte, Partie, Refus

BONNE = "000010020030040"           # cinq bateaux horizontaux, lignes 0 à 4


class Regles(unittest.TestCase):
    def refuse(self, erreur, f, *a):
        with self.assertRaises(Refus) as r:
            f(*a)
        self.assertEqual(r.exception.args[0], erreur)

    def test_flottes(self):
        self.assertEqual(len(Flotte(BONNE).cases), 17)
        Flotte("500610720730840")   # position + taille = 10
        for f in ("600010020030040", "061010020030040", "000000020030040", "002010020030040",
                  "00001002003004", "00001002003004A", ""):
            self.refuse("5", Flotte, f)

    def test_partie(self):
        p = Partie(0)
        self.refuse("4", p.tire, 0, "00")
        p.place(0, BONNE)
        self.refuse("4", p.place, 0, BONNE)
        p.place(1, BONNE)
        self.refuse("4", p.tire, 1, "00")
        self.refuse("2", p.tire, 0, "0A")
        self.assertEqual(p.tire(0, "04"), "1")
        self.refuse("6", p.tire, 0, "04")
        self.assertEqual(p.tire(0, "14"), "24040")
        self.assertEqual(p.tire(0, "99"), "0")
        self.assertEqual(p.tire(1, "99"), "0")
        for y, taille in enumerate((5, 4, 3, 3)):
            for x in range(taille):
                self.assertFalse(p.finie)
                p.tire(0, f"{x}{y}")
        self.assertTrue(p.finie)
        self.refuse("4", p.tire, 0, "88")


class Lignes(unittest.TestCase):
    def test_controle(self):
        l = code("<", 0, "H", "1NICO")
        self.assertEqual(l, b"<00H1NICO025D\r")
        self.assertEqual(decode(l[1:-1]), (0, "H", "1NICO"))
        for i in range(1, len(l) - 1):
            self.assertIsNone(decode((l[:i] + l[i + 1:])[1:-1]))
        self.assertIsNone(decode(b"+1H1" + controle(b"+1H1")))

    def paire(self, perte, h):
        """Deux bouts reliés par des files. perte : chance de perdre un octet."""
        files = {"a": bytearray(), "b": bytearray()}

        def vers(nom):
            return lambda o: files[nom].extend(x for x in o if h.random() >= perte)
        return Liaison("<", ">", vers("b")), Liaison(">", "<", vers("a")), files

    def test_pertes(self):
        for graine in range(30):
            a, b, files = self.paire(0.02, random.Random(graine))
            recus = {"a": [], "b": []}
            for i in range(600):            # dépasse 256 numéros
                a.dit("T", f"{i % 100:02d}")
                b.dit("O", f"{i % 100:02d}0")
                for _ in range(200):
                    for bout, nom in ((a, "a"), (b, "b")):
                        o = bytes(files[nom])
                        files[nom].clear()
                        recus[nom] += [m for m in bout.lit(o) if m[0] not in "PK"]
                    if len(recus["a"]) == len(recus["b"]) == i + 1:
                        break
                    a.dit("K")
                    b.dit("P")
                else:
                    self.fail("liaison bloquée")
            self.assertEqual(recus["b"], [("T", f"{i % 100:02d}") for i in range(600)])
            self.assertEqual(recus["a"], [("O", f"{i % 100:02d}0") for i in range(600)])

    def test_textes_du_modem(self):
        recus = Liaison("<", ">", lambda o: None)
        bruit = b"\r\nCONNECT\r\nWelcome to the Modem Emulation Layer of the Ultimate!\n"
        self.assertEqual(recus.lit(bruit + code(">", 0, "H", "1")), [("H", "1")])

    def test_renvoi_trop_ancien(self):
        a = Liaison(">", "<", lambda o: None)
        for _ in range(MEMOIRE + 1):
            a.dit("E", "2")
        with self.assertRaises(LiaisonPerdue):
            a.lit(code("<", 0, "R"))


if __name__ == "__main__":
    unittest.main()
