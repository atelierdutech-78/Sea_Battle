# The Amstrad CPC game

Sea Battle for the Amstrad CPC 464 and 6128, in Z80 assembly. Same rules, same five languages, same options and same computer player as the Amiga version, with an Amstrad look: mode 0 and mode 1 on the same screen, raster colors, and AY music and sound effects.

Play alone against the computer, or against another player over the network. The other player can use an Amstrad, a C64, an Amiga or a PC.

You need only Python 3.9 or later to build the game. The assembler is in `outils/assemble.py`. The pictures, the sounds and the music are computed by the build: there is no image or sound file.

The source code, file names and comments are in French.

**Tested in the konCePCja emulator only, not on a real CPC. The USIfAC interface has not been tested.**

## Build

| Windows | macOS, Linux |
|---|---|
| `compile.bat` | `sh compile.sh` |

The build writes three files:

- `Sea-Battle.dsk`: floppy disk, for the 6128 or a 464 with a disc drive. Type `RUN"SEABAT`;
- `Sea-Battle.cdt`: cassette, for the 464. Type `RUN"`, press PLAY, then press a key. Loading takes about four minutes. If a disc drive is connected, type `|TAPE` first;
- `SEABAT.BIN`: the program only, with its AMSDOS header, to copy to your own disc.

## Run in konCePCja

Install [konCePCja](https://github.com/ikari-pl/konCePCja/releases), then run `lance.bat` (Windows) or `sh lance.sh` (macOS, Linux) for a 6128. Add `464` for a 464 with the cassette. If konCePCja is not found, set its path in the `KONCEPCJA` variable.

## Play over the network

The CPC calls the server with a Hayes modem on a serial interface. The protocol is the same as on the C64: see [PROTOCOLE.md](../Docker_Server/PROTOCOLE.md) (in French). The game looks for two interfaces:

- the Amstrad RS232C interface and compatible ones, at 4800 baud, 8 data bits, no parity, 1 stop bit;
- the USIfAC. The game does not change its speed.

1. Start the server: see [Docker_Server/README.md](../Docker_Server/README.md).
2. Run `lance_reseau.bat` (Windows) or `sh lance_reseau.sh` (macOS, Linux). It opens konCePCja with a simulated modem. Keep the terminal open.
3. On the title screen, choose "TWO PLAYERS ONLINE" (F3).
4. Replace the suggested address with the address of your server, for example `192.168.1.50:6464`. Type your name if you want.
5. Choose a random opponent, a private game, or join with a code.

The address and the name are lost when the game restarts. To change the suggested address, edit `serveur.asm`, then build the game.

## Controls

The keyboard and the joystick work at the same time. There is no mouse support: the AMX mouse uses the same lines as the joystick.

| Action | Keyboard | Joystick |
|---|---|---|
| Move | cursor keys, W A S D, or Z Q S D | direction |
| Go to a row | B, C, E to J; SHIFT + A and SHIFT + D for A and D | |
| Go to a column | 1 to 9, and 0 for 10 | |
| Place, confirm, shoot | RETURN | short press of fire |
| Rotate the ship, change view | SPACE | hold fire + direction |
| Place the fleet at random | R | |
| Title screen: help, computer, network, language, settings, records | F1 to F6 on the keypad | direction and fire |
| Settings during a battle | F5 | |
| Back to the title screen, or to the network menu; on the title screen, restart the CPC | ESC | |

## Settings

The settings turn off the music, the sound effects, the sea animation and the shot animation. During a battle, F5 opens the settings when the game waits for the player. Then the battle continues. The settings return to their default values when the game restarts.

## Records

Press F6 on the title screen. The table keeps the last 48 finished games. Cursor up and down change the page. The game saves the records only when you ask:

1. Press S to save, or C (or L) to load.
2. Choose disc A:, disc B: or the cassette.
3. Insert your save disc, already formatted, or your tape. Then press RETURN.

On a disc, the game asks before it replaces a file. Loading replaces the table with the file, then adds the games that you have not saved yet. The `BNRECORD.DAT` file has the same format as on the C64, the Amiga and the PC, after the 128-byte AMSDOS header.

## Files

| File | Contents |
|---|---|
| `bataille_navale.asm` | Startup and game loop |
| `constantes.asm`, `variables.asm` | Firmware calls, constants and memory |
| `systeme.asm` | Takes over the machine, interrupts, inks and modes |
| `graphique.asm` | Texts, board squares and pictures |
| `son.asm` | AY: effects and music |
| `saisie.asm` | Keyboard and joystick |
| `hasard.asm` | Random number generator |
| `plateau.asm` | Board, ships and side panel |
| `placement.asm` | Player placement and random placement |
| `tir.asm` | Shooting, player's turn and views |
| `ordinateur.asm` | Computer's turn |
| `modem.asm` | Serial port, modem, numbered and checked lines |
| `reseau.asm`, `serveur.asm` | Network menu, two-player game, suggested address |
| `ecrans.asm` | Title, language, settings, help and end screens |
| `records.asm` | Records table, saved and loaded |
| `outils/` | Assembler, picture, sound and text generators, disc and tape writers, launchers, checks |
| `genere/` | Files written by the build, not kept in the repository |

## Test

Replace `py` with `python3` on macOS and Linux. The tests run konCePCja without a window. `FOLDER` receives PNG pictures of the screens.

- `py outils/verifie_images.py` reads the disc and the tape images again and compares them with the program. It does not run the game.
- `py outils/verifie_jeu.py [FOLDER]` plays a full win and a full defeat on a 6128, opens every page, and saves and loads the records on a disc, in about 75 seconds.
- `py outils/verifie_reseau.py [FOLDER]` plays network games against a simulated opponent, with a real server started by the test, in about 75 seconds.
- `py outils/verifie_cassette.py [FOLDER]` loads the game from the tape on a 464, and saves and loads the records on a tape, in about 90 seconds.

Each point prints `OK` or `ECHEC` (failure).
