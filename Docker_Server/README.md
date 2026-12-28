# The server

Version 0.1.0

The server connects two players, on C64 or PC, and acts as the referee. It handles several games at the same time. It runs in Docker, on Windows or macOS, and listens on TCP port 6464. The messages are described in [PROTOCOLE.md](PROTOCOLE.md) (in French).

## 1. Install Docker

### Windows

1. Open PowerShell as administrator and install WSL 2: `wsl --install`. Restart the PC if Windows asks you to.
2. Install Docker Desktop: `winget install Docker.DockerDesktop`, or the installer from [the Docker page for Windows](https://docs.docker.com/desktop/setup/install/windows-install/). This page also lists the supported Windows versions.
3. Open Docker Desktop and wait until it has started.

### macOS

1. Apple menu, "About This Mac": note whether the chip is Apple or Intel.
2. Download the version for this chip from [the Docker page for Mac](https://docs.docker.com/desktop/setup/install/mac-install/).
3. Open `Docker.dmg` and drag Docker to Applications.
4. Open Docker and wait until it has started.

### Check

```
docker compose version
```

## 2. Start the server

1. Download `bataille-navale-serveur-0.1.0.zip` from the Releases and extract it. You can also use this folder of the repository.
2. Open PowerShell (Windows) or Terminal (macOS) in the folder that contains `compose.yaml`.
3. Run:

   ```
   docker compose up -d --build
   ```

4. Check:

   ```
   docker compose ps
   docker compose logs
   ```

   The status becomes `healthy` after about 30 seconds. The log contains `serveur 0.1.0 prêt, port 6464` (server ready).

| Action | Command |
|---|---|
| Follow the log | `docker compose logs -f` |
| Stop | `docker compose down` |
| Install a new version | Replace the files, then `docker compose up -d --build` |

The server restarts with Docker Desktop, unless you stop it. Stopping it ends all games: nothing is saved to disk.

## 3. Connect the players

1. Find the address of the computer on your network:
   - Windows: `ipconfig`, "IPv4 Address" line;
   - macOS: `ipconfig getifaddr en0` (try `en1` if the answer is empty).
2. If the firewall asks for permission for Docker, accept for the private network.
3. From another computer, check the port, with your address:
   - Windows: `Test-NetConnection 192.168.1.50 -Port 6464`;
   - macOS: `nc -vz 192.168.1.50 6464`.
4. In the game, choose "TWO PLAYERS ONLINE" and type the address, for example `192.168.1.50:6464`.

The address of the computer can change. Reserve it in your router.

## Settings

Write these settings in a `.env` file, next to `compose.yaml`, then run `docker compose up -d` again.

| Variable | Default | Purpose |
|---|---|---|
| `BN_ADRESSE` | `0.0.0.0` | Address on which port 6464 is open. `127.0.0.1`: this computer only |
| `BN_JOUEURS_MAX` | `400` | Players connected at the same time |

`serveur.py` also reads `BN_PING`, `BN_SILENCE`, `BN_ACCUEIL` and `BN_INACTIF`, in seconds. To change them, add them to `environment` in `compose.yaml`.

## Troubleshooting

| Problem | Solution |
|---|---|
| `failed to connect to the docker API` or `Cannot connect to the Docker daemon` | Docker Desktop is stopped. Open it and wait |
| `port is already allocated` | Another program uses port 6464. Stop it, or change `:6464:6464` to `:6465:6464` in `compose.yaml` and type port 6465 in the game |
| `container name ... is already in use` | An old server exists. Remove it with `docker rm -f bataille-navale-serveur` |
| The game says that the server does not answer | Check the address, then the firewall, with step 3 |

## Before you open it to the Internet

- The connection is not encrypted. Do not add passwords or personal data.
- The server does not limit the number of connections per address. Under Docker Desktop, it cannot see the real address of the players. Set this limit in a firewall.

## Files

| File | Contents |
|---|---|
| `serveur.py` | Connections, game codes, pairs of players |
| `partie.py` | Game rules |
| `lignes.py` | Line numbers, checks and retransmission |
| `Dockerfile`, `compose.yaml` | Container |
| `tests/` | Tests |

## Tests

They require Python 3. Replace `py` with `python3` on macOS.

```
py -m unittest tests.test_regles
py tests/test_serveur.py 127.0.0.1 6464 150
```

The last number is the number of pairs playing at the same time; the server must be running. `tests/test_limites.py` requires a server with short timeouts, given at the start of the file.
