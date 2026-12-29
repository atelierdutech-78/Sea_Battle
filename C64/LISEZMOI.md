# Sea Battle for Commodore 64

`seabat.prg` is the game, ready to run. It works in the [VICE](https://vice-emu.sourceforge.io/) emulator and on a Commodore 64 Ultimate.

## Against the computer

Drag `seabat.prg` into the VICE window. With Python 3.9 or later, you can also run `lance.bat` (Windows) or `sh lance.sh` (macOS).

## Two players, over the network

1. One of the players installs the server: `Sea-Battle-server` archive from the same release.
2. Each player runs `lance_reseau.bat` (Windows) or `sh lance_reseau.sh` (macOS), and keeps the terminal open. Python is required.
3. On the title screen, choose "TWO PLAYERS ONLINE", then type the server address, for example `192.168.1.50:6464`.

If VICE is not found, set the path of `x64sc` in the `VICE` environment variable.

## Language

At startup, choose the language with the cursor keys, then RETURN: English, French, Spanish, Portuguese or Italian. To change it later, press F7 on the title screen.

## Records

Press F2 on the title screen. The table keeps the last 48 finished games, against the computer or over the network, in the order played: opponent, result, number of your shots and time of the battle. A game that a player leaves is not in the table. Cursor up and down change the page.

The game saves the records only when you ask:

1. Press S to save, or C (or L) to load.
2. Choose drive 8 or 9.
3. Insert your save disk, already formatted, then press RETURN.

The game asks before it replaces a file. Loading replaces the table with the file, then adds the games that you have not saved yet. Save before you turn the computer off. The `BN-RECORDS` file has the same format on the C64, the Amiga and the PC.

## Controls

| Action | Keyboard | Joystick (port 2) |
|---|---|---|
| Move | cursor keys, or W A S D | direction |
| Place, confirm, shoot | RETURN | short press of fire |
| Rotate the ship, change view | SPACE | hold fire + direction |
| Place the fleet at random | R | |
| On the title screen: help, records, computer, network, language | F1, F2, F3, F5, F7 | |
| Quit | STOP (Esc in VICE) | |

The rules, the source code and the modem settings are in the GitHub repository.
