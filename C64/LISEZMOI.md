# Sea Battle for Commodore 64

`Sea-Battle.prg` is the game, ready to run. It works in the [VICE](https://vice-emu.sourceforge.io/) emulator and on a Commodore 64 Ultimate.

## Against the computer

Drag `Sea-Battle.prg` into the VICE window. With Python 3.9 or later, you can also run `lance.bat` (Windows) or `sh lance.sh` (macOS).

## Two players, over the network

1. One of the players installs the server: `Sea-Battle-server` archive from the same release.
2. Each player runs `lance_reseau.bat` (Windows) or `sh lance_reseau.sh` (macOS), and keeps the terminal open. Python is required.
3. On the title screen, choose "TWO PLAYERS ONLINE", then type the server address, for example `192.168.1.50:6464`.

If VICE is not found, set the path of `x64sc` in the `VICE` environment variable.

## Language

At startup, choose the language with the cursor keys, then RETURN: English, French, Spanish, Portuguese or Italian. To change it later, press F7 on the title screen.

## Controls

| Action | Keyboard | Joystick (port 2) |
|---|---|---|
| Move | cursor keys, or W A S D | direction |
| Place, confirm, shoot | RETURN | short press of fire |
| Rotate the ship, change view | SPACE | hold fire + direction |
| Place the fleet at random | R | |
| On the title screen: help, computer, network, language | F1, F3, F5, F7 | |
| Quit | STOP (Esc in VICE) | |

The rules, the source code and the modem settings are in the GitHub repository.
