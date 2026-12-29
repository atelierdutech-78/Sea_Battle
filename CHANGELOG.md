# Versions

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
