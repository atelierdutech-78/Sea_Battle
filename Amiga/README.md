# The Amiga game

Sea Battle for PAL Amiga computers, in 68000 assembly. Same rules, same five languages and same computer player as the C64 version, with a new Amiga look: 32 colors, copper gradients, blitter objects, hardware sprites, sampled sound and title music.

Play alone against the computer, or against another player over the network. The other player can use an Amiga, a C64 or a PC.

You need only Python 3.9 or later to build the game. The assembler is in `outils/assemble.py`. The pictures, the sounds and the music are computed by the build: there is no image or sound file.

The source code, file names and comments are in French.

## Build

| Windows | macOS, Linux |
|---|---|
| `compile.bat` | `sh compile.sh` |

The build writes two files:

- `Sea-Battle.adf`: bootable floppy disk. From the Workbench, open the disk, then double-click the game icon;
- `SeaBattle`: the program alone. To play from a hard disk, copy it with its icon, `SeaBattle.info`.

## Run in FS-UAE

Install [FS-UAE](https://fs-uae.net/), then run `lance.bat` (Windows) or `sh lance.sh` (macOS, Linux). If FS-UAE is not found, set its path in the `FSUAE` variable. You can also insert `Sea-Battle.adf` in any Amiga emulator.

The game works with the free AROS ROM of FS-UAE. To use your own Kickstart, set its path in the `KICKSTART` variable.

## Play over the network

The Amiga calls the server with a Hayes modem on its serial port. The protocol is the same as on the C64: see [PROTOCOLE.md](../Docker_Server/PROTOCOLE.md) (in French).

1. Start the server: see [Docker_Server/README.md](../Docker_Server/README.md).
2. Run `lance_reseau.bat` (Windows) or `sh lance_reseau.sh` (macOS, Linux). It opens FS-UAE with a simulated modem. Keep the terminal open.
3. On the title screen, choose "TWO PLAYERS ONLINE" (F3).
4. Replace the suggested address with the address of your server, for example `192.168.1.50:6464`. A long address, up to 47 characters, continues on a second line. Without a port, the game uses 6464. Type your name if you want.
5. Choose a random opponent, a private game, or join with a code.

The address and the name are lost when the game restarts. To change the suggested address, edit `serveur.asm`, then build the game.

On a real Amiga, use a Wi-Fi modem that understands `ATDT host:port`, set to 9600 baud, 8 data bits, no parity, 1 stop bit, with text responses (`OK`, `CONNECT`, `NO CARRIER`). This has not been tested.

## Requirements

Amiga 500 or later, PAL, 512 KB of chip memory and 512 KB of other memory. Tested in FS-UAE only: A500 with Kickstart 47.111 and with AROS, A1200 with Kickstart 47.111. Not tested on a real Amiga, nor with Kickstart 1.3.

## Controls

The mouse, the keyboard and the joystick (port 2) work at the same time.

| Action | Mouse | Keyboard | Joystick |
|---|---|---|---|
| Move | point | cursor keys, W A S D, or Z Q S D | direction |
| Go to a row | | B, C, E to J; SHIFT + A and SHIFT + D for A and D | |
| Go to a column | | 1 to 9, and 0 for 10 | |
| Place, confirm, shoot | left button | RETURN | short press of fire |
| Rotate the ship, change view | right button | SPACE | hold fire + direction |
| Place the fleet at random | | R | |
| Title screen: help, computer, network, language | left button | F1, F2, F3, F4 | |
| Settings, on the title screen and during a battle | left button on `F5` | F5 | title screen only |
| Records, on the title screen | left button | F6 | |
| Back to the title screen, or to the network menu; on the title screen, quit | | ESC | |

Letters follow the keymap of the system. A game started from the floppy disk uses the keymap of the ROM, which is American.

## Settings

The settings turn off the music, the sound effects, the sea animation and the shot animation. Without the shot animation, the hits and the flames are still pictures. During a battle, F5 opens the settings in a window when the game waits for the player. Then the battle continues. The settings return to their default values when the game restarts.

## Records

Press F6 on the title screen. The table keeps the last 48 finished games, against the computer or over the network, in the order played: opponent, result, number of your shots and time of the battle. A game that a player leaves is not in the table. Cursor up and down change the page.

The game saves the records only when you ask:

1. Press S to save, or C (or L) to load.
2. Choose the floppy disk in DF0: or DF1:, or the hard disk. The hard disk is `DH0:`, or `HD0:` if there is no `DH0:`.
3. For a floppy disk, insert your save disk, already formatted by the system, then press RETURN. Do not use the game disk.

The game asks before it replaces a file. Loading replaces the table with the file, then adds the games that you have not saved yet. Save before you quit the game. The `BN-RECORDS` file has the same format on the C64, the Amiga and the PC.

The system reads and writes the disk: the music stops during that time.

## Files

| File | Contents |
|---|---|
| `bataille_navale.asm` | Startup and game loop |
| `constantes.asm` | Registers, constants and variables |
| `systeme.asm` | Takes over the machine, then gives it back |
| `graphique.asm` | Copper, blitter, sprites and texts |
| `son.asm` | Paula: effects and music |
| `saisie.asm` | Keyboard, mouse and joystick |
| `hasard.asm` | Random number generator |
| `plateau.asm` | Board, ships and side panel |
| `placement.asm` | Player placement and random placement |
| `tir.asm` | Shooting, player's turn and views |
| `ordinateur.asm` | Computer's turn |
| `modem.asm` | Serial port, modem, numbered and checked lines |
| `reseau.asm` | Network menu and two-player game |
| `serveur.asm` | Suggested server address |
| `ecrans.asm` | Title, language, settings, help and end screens |
| `records.asm` | Records table, saved to disk and loaded |
| `amorce.asm` | Boot block of the floppy disk |
| `essai.asm` | Automatic tests, not included in the game |
| `outils/` | Assembler, picture, sound and text generators, floppy disk writer, simulated modem for FS-UAE, tests |
| `genere/` | Files written by the build, not kept in the repository |

The syntax is that of Devpac and vasm. `assemble.py` supports the part used here and rejects the rest with a message.

The texts come from `C64/outils/langues.py`. `outils/genere_textes.py` adds the accents and the texts specific to the Amiga.

## Test

`py outils/verifie_jeu.py [FOLDER]` runs the game in FS-UAE in about 15 seconds. Replace `py` with `python3` on macOS. It checks 1000 random fleets, 400 games by the computer, a full scripted game, the sound channels and the mouse. `FOLDER` receives a PNG picture of each screen.

`py outils/verifie_reseau.py [FOLDER]` plays network games in FS-UAE against a simulated opponent, with a real server started by the test, in about 80 seconds. It checks a win and a rematch, a private game, a wrong code, a defeat, departures, lost bytes and a missing modem.

`py outils/verifie_records.py [FOLDER]` saves and loads the records on real floppy disk images and on a hard disk, in about 15 seconds. It then reads the files again and compares them.

Each point prints `OK` or `ECHEC` (failure).
