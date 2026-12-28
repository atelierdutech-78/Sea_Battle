"""Lance essai_liaison.prg sur un Commodore 64 Ultimate et mesure la liaison modem.

Usage : essai_liaison.py ADRESSE_DU_C64 [--sortant ADRESSE_DU_PC]
Le programme en cours sur le C64 s'arrête. Aucun réglage n'est changé.
"""
import socket
import sys
import time
import urllib.request
from pathlib import Path

PORT_MODEM = 3000
PORT_PC = 6464
ORDRE, POS, SIGNATURE, TAMPON = 0xC000, 0xC080, 0xC084, 0xC100


class C64:
    def __init__(self, adresse):
        self.adresse = adresse

    def http(self, methode, chemin, corps=None):
        r = urllib.request.Request(f"http://{self.adresse}/v1/{chemin}", data=corps, method=methode)
        if corps is not None:
            r.add_header("Content-Type", "application/octet-stream")
        with urllib.request.urlopen(r, timeout=10) as f:
            return f.read()

    def lance(self, prg):
        self.http("POST", "runners:run_prg", Path(prg).read_bytes())

    def lit(self, adresse, longueur):
        return self.http("GET", f"machine:readmem?address={adresse:04X}&length={longueur}")

    def ecrit(self, adresse, octets):
        self.http("PUT", f"machine:writemem?address={adresse:04X}&data={octets.hex().upper()}")

    def compteurs(self):
        v = self.lit(POS, 6)
        return {"recu": v[0], "ring": v[1], "echo": v[2], "erreurs": v[3], "tourne": v[4:6] == b"BN"}

    def ordre(self, texte):
        self.ecrit(ORDRE + 1, texte.encode() + b"\0")
        self.ecrit(ORDRE, b"\1")


def lit_jusque(s, motif, delai):
    fin, recu = time.time() + delai, b""
    while motif not in recu:
        s.settimeout(max(0.05, fin - time.time()))
        try:
            b = s.recv(4096)
        except TimeoutError:
            return recu, False
        if not b:
            return recu, False
        recu += b
        if time.time() > fin and motif not in recu:
            return recu, False
    return recu, True


def echos(s, nombre):
    delais, perdus = [], 0
    for i in range(nombre):
        t = f"TIR {i:03d} ABCDEFGHIJ0123456789"
        d = time.perf_counter()
        s.sendall(f"!{t}\r".encode())
        r, ok = lit_jusque(s, f"?{t}\r".encode(), 3)
        if ok:
            delais.append((time.perf_counter() - d) * 1000)
        else:
            perdus += 1
            print("      perdu :", i, r[-60:])
    delais.sort()
    if delais:
        print(f"      {len(delais)}/{nombre} échos, délai médian {delais[len(delais) // 2]:.0f} ms, "
              f"maximum {delais[-1]:.0f} ms")
    return perdus == 0


def appel_entrant(c, nombre):
    avant = c.compteurs()["ring"]
    with socket.create_connection((c.adresse, PORT_MODEM), timeout=5) as s:
        s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        accueil, _ = lit_jusque(s, b"\xff\xff", 5)
        print("      reçu à l'accueil :", accueil[:200])
        print("      RING :", c.compteurs()["ring"] - avant)
        return echos(s, nombre)


def appel_sortant(c, pc, nombre):
    with socket.create_server((pc, PORT_PC)) as srv:
        srv.settimeout(15)
        c.ordre(f"ATDT{pc}:{PORT_PC}\r")
        try:
            s, origine = srv.accept()
        except TimeoutError:
            print("      aucune connexion reçue. Réponse du modem :", c.lit(TAMPON, 256).rstrip(b"\0")[-80:])
            return False
        with s:
            if origine[0] != c.adresse:
                print("      appel refusé, origine inconnue")
                return False
            time.sleep(1)
            return echos(s, nombre)


def main():
    c = C64(sys.argv[1])
    ok = True

    def note(nom, bon):
        nonlocal ok
        ok &= bool(bon)
        print("OK   " if bon else "ECHEC", nom, flush=True)

    c.lance(Path(__file__).with_suffix(".prg"))
    time.sleep(4)
    note("programme lancé sur le C64", c.compteurs()["tourne"])
    note("appel entrant", appel_entrant(c, 50))
    time.sleep(2)
    print("      fin d'appel, vu par le C64 :", c.lit(TAMPON, 256).rstrip(b"\0")[-40:])
    note("deuxième appel après raccrochage", appel_entrant(c, 10))
    time.sleep(2)
    if "--sortant" in sys.argv:
        note("appel sortant", appel_sortant(c, sys.argv[sys.argv.index("--sortant") + 1], 20))
    print("      compteurs :", c.compteurs())
    return 0 if ok else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
