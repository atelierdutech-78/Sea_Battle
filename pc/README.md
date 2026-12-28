# La version PC

Version 0.1.0

La bataille navale du Commodore 64 pour Windows, macOS et Linux, en Rust. Les écrans, les règles, les commandes et les sons suivent la version C64. En réseau, elle utilise le même serveur : un PC peut jouer contre un C64, dans VICE ou réel, ou contre un autre PC.

Pour jouer sans compiler, prenez l'archive `bataille-navale-pc` de votre système dans les Releases. Les commandes sont dans [LISEZMOI.md](LISEZMOI.md).

## Compiler

Rust 1.85 ou plus récent est nécessaire : voir [rustup.rs](https://rustup.rs/).

| Système | À installer avant Rust |
|---|---|
| Windows | Visual Studio Build Tools, avec « Développement Desktop en C++ » |
| macOS | Outils en ligne de commande : `xcode-select --install` |
| Debian, Ubuntu | `sudo apt install build-essential pkg-config libasound2-dev libudev-dev libwayland-dev libxkbcommon-dev` |

Dans ce dossier, sur les trois systèmes :

```
cargo run --release
```

Le programme est dans `target/release/`. Pour donner l'adresse du serveur au lancement :

```
cargo run --release -- 192.168.1.50:6464
```

## Différences avec le C64

- La fenêtre change de taille. Le fond bleu remplit les marges.
- La liaison est directe, sans modem.
- STOP devient Échap, et le joystick devient une manette. Les textes à l'écran le disent.
- Les lettres sont redessinées, car la ROM de caractères du C64 est protégée.
- Un clavier AZERTY donne les chiffres sans Maj.

## Fichiers

| Fichier | Contenu |
|---|---|
| `src/jeu.rs` | Déroulement : menus, placement, tours, fin, réseau |
| `src/regles.rs`, `src/ordinateur.rs` | Flottes et tirs, choix de l'ordinateur |
| `src/reseau.rs` | Liaison avec le serveur, voir [PROTOCOLE.md](../Docker_Server/PROTOCOLE.md) |
| `src/ecran.rs`, `src/police.rs` | Écran de 40 x 25 caractères, et dessin des caractères |
| `src/donnees.rs`, `src/langues.rs` | Plateau et bateaux, textes des cinq langues : produits par `outils/genere_donnees.py` |
| `src/sid.rs`, `src/son.rs` | Voix du SID et effets sonores |
| `src/saisie.rs`, `src/fenetre.rs` | Commandes, puis fenêtre, clavier, manette et son du PC |

## Tests

```
cargo test
```

Python 3.9 ou plus récent est nécessaire : les tests lancent le vrai serveur.

- `tests/ecrans.rs` joue les mêmes touches que sur le C64 et compare 77 écrans avec ceux de la version C64, dans les cinq langues.
- `tests/reseau.rs` joue des parties complètes entre deux versions PC.
- `outils/essai_c64.py` joue deux parties entre la version PC et la version C64 dans VICE : `py outils/essai_c64.py`, ou `python3` sur macOS et Linux.

Les textes viennent de `C64/jeu/outils/langues.py`. Si un texte ou un écran du C64 change, lancez `outils/genere_donnees.py`, puis `outils/capture_c64.py`.
