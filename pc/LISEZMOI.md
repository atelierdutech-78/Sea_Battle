# Sea Battle for PC

The Commodore 64 game for Windows, macOS and Linux. Play against the computer, or over the network against a C64 or another PC.

## Start the game

- **Windows**: double-click `Sea-Battle.exe`. If Windows shows "Windows protected your PC", click "More info", then "Run anyway".
- **macOS**: open `Sea-Battle.app`, or open the `.pkg` installer to put the game in Applications. If macOS blocks the game or the installer, open "System Settings", "Privacy & Security", then click "Open Anyway".
- **Linux**: run `./Sea-Battle`. The ALSA and udev libraries are required; most desktops already have them.

These messages appear because the program does not have a paid signature.

## Language

At startup, choose the language with the arrow keys, then Enter: English, French, Spanish, Portuguese or Italian. To change it later, press F7 on the title screen.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | arrow keys, or W A S D | D-pad or left stick |
| Choose the square | letter A to J, digit 1 to 9, 0 for 10; Shift + A and Shift + D for rows A and D | |
| Place, confirm, shoot | Enter (RET) | short press of a button |
| Rotate the ship, change view | Space | hold a button + direction |
| Place the fleet at random | R | |
| On the title screen: help, computer, network, language | F1, F3, F5, F7 | |
| Quit the game | Esc | |

On an AZERTY keyboard, the digits work with or without Shift.

## Play over the network

1. One player starts the server: `Sea-Battle-server` archive from the same release.
2. Choose "TWO PLAYERS ONLINE", then type the server address, for example `192.168.1.50:6464`.
3. Choose a random opponent, a private game, or a code you received.

Your opponent can play on a Commodore 64, in VICE, or with this version. Each player keeps their own language. The game forgets the language and the address when it closes. You can give the address at startup: `Sea-Battle 192.168.1.50:6464`.
