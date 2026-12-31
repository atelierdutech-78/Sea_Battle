# Sea Battle for Commodore 64, Amiga, Amstrad CPC and PC

Version 0.3.0

Sea Battle is a Battleship game. Play alone against the computer, or against another player over the network. The game runs on PAL Commodore 64 computers, in 6502 assembly, on PAL Amiga computers, in 68000 assembly, on Amstrad CPC 464 and 6128 computers, in Z80 assembly, and on Windows, macOS and Linux, in Rust. The versions have the same rules and can play against each other. The game text is available in English, French, Spanish, Portuguese and Italian. A records table keeps the last 48 games and can be saved to disk, or to tape on the Amstrad. A server connects the two players and runs in Docker.

| Folder | Contents | Setup |
|---|---|---|
| [`C64/`](C64/README.md) | C64 game source code, assembler and tests | Build and play on Windows or macOS |
| [`Amiga/`](Amiga/README.md) | Amiga game source code, in 68000 assembly | Build and play on Windows or macOS |
| [`Amstrad/`](Amstrad/README.md) | Amstrad CPC 464 and 6128 game source code, in Z80 assembly | Build and play on Windows or macOS |
| [`pc/`](pc/README.md) | PC version source code, in Rust, and tests | Build and play on Windows, macOS or Linux |
| [`icons/`](icons/) | Icons of the PC version, and their source | |
| [`Docker_Server/`](Docker_Server/README.md) | Two-player server, in Docker | Install on Windows or macOS |

The code comments, file names and some detailed documents are in French.

## Play without building

Open the **Releases** page of this repository.

On Windows: download `Sea-Battle-pc-0.3.0-windows-setup.exe` and open it. It installs the version for your processor: Intel, AMD or ARM. The installer is not signed: if Windows shows "Windows protected your PC", click "More info", then "Run anyway".

On another PC, or without installing: download the `Sea-Battle-pc` archive for your system, extract it and run the game.

On C64:

1. Download `Sea-Battle-c64-0.3.0.zip` and extract it.
2. Open `seabat.prg` in the [VICE](https://vice-emu.sourceforge.io/) emulator, or load it on a Commodore 64 Ultimate.

On Amiga: download `Sea-Battle-amiga-0.3.0.adf`. Insert it in an emulator, or write it to a floppy disk. The Amiga starts the game from the disk. From the Workbench, open the disk, then double-click the game icon.

On Amstrad CPC, tested in the [konCePCja](https://github.com/ikari-pl/konCePCja/releases) emulator only:

- 6128, or 464 with a disc drive: insert `Sea-Battle-amstrad-0.3.0.dsk`, then type `RUN"SEABAT`.
- 464: insert `Sea-Battle-amstrad-0.3.0.cdt`, type `RUN"`, press PLAY, then press a key. Loading takes about four minutes.
- To use your own disc: copy `SEABAT.BIN` to it. The file already has its AMSDOS header.

You need the server only for network games. The game against the computer works on its own.

## Release files

| File | Contents |
|---|---|
| `seabat.prg` | C64 game only |
| `Sea-Battle-c64-0.3.0.zip` | C64 game, simulated modem for VICE and launch scripts |
| `Sea-Battle-amiga-0.3.0.adf` | Amiga game, bootable floppy disk |
| `Sea-Battle-amstrad-0.3.0.dsk` | Amstrad game, disc for the CPC 6128 |
| `Sea-Battle-amstrad-0.3.0.cdt` | Amstrad game, cassette for the CPC 464 |
| `SEABAT.BIN` | Amstrad game only, with its AMSDOS header |
| `Sea-Battle-server-0.3.0.zip` | Server, ready for Docker |
| `Sea-Battle-pc-0.3.0-windows-setup.exe` | PC version, installer for Windows on Intel, AMD or ARM |
| `Sea-Battle-pc-0.3.0-windows-x64.zip` | PC version, Windows on Intel or AMD |
| `Sea-Battle-pc-0.3.0-windows-arm64.zip` | PC version, Windows on ARM |
| `Sea-Battle-pc-0.3.0-macos.pkg` | PC version, installer for macOS on Apple silicon or Intel |
| `Sea-Battle-pc-0.3.0-linux-x64.tar.gz` | PC version, Linux on Intel or AMD |
| `SHA256SUMS.txt` | Checksums |

## Prepare a release

Version numbers use the form `MAJOR.MINOR.PATCH`.

1. Change the number in `VERSION`, `Docker_Server/serveur.py`, `Docker_Server/compose.yaml`, `pc/Cargo.toml` and the README files. Run `cargo check` in `pc/` to update `Cargo.lock`.
2. Add a section to `CHANGELOG.md`.
3. Commit your changes, then create and push the tag:

   ```
   git tag v0.3.0
   git push origin main v0.3.0
   ```

4. GitHub Actions builds and tests the Windows version, builds the server, then creates a draft release with the C64, Amiga, Amstrad, Windows and server files.
5. Build the macOS version on a Mac and the Linux version on Linux with `pc/outils/paquet.py`. Copy all the PC archives to `dist/`, then run `release.py` to update `SHA256SUMS.txt`.
6. On GitHub, open **Releases** and add the macOS and Linux archives to the draft. Replace the C64, server and `SHA256SUMS.txt` files with those from `dist/`. Review the draft and publish it.

To prepare the files on your own computer, run `pc/outils/paquet.py` with the target for your system, then `release.py`. The files are written to `dist/`. The macOS version can only be built on a Mac. Give both Windows targets together to also get the Windows installer: it needs [Inno Setup](https://jrsoftware.org/isinfo.php) 6.3 or later. If the GitHub build does not find Inno Setup, add the installer to the draft by hand.
