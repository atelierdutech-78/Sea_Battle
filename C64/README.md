# The C64 game

Sea Battle for PAL Commodore 64, in 6502 assembly. The game against the computer needs no expansion. Network play requires a SwiftLink modem, such as the one in the Commodore 64 Ultimate.

You need only Python 3.9 or later to build the game. The assembler is in `outils/assemble.py`.

The source code, file names and comments are in French.

## Build on Windows

1. Install Python: `winget install Python.Python.3.13`, or the installer from [python.org](https://www.python.org/downloads/). Close and reopen the terminal.
2. Check it: `py --version`.
3. Double-click `compile.bat`, or run it in a terminal opened in this folder:

   ```powershell
   .\compile.bat
   ```

The script writes `seabat.prg`.

## Build on macOS

1. Check Python: `python3 --version`. If it is missing, accept the installation offered by macOS, or use the installer from [python.org](https://www.python.org/downloads/).
2. Open Terminal in this folder, then run:

   ```sh
   sh compile.sh
   ```

The script writes `seabat.prg`.

## Run in VICE

1. Install VICE:
   - Windows: get the GTK3 version from [the VICE website](https://vice-emu.sourceforge.io/), then extract it;
   - macOS: `brew install vice` with [Homebrew](https://brew.sh/), or [the macOS version from the website](https://vice-emu.sourceforge.io/macosx.html).
2. Start the game:

| Action | Windows | macOS |
|---|---|---|
| Play against the computer | `lance.bat` | `sh lance.sh` |
| Play with the simulated modem | `lance_reseau.bat` | `sh lance_reseau.sh` |

The scripts look for `x64sc` in the `PATH` and in the usual folders. If they do not find it, set its path in the `VICE` variable:

```powershell
$env:VICE = "D:\vice\bin\x64sc.exe"; .\lance.bat
```

```sh
VICE=/path/to/x64sc sh lance.sh
```

You can also drag `seabat.prg` into the VICE window.

## Languages

At startup, the game asks for the language: English, French, Spanish, Portuguese or Italian. To change it later, choose "F7  LANGUAGE" on the title screen. During a game, first go back to the title screen with STOP. The chosen language is lost when you turn the computer off.

In a network game, each player keeps their own language.

## Records

Press F2 on the title screen. The table keeps the last 48 finished games, against the computer or over the network, in the order played: opponent, result, number of your shots and time of the battle. A game that a player leaves is not in the table. Cursor up and down change the page.

The game saves the records only when you ask:

1. Press S to save, or C (or L) to load.
2. Choose drive 8 or 9.
3. Insert your save disk, already formatted, then press RETURN.

The game asks before it replaces a file. Loading replaces the table with the file, then adds the games that you have not saved yet. Save before you turn the computer off. The `BN-RECORDS` file has the same format on the C64, the Amiga and the PC.

## Play over the network

1. Start the server: see [Docker_Server/README.md](../Docker_Server/README.md).
2. On the Commodore 64 Ultimate, load `seabat.prg`. On a computer, run `lance_reseau` and keep the terminal open.
3. On the title screen, choose "TWO PLAYERS ONLINE".
4. Replace the suggested address with the address of your server, for example `192.168.1.50:6464`. Type your name if you want.
5. Choose a random opponent, a private game, or join with a code.

The address and name you type are lost when you turn the computer off. To change the suggested address, edit `serveur.asm`, then build the game.

Commodore 64 Ultimate settings, in `Modem Settings`:

| Setting | Value |
|---|---|
| `Modem Interface` | `ACIA / SwiftLink` |
| `ACIA (6551) Mapping` | `DE00/NMI` |
| `Hardware Mode` | `SwiftLink` |
| `Drop connection on DTR low` | `Enabled` |

Type names, the address and the code on the keyboard. The joystick is enough for everything else.

## Rules

- The board has 10 rows (A to J) and 10 columns (1 to 10).
- Each side has 5 ships, for a total of 17 squares:

| Ship | Count | Squares |
|---|---|---|
| Carrier | 1 | 5 |
| Cruiser | 1 | 4 |
| Submarine | 2 | 3 |
| Destroyer | 1 | 2 |

- A ship is horizontal or vertical. Two ships can touch, but they cannot overlap.
- A shot is a miss, a hit, or a hit that sinks the ship.
- A player who hits or sinks a ship plays again. After a miss, the turn goes to the other side.
- A square that was already played is refused. The player keeps the turn.
- The first side to hit all 17 enemy squares wins.

## Controls

The keyboard and the joystick (port 2) work at the same time.

| Action | Keyboard | Joystick |
|---|---|---|
| Start, play again | RETURN | short press of fire |
| Move the ship or the crosshair | cursor keys, or W A S D | direction |
| Go to a row | B, C, E to J; SHIFT + A and SHIFT + D for A and D | |
| Go to a column | 1 to 9, and 0 for 10 | |
| Place the ship, confirm the fleet, shoot | RETURN | short press of fire |
| Rotate the ship (placement) | SPACE | hold fire + direction |
| Change view (shooting, end of game) | SPACE | hold fire + direction |
| Place the whole fleet at random (placement) | R | |
| On the title screen: help, records, computer, network, language | F1, F2, F3, F5, F7 | |
| Choose in a menu | cursor up and down, or W and S, RETURN | up, down, short press of fire |
| Quit: back to the title screen, or to the network menu | STOP (Esc in VICE) | |

## Display

- Ship being placed: yellow if the position is free, light red if a square is occupied.
- Sunk ship: drawn in full, in yellow.
- End screen: number of shots by the winner, and the computer's fleet. SPACE shows the other fleet.

## How the computer plays

1. **Hunt**: it shoots at random at a square where column + row is even, then at the other squares.
2. **Chase**: after a hit, it tries the neighboring squares. After two hits in line, it continues along that line, then at the other end.
3. After it sinks a ship, it goes back to the hunt, unless a hit square of another ship remains.

It chooses only from the results of its own shots. It never reads the player's fleet.

## Files

| File | Contents |
|---|---|
| `bataille_navale.asm` | Startup, game loop, redefined characters |
| `constantes.asm` | Addresses, colors, variables |
| `hasard.asm` | Random number generator (32-bit LFSR) |
| `saisie.asm` | Keyboard and joystick |
| `plateau.asm` | Drawing of the board, ships and message |
| `placement.asm` | Player placement and random placement |
| `tir.asm` | Shooting, player's turn, views, crosshair |
| `ordinateur.asm` | Computer's turn |
| `ecrans.asm` | Title screen, help, language selection and end screen |
| `langue.asm` | Text displayed by number, in the chosen language |
| `langues.asm` | Texts and large titles in the five languages. Generated file, do not edit |
| `records.asm` | Records table, saved to disk and loaded |
| `modem.asm` | Modem, numbered and checked lines |
| `reseau.asm` | Network menu and two-player game |
| `serveur.asm` | Suggested server address |
| `bords.asm` | Open borders: title at the top, message at the bottom |
| `son.asm` | SID sounds |
| `donnees_ecran.asm` | Characters and initial screen. Generated file, do not edit |
| `BATAILLE_NAVALE_C64.md` | Specification (in French) |
| `LISEZMOI.md` | Notice included in the game archive |
| `outils/` | Assembler, data generator and tests |
| `reseau/` | Simulated modem for VICE and connection tests |

The syntax is that of C64Studio. `assemble.py` supports the part used here; it rejects the rest with a message.

To change a character or the initial screen, edit the specification, run `outils/genere_donnees.py` with Python, then build the game.

To change a text, edit `outils/langues.py`, run it with Python, then build the game. It rejects a text that is too long. The PC version reads the same table: also run `pc/outils/genere_donnees.py` again.

## Memory

| Address | Contents |
|---|---|
| `$0400` | Screen |
| `$0801` | Program. It must end before `$33C0` |
| `$33C0` | Title and message sprites |
| `$37C0` | Crosshair sprite |
| `$3800` | Character set |
| `$4000`-`$43FF` | Grids and variables |
| `$4400`-`$47FF` | Network: variables, lines and receive queue |
| `$4800` | Texts and large titles in the five languages. They must end before `$A000`. The records code follows them |
| `$C000`-`$CAFF` | Records: table, file read, games not saved yet |

## Tests

The tests run the game in VICE and compare the memory with the expected result. Replace `py` with `python3` on macOS. They have been run on Windows only.

| Command | What it checks |
|---|---|
| `py outils/verifie_ecran.py` | Screen, colors and characters from the specification |
| `py outils/verifie_placement.py` | Input, and 1280 random fleets |
| `py outils/verifie_tir.py` | Shooting, rules, crosshair and views |
| `py outils/verifie_ordinateur.py` | 400 games by the computer, shot by shot |
| `py outils/verifie_parties.py` | Title screen, languages, end screen and new game |
| `py outils/verifie_records.py` | Records table, saved to a disk image and loaded, disk errors |
| `py outils/verifie_son.py` | Recorded and measured sounds |
| `py outils/verifie_reseau.py` | Network games: end, rematch, losses, departures, disconnections |
| `py reseau/essai_jeu.py C64_ADDRESS` | Full game on a real Commodore 64 Ultimate |

Each test prints `OK` or `ECHEC` (failure) for each point.
