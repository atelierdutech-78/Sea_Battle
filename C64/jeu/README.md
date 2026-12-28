# Le jeu

Bataille navale pour Commodore 64 PAL, en assembleur 6502. Le jeu contre l'ordinateur marche sans extension. Le réseau demande un modem SwiftLink, comme celui du Commodore 64 Ultimate.

La compilation demande seulement Python 3.9 ou plus récent. L'assembleur est dans `outils/assemble.py`.

## Compiler sur Windows

1. Installez Python : `winget install Python.Python.3.13`, ou le programme de [python.org](https://www.python.org/downloads/). Fermez puis rouvrez le terminal.
2. Vérifiez : `py --version`.
3. Double-cliquez sur `compile.bat`, ou lancez-le dans un terminal ouvert dans ce dossier :

   ```powershell
   .\compile.bat
   ```

Le script écrit `bataille_navale.prg`.

## Compiler sur macOS

1. Vérifiez Python : `python3 --version`. S'il manque, acceptez l'installation proposée par macOS, ou prenez le programme de [python.org](https://www.python.org/downloads/).
2. Ouvrez le Terminal dans ce dossier, puis lancez :

   ```sh
   sh compile.sh
   ```

Le script écrit `bataille_navale.prg`.

## Lancer dans VICE

1. Installez VICE :
   - Windows : prenez la version GTK3 sur [le site de VICE](https://vice-emu.sourceforge.io/), puis décompressez-la ;
   - macOS : `brew install vice` avec [Homebrew](https://brew.sh/), ou [la version macOS du site](https://vice-emu.sourceforge.io/macosx.html).
2. Lancez le jeu :

| Action | Windows | macOS |
|---|---|---|
| Jouer contre l'ordinateur | `lance.bat` | `sh lance.sh` |
| Jouer avec le modem simulé | `lance_reseau.bat` | `sh lance_reseau.sh` |

Les scripts cherchent `x64sc` dans le `PATH` et dans les dossiers habituels. S'ils ne le trouvent pas, donnez son chemin dans la variable `VICE` :

```powershell
$env:VICE = "D:\vice\bin\x64sc.exe"; .\lance.bat
```

```sh
VICE=/chemin/vers/x64sc sh lance.sh
```

Vous pouvez aussi glisser `bataille_navale.prg` dans la fenêtre de VICE.

## Langues

Au départ, le jeu demande la langue : anglais, français, espagnol, portugais ou italien. Pour changer ensuite, choisissez « F7  LANGUE » au titre. Pendant une partie, revenez d'abord au titre avec STOP. La langue choisie est perdue à l'arrêt.

En réseau, chaque joueur garde sa langue.

## Jouer en réseau

1. Lancez le serveur : voir [Docker_Server/README.md](../../Docker_Server/README.md).
2. Sur le Commodore 64 Ultimate, chargez `bataille_navale.prg`. Sur un ordinateur, lancez `lance_reseau`, et gardez le terminal ouvert.
3. Au titre, choisissez « DEUX JOUEURS EN RESEAU ».
4. Remplacez l'adresse proposée par celle de votre serveur, par exemple `192.168.1.50:6464`. Tapez votre nom si vous voulez.
5. Choisissez : un joueur au hasard, une partie privée, ou rejoindre avec un code.

L'adresse et le nom tapés sont perdus à l'arrêt. Pour changer l'adresse proposée, modifiez `serveur.asm`, puis compilez.

Réglages du Commodore 64 Ultimate, dans `Modem Settings` :

| Réglage | Valeur |
|---|---|
| `Modem Interface` | `ACIA / SwiftLink` |
| `ACIA (6551) Mapping` | `DE00/NMI` |
| `Hardware Mode` | `SwiftLink` |
| `Drop connection on DTR low` | `Enabled` |

Les noms, l'adresse et le code se tapent au clavier. Le joystick suffit pour le reste.

## Règles

- Le plateau a 10 lignes (A à J) et 10 colonnes (1 à 10).
- Chaque camp a 5 bateaux, soit 17 cases :

| Bateau | Nombre | Cases |
|---|---|---|
| Porte-avions | 1 | 5 |
| Croiseur | 1 | 4 |
| Sous-marin | 2 | 3 |
| Torpilleur | 1 | 2 |

- Un bateau est horizontal ou vertical. Deux bateaux peuvent se toucher, mais pas se superposer.
- Un tir donne « à l'eau », « touché » ou « coulé ».
- Le joueur qui touche ou coule rejoue. Après un tir à l'eau, la main passe à l'autre camp.
- Une case déjà jouée est refusée. Le joueur garde son tour.
- Le premier camp qui touche les 17 cases adverses gagne.

## Commandes

Le clavier et le joystick (port 2) marchent en même temps.

| Action | Clavier | Joystick |
|---|---|---|
| Commencer, rejouer | RETURN | feu bref |
| Déplacer le bateau ou le viseur | curseurs, ou W A S D | direction |
| Aller à une ligne | B, C, E à J ; SHIFT + A et SHIFT + D pour A et D | |
| Aller à une colonne | 1 à 9, et 0 pour 10 | |
| Poser le bateau, confirmer la flotte, tirer | RETURN | feu bref |
| Tourner le bateau (placement) | ESPACE | feu tenu + direction |
| Changer de vue (tirs, fin de partie) | ESPACE | feu tenu + direction |
| Placer toute la flotte au hasard (placement) | R | |
| Au titre : aide, ordinateur, réseau, langue | F1, F3, F5, F7 | |
| Choisir dans un menu | curseurs haut et bas, ou W et S, RETURN | haut, bas, feu bref |
| Quitter : retour au titre, ou au menu réseau | STOP (Échap dans VICE) | |

## Affichage

- Bateau en cours de placement : jaune si la place est libre, rouge clair si une case est occupée.
- Bateau coulé : dessiné en entier, en jaune.
- Écran de fin : nombre de tirs du vainqueur et flotte de l'ordinateur. ESPACE montre l'autre flotte.

## Jeu de l'ordinateur

1. **Chasse** : il tire au hasard sur une case où colonne + ligne est pair, puis sur les autres cases.
2. **Poursuite** : après un « touché », il essaie les cases voisines. Après deux touchés alignés, il continue dans l'axe, puis à l'autre bout.
3. Après un « coulé », il revient à la chasse, sauf s'il reste une case touchée d'un autre bateau.

Il choisit seulement avec les résultats de ses tirs. Il ne lit jamais la flotte du joueur.

## Fichiers

| Fichier | Contenu |
|---|---|
| `bataille_navale.asm` | Départ, boucle de jeu, caractères redéfinis |
| `constantes.asm` | Adresses, couleurs, variables |
| `hasard.asm` | Générateur aléatoire (LFSR de 32 bits) |
| `saisie.asm` | Clavier et joystick |
| `plateau.asm` | Dessin du plateau, des bateaux et du message |
| `placement.asm` | Placement du joueur et placement au hasard |
| `tir.asm` | Tir, tour du joueur, vues, viseur |
| `ordinateur.asm` | Tour de l'ordinateur |
| `ecrans.asm` | Écran titre, aide, choix de la langue et écran de fin |
| `langue.asm` | Texte affiché par numéro, dans la langue choisie |
| `langues.asm` | Textes et grands titres des cinq langues. Fichier produit, à ne pas modifier |
| `modem.asm` | Modem, lignes numérotées et contrôlées |
| `reseau.asm` | Menu réseau et partie à deux |
| `serveur.asm` | Adresse de serveur proposée |
| `bords.asm` | Bords ouverts : titre en haut, message en bas |
| `son.asm` | Sons du SID |
| `donnees_ecran.asm` | Caractères et écran de départ. Fichier produit, à ne pas modifier |
| `BATAILLE_NAVALE_C64.md` | Spécification |
| `LISEZMOI.md` | Notice mise dans l'archive du jeu |
| `outils/` | Assembleur, générateur de données et tests |
| `reseau/` | Modem simulé pour VICE et essais de liaison |

La syntaxe est celle de C64Studio. `assemble.py` en comprend la partie utilisée ici ; il refuse le reste avec un message.

Pour changer un caractère ou l'écran de départ, modifiez la spécification, lancez `outils/genere_donnees.py` avec Python, puis compilez.

Pour changer un texte, modifiez `outils/langues.py`, lancez-le avec Python, puis compilez. Il refuse un texte trop long. La version PC lit la même table : relancez aussi `pc/outils/genere_donnees.py`.

## Mémoire

| Adresse | Contenu |
|---|---|
| `$0400` | Écran |
| `$0801` | Programme. Il doit finir avant `$33C0` |
| `$33C0` | Sprites du titre et du message |
| `$37C0` | Sprite du viseur |
| `$3800` | Jeu de caractères |
| `$4000`-`$43FF` | Grilles et variables |
| `$4400`-`$47FF` | Réseau : variables, lignes et file de réception |
| `$4800` | Textes et grands titres des cinq langues. Ils doivent finir avant `$A000` |

## Tests

Les tests lancent le jeu dans VICE et comparent la mémoire avec le résultat attendu. Remplacez `py` par `python3` sur macOS. Ils ont été lancés sur Windows seulement.

| Commande | Contrôle |
|---|---|
| `py outils/verifie_ecran.py` | Écran, couleurs et caractères de la spécification |
| `py outils/verifie_placement.py` | Saisie, et 1280 flottes au hasard |
| `py outils/verifie_tir.py` | Tir, règles, viseur et vues |
| `py outils/verifie_ordinateur.py` | 400 parties de l'ordinateur, tir par tir |
| `py outils/verifie_parties.py` | Écran titre, langues, écran de fin et nouvelle partie |
| `py outils/verifie_son.py` | Sons enregistrés et mesurés |
| `py outils/verifie_reseau.py` | Parties en réseau : fin, revanche, pertes, départs, coupures |
| `py reseau/essai_jeu.py ADRESSE_DU_C64` | Partie complète sur un vrai Commodore 64 Ultimate |

Chaque test affiche `OK` ou `ECHEC` pour chaque point.
