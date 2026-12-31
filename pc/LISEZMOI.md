# Sea Battle for PC

The Commodore 64 game for Windows, macOS and Linux. Play against the computer, or over the network against a C64 or another PC.

## Start the game

- **Windows**: open the `windows-setup.exe` installer, or double-click `Sea-Battle.exe` from the archive. If Windows shows "Windows protected your PC", click "More info", then "Run anyway".
- **macOS**: open `Sea-Battle.app`, or open the `.pkg` installer to put the game in Applications. If macOS blocks the game or the installer, open "System Settings", "Privacy & Security", then click "Open Anyway".
- **Linux**: run `./Sea-Battle`. The ALSA and udev libraries are required; most desktops already have them.

These messages appear because the program does not have a paid signature.

## Language

At the first start, choose the language with the arrow keys, then Enter: English, French, Spanish, Portuguese or Italian. To change it later, press F4 on the title screen.

## Settings

Press F5 on the title screen to open the settings. Enter on the theme line changes the look and the sound of the game: C64, Amiga or Amstrad CPC. The rules and the controls stay the same.

The Amiga and Amstrad themes have a title music and more settings: music, sound effects, sea animation and shot animation. The C64 theme has only the sound effects setting.

During a battle, F5 also opens the settings when the game waits for you. Then the battle continues. In a network game, your opponent waits.

The game keeps the language and the settings when it closes, in `settings.txt`:

- Windows: `%APPDATA%\Sea Battle`
- macOS: `~/Library/Application Support/Sea Battle`
- Linux: `~/.config/sea-battle`

Delete this file to go back to the first start.

## Records

Press F6 on the title screen. The table keeps the last 48 finished games, against the computer or over the network, in the order played: opponent, result, number of your shots and time of the battle. A game that a player leaves is not in the table. The up and down arrow keys change the page.

- S saves the records. Choose the folder and the file name. The game saves only when you ask: save before you quit.
- C (or L) loads them. Loading replaces the table with the file, then adds the games that you have not saved yet.

The `BN-RECORDS` file has the same format on the C64, the Amiga and the PC.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | arrow keys, or W A S D | D-pad or left stick |
| Choose the square | letter A to J, digit 1 to 9, 0 for 10; Shift + A and Shift + D for rows A and D | |
| Place, confirm, shoot | Enter (RET) | short press of a button |
| Rotate the ship, change view | Space | hold a button + direction |
| Place the fleet at random | R | |
| On the title screen: help, computer, network, language, settings, records | F1, F2, F3, F4, F5, F6 | |
| Quit the game | Esc | |

On an AZERTY keyboard, the digits work with or without Shift.

## Play over the network

1. One player starts the server: `Sea-Battle-server` archive from the same release.
2. Choose "TWO PLAYERS ONLINE", then type the server address, for example `192.168.1.50:6464`.
3. Choose a random opponent, a private game, or a code you received.

Your opponent can play on a Commodore 64, in VICE, or with this version. Each player keeps their own language. The game forgets the server address when it closes. You can give the address at startup: `Sea-Battle 192.168.1.50:6464`.
