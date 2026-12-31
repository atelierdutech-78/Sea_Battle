# Versions

## 0.2.0

Versions 0.1.0, 0.1.1 and 0.2.0 can play together.

- New Amiga version, on a floppy disk that starts the game. The Workbench also shows the disk and the game icon.
- Records table on the C64 (F2), the Amiga and the PC (F6): the last 48 games, saved to a file that the three versions can read.
- PC: C64 and Amiga themes, each with its own sounds. The game keeps the language and the settings.
- PC: the title menu uses the F1 to F6 keys.
- Windows: new installer, a single file for Intel, AMD and ARM.
- Network: the opponent confirms each shot before the next one.
- The server address can have 47 characters, on two lines.

## 0.1.1

The game does not change. Versions 0.1.0 and 0.1.1 can play together.

- Release files and the PC program are now named `Sea-Battle`. The C64 program is named `seabat.prg`, a short name that fits on a C64 disk.
- The PC window title is now "Sea Battle".
- The PC version now has its own icon.
- macOS: new `.pkg` installer, for Apple silicon and Intel.
- The README files, the notices and this changelog are now in English.
- New folder layout for the source code: `C64`, `pc` and `Docker_Server`.

## 0.1.0

First published version.

- PC version for Windows, macOS and Linux, in Rust. It plays over the network against the C64 version.
- Choice of five languages: English, French, Spanish, Portuguese and Italian.
- Help page, and F1, F3, F5, F7 keys on the title screen.
- Game against the computer, with keyboard or joystick.
- Two-player network game, with a SwiftLink modem: random opponent or private game with a code.
- Server for several games at the same time, in Docker.
- Assembler in Python: the game builds on Windows and macOS without any other tool.
