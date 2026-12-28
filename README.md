# Bataille navale pour Commodore 64 et PC

Version 0.1.0

Un joueur contre l'ordinateur, ou deux joueurs en réseau. Le jeu existe pour Commodore 64 PAL, en assembleur 6502, et pour Windows, macOS et Linux, en Rust. Les deux versions ont le même écran et jouent ensemble. Les textes sont en anglais, français, espagnol, portugais ou italien, au choix. Le serveur relie les deux joueurs et tourne dans Docker.

| Dossier | Contenu | Installation |
|---|---|---|
| [`C64/jeu/`](C64/jeu/README.md) | Code du jeu pour C64, assembleur et tests | Compiler et jouer sur Windows ou macOS |
| [`C64/pc/`](C64/pc/README.md) | Code de la version PC, en Rust, et tests | Compiler et jouer sur Windows, macOS ou Linux |
| [`Docker_Server/`](Docker_Server/README.md) | Serveur pour deux joueurs, dans Docker | Installer sur Windows ou macOS |

## Jouer sans compiler

Ouvrez la page **Releases** de ce dépôt.

Sur PC : téléchargez l'archive `bataille-navale-pc` de votre système, décompressez-la et lancez le jeu.

Sur C64 :

1. Téléchargez `bataille-navale-c64-0.1.0.zip` et décompressez-le.
2. Ouvrez `bataille_navale.prg` dans l'émulateur [VICE](https://vice-emu.sourceforge.io/), ou chargez-le sur un Commodore 64 Ultimate.

Le serveur sert seulement au jeu en réseau. Contre l'ordinateur, le jeu marche seul.

## Fichiers d'une release

| Fichier | Contenu |
|---|---|
| `bataille_navale-0.1.0.prg` | Le jeu seul |
| `bataille-navale-c64-0.1.0.zip` | Le jeu, le modem simulé pour VICE et les scripts de lancement |
| `bataille-navale-serveur-0.1.0.zip` | Le serveur, prêt pour Docker |
| `bataille-navale-pc-0.1.0-windows-x64.zip` | Version PC, Windows Intel ou AMD |
| `bataille-navale-pc-0.1.0-windows-arm64.zip` | Version PC, Windows ARM |
| `bataille-navale-pc-0.1.0-macos.zip` | Version PC, macOS puce Apple ou Intel |
| `bataille-navale-pc-0.1.0-linux-x64.tar.gz` | Version PC, Linux Intel ou AMD |
| `SHA256SUMS.txt` | Sommes de contrôle |

## Préparer une release

Le numéro de version suit la forme `MAJEUR.MINEUR.CORRECTIF`.

1. Changez le numéro dans `VERSION`, `Docker_Server/serveur.py`, `Docker_Server/compose.yaml`, `C64/pc/Cargo.toml` et les README. Lancez `cargo check` dans `C64/pc/` : il met `Cargo.lock` à jour.
2. Ajoutez une section dans `CHANGELOG.md`.
3. Faites un commit, puis créez et envoyez le tag :

   ```
   git tag v0.1.0
   git push origin main v0.1.0
   ```

4. GitHub Actions compile et teste les versions PC, construit le serveur, puis crée un brouillon de release avec tous les fichiers.
5. Sur GitHub, ouvrez **Releases**, relisez le brouillon et publiez-le.

Pour préparer les fichiers sur votre ordinateur, lancez `C64/pc/outils/paquet.py` avec la cible de votre système, puis `release.py`. Les fichiers sont dans `dist/`. Une version macOS se compile seulement sur un Mac.
