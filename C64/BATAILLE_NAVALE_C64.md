# Bataille navale pour Commodore 64

Spécification à lire avant de coder. Objectif : un jeu de bataille navale jouable sur C64 (PAL, sans extension), un joueur contre l'ordinateur, en mode texte 40 × 25 avec des caractères redéfinis pour les bateaux.

L'écran, les caractères et les compositions de bateaux ci-dessous ont été dessinés dans l'éditeur « Grille écran C64 ». **Ils sont validés : les reprendre tels quels.** Rien n'a encore été testé sur un C64 ou un émulateur.

## Décisions

| Sujet | État |
|---|---|
| Plateau, bateaux, écran | Décidé, voir plus bas |
| Langage | Assembleur 6502, syntaxe C64Studio, comme le projet existant `bataille_navale.asm` |
| Affichage des deux flottes | Décidé : un seul plateau à l'écran, une touche pour basculer entre « tirs » et « ma flotte » |
| Commandes | Décidé : joystick port 2, et au clavier curseurs, W A S D, ou une lettre et un chiffre (SHIFT + A et SHIFT + D pour les lignes A et D) |

## Projet existant

Cette section décrit la première version du jeu. Elle n'est pas dans ce dépôt.

| Fichier | Rôle |
|---|---|
| `bataille_navale.asm` | Source actuel, à corriger ou réécrire |
| `build.bat`, `launch.bat`, `ASSEMBLE_ET_LANCE.bat` | Ouverture de C64Studio, lancement de VICE |
| `README.md`, `INDEX.md` | Documentation |

Outils de l'époque : C64Studio et VICE.

### Problèmes relevés dans `bataille_navale.asm`

Relevés à la lecture, sans assembler. Le jeu ne peut pas fonctionner en l'état, malgré les fonctions cochées dans le README.

**Assemblage et démarrage**

1. `TEMP_B` est utilisé mais jamais défini.
2. `-do_place:` est déclaré avec un tiret, mais appelé par `jmp do_place`.
3. Plusieurs `bne place_next` / `bcs place_next` sont probablement trop loin (limite de 128 octets) : inverser le test et utiliser `jmp`.
4. L'en-tête BASIC est faux : `SYS 2061` tombe sur l'octet haut de `!word start`, puis sur les textes, pas sur le code.
5. Les variables en `$0300`-`$0309` écrasent des vecteurs du BASIC. Les déplacer.

**Placement**

6. La fin de `SHIP_DATA` est testée sur le numéro du bateau au lieu de sa taille : la boucle ne s'arrête pas au 0.
7. La touche V tombe dans `set_horiz` : le placement vertical est impossible.
8. `PLAYER_GRID,x` ignore la ligne : tous les bateaux vont sur la première. L'index doit être `ligne * 10 + colonne`.
9. `position + taille = 10` est refusé alors que c'est valide : comparer avec 11.
10. Un placement refusé revient à `place_next` sans `pla` : la pile se décale et `y` est perdu.
11. **Les bateaux de l'ordinateur ne sont jamais placés** : aucun tir du joueur ne peut toucher.

**Jeu**

12. `check_win` renvoie toujours 0 : la partie ne finit jamais.
13. « COULE » n'est jamais affiché et aucun plateau n'est dessiné.
14. `IA_HUNT_MODE` est écrit mais jamais lu : l'ordinateur tire toujours au hasard.
15. La colonne 10 ne peut pas être saisie.
16. La lettre est lue comme colonne, alors que sur le plateau elle désigne la **ligne**.
17. Le hasard vient de deux lectures rapprochées de `$D012`, donc liées entre elles : utiliser un vrai générateur (LFSR), initialisé au premier appui de touche.

**Scripts `.bat`**

18. Des lignes d'affichage n'ont pas de `echo` (`====`, `RUN`, `- Format: PRG`) et provoquent des erreurs.
19. L'option VICE `-autostartprg` est à vérifier ; l'option habituelle est `-autostart`.

Vu l'étendue des corrections, une réécriture propre est conseillée, en gardant une copie de l'ancien source.

### En-tête BASIC correct

```asm
* = $0801
    !word fin_basic
    !word 10
    !byte $9e
    !text "2061"
    !byte 0
fin_basic:
    !word 0
; ici, adresse 2061 ($080D) : le code commence
start:
```

## Règles

- Plateau de 10 × 10 : lignes A à J, colonnes 1 à 10.
- Flotte de chaque camp : 17 cases au total.

| Bateau | Clé | Nombre | Cases | Caractères à l'écran |
|---|---|---|---|---|
| Porte-avions | `pa` | 1 | 5 | 9 |
| Croiseur | `cr` | 1 | 4 | 7 |
| Sous-marin | `sm` | 2 | 3 | 5 |
| Torpilleur | `to` | 1 | 2 | 3 |

- Placement horizontal ou vertical, sans dépasser ni se superposer. Le contact entre bateaux est autorisé.
- Un tir donne « à l'eau », « touché » ou « coulé ». Une case déjà jouée est refusée, sans perdre son tour.
- **Le joueur qui touche ou coule recommence.** Sinon, la main passe à l'adversaire.
- La partie est gagnée quand les 17 cases adverses sont touchées.

## Déroulement

1. Au départ, choix de la langue : anglais, français, espagnol, portugais ou italien.
2. Écran titre. F1 ouvre l'aide, F3 joue contre l'ordinateur, F5 joue en réseau, F7 change la langue.
3. Placement du joueur : choix de la case, rotation, validation ; option de placement aléatoire.
4. Placement aléatoire de l'ordinateur.
5. Tours de jeu, avec message en ligne 24.
6. Écran de fin, puis nouvelle partie.

## Géométrie de l'écran

Coordonnées à partir de 0. Écran en 1024 (`$0400`), couleurs en 55296 (`$D800`).

```
adresse écran   = 1024  + ligne * 40 + colonne
adresse couleur = 55296 + ligne * 40 + colonne
```

- Cadre du plateau : colonnes 2 à 22, lignes 3 à 23. Une case = un caractère, plus un caractère de trait entre les cases.
- Centre de la case (`cx`, `cy`), chacun de 0 à 9 : **colonne = 3 + 2·cx, ligne = 4 + 2·cy**.
- Chiffres 1 à 10 en ligne 2, lettres A à J en colonne 1.
- Légende à droite, colonnes 25 à 39. « STOP=RETOUR » en ligne 23. Titre en ligne 0, message en ligne 24.
- Ces deux lignes sont écrites en bleu sur bleu. Des sprites montrent le titre dans le bord haut et le message dans le bord bas (`bords.asm`).
- Écran de fin : la ligne 0 contient le nom de la flotte, la ligne 1 le résultat, 24 caractères au plus, colonnes 8 à 31. Des sprites le montrent dans le bord haut, sous le titre.
- Un bateau de `n` cases occupe `2n - 1` caractères : il recouvre aussi les traits entre ses cases.

Pour redessiner le fond dans le cadre :

| Colonne | Ligne | Code écran |
|---|---|---|
| paire | paire | 93 (vertical) |
| impaire | impaire | 64 (horizontal) |
| paire | impaire | 91 (croisement) |
| impaire | paire | 32 (case vide) |

Sur le bord du cadre : coins 112, 110, 109, 125 (haut gauche, haut droite, bas gauche, bas droite) ; jonctions 114 (haut), 113 (bas), 107 (gauche), 115 (droite).

## Couleurs

| Élément | Couleur |
|---|---|
| Fond (53281) et bordure (53280) | 6 bleu |
| Traits du plateau | 14 bleu clair |
| Textes | 1 blanc |
| Titre, touché | 7 jaune |
| Message, à l'eau | 3 cyan |
| Bateaux | 15 gris clair |

## Caractères redéfinis

26 caractères de 8 octets, du haut vers le bas, bit 7 à gauche. `_h` = horizontal, `_v` = vertical.

| Code écran | Nom | Octets |
|---|---|---|
| 66 | `bow_h` | 0,7,63,127,127,63,7,0 |
| 67 | `hull_h` | 0,255,255,255,255,255,255,0 |
| 68 | `tur_h` | 0,255,241,1,1,241,255,0 |
| 69 | `tow_h` | 0,255,195,219,219,195,255,0 |
| 70 | `stern_h` | 0,252,254,254,254,254,252,0 |
| 71 | `cbow_h` | 0,127,255,195,195,255,127,0 |
| 72 | `run_h` | 0,255,255,135,135,255,255,0 |
| 76 | `isl_h` | 60,255,255,135,135,255,255,0 |
| 77 | `sbow_h` | 0,0,31,127,127,31,0,0 |
| 78 | `shull_h` | 0,0,255,255,255,255,0,0 |
| 79 | `kio_h` | 0,60,255,195,195,255,60,0 |
| 80 | `sst_h` | 0,24,252,254,254,252,24,0 |
| 82 | `bow_v` | 0,24,60,60,60,126,126,126 |
| 84 | `hull_v` | 126,126,126,126,126,126,126,126 |
| 86 | `tur_v` | 102,102,102,102,66,66,66,126 |
| 89 | `tow_v` | 126,126,66,90,90,66,126,126 |
| 92 | `stern_v` | 126,126,126,126,126,126,60,0 |
| 94 | `cbow_v` | 60,126,102,102,102,102,126,126 |
| 96 | `run_v` | 126,102,102,102,102,126,126,126 |
| 99 | `isl_v` | 126,102,230,230,230,254,126,126 |
| 100 | `sbow_v` | 0,24,24,60,60,60,60,60 |
| 101 | `shull_v` | 60,60,60,60,60,60,60,60 |
| 103 | `kio_v` | 60,60,102,102,102,102,60,60 |
| 104 | `sst_v` | 60,60,60,126,126,60,24,0 |
| 106 | `hit` | 145,82,60,255,60,90,145,16 |
| 111 | `eau` | 0,60,66,153,153,66,60,0 |
| 28 | `n_tilde` | 50,76,102,118,126,110,102,0 |
| 30 | `c_cedille` | 60,102,96,96,102,60,24,48 |
| 31 | `e_circonflexe` | 24,36,126,96,124,96,126,0 |

### Composition des bateaux

De gauche à droite, ou de haut en bas.

| Bateau | Horizontal | Vertical |
|---|---|---|
| Porte-avions | 71, 72, 72, 76, 72, 72, 72, 72, 70 | 94, 96, 96, 99, 96, 96, 96, 96, 92 |
| Croiseur | 66, 68, 68, 69, 67, 68, 70 | 82, 86, 86, 89, 84, 86, 92 |
| Sous-marin | 77, 78, 79, 78, 80 | 100, 101, 103, 101, 104 |
| Torpilleur | 66, 69, 70 | 82, 89, 92 |

### Installation en mémoire

Jeu de caractères en RAM à 14336 (`$3800`), banque VIC 0. Pointer le VIC dessus avec `$D018 = $1F` (écran `$0400`, caractères `$3800`).

1. `sei`, puis rendre la ROM caractères visible : mettre à 0 le bit 2 de `$01`.
2. Copier 2048 octets de `$D000` vers `$3800` (jeu majuscules/graphismes).
3. Remettre le bit 2 de `$01` à 1, puis `cli`.
4. Écrire les 26 caractères à `$3800 + code * 8`.
5. Facultatif : écrire leur version inversée à `$3800 + (code + 128) * 8`, chaque octet avec `eor #$ff`.

Le code et les données doivent tenir sous `$3800`, ou reprendre après `$4000`.

## Modèle de données proposé

- Quatre tables de 100 octets, index = `ligne * 10 + colonne` : flotte et tirs reçus, pour chaque camp.
- Flotte : 0 = vide, 1 à 5 = numéro du bateau. Tirs : 0 = pas joué, 1 = à l'eau, 2 = touché.
- Pour chaque camp, cases restantes par bateau (0 = coulé) et total restant, départ à 17.
- Tables actuelles en `$1000`-`$13FF` : vérifier que le code ne les atteint pas, ou les placer après `$4000`.

## Ordinateur

1. **Chasse** : tir au hasard sur une case non jouée où `(cx + cy)` est pair ; s'il n'en reste plus, n'importe quelle case non jouée.
2. **Poursuite** : après un « touché », essayer les quatre voisines. Après deux touchés alignés, continuer dans l'axe, puis à l'autre bout.
3. Après « coulé », revenir à la chasse, sauf s'il reste des cases touchées d'un autre bateau.

L'ordinateur ne doit jamais consulter la grille du joueur pour choisir son tir.

## Contraintes

- Pas d'accents dans les textes affichés : le jeu standard n'en a pas (« TOUCHE », « COULE »). Seuls Ñ, Ç et Ê sont redéfinis, pour les noms des langues et quelques mots.
- Les textes viennent de `outils/langues.py`, qui produit `langues.asm`. Ils sont chargés à partir de `$4800`.
- Écrire directement en mémoire écran, en codes écran : `CHROUT` ferait défiler l'écran en ligne 24.
- Les textes en codes écran diffèrent du PETSCII : A = 1, B = 2, etc.

## Étapes

0. Copier l'ancien source, corriger l'en-tête BASIC et les scripts.
1. Caractères redéfinis et écran fixe. **À vérifier dans VICE avant de continuer.**
2. Placement du joueur et placement aléatoire.
3. Tir du joueur, touché, coulé, règle « recommence ».
4. Tir de l'ordinateur : chasse, puis poursuite.
5. Fin de partie, nouvelle partie, écran titre.
6. Finitions : son SID, viseur en sprite.

## Critères de réussite

- L'écran correspond aux données de l'annexe.
- Aucun bateau ne dépasse ni n'en recouvre un autre, sur 1000 placements aléatoires.
- L'ordinateur ne tire jamais deux fois sur la même case.
- Toucher redonne la main ; tirer à l'eau la passe.
- La partie s'arrête exactement au 17e coup au but.

## Annexe : écran de départ

25 lignes de 40 valeurs. Il s'agit de l'écran avec légende et plateau vide.

### Codes écran (1024)

```
32,32,32,32,32,32,32,32,32,32,32,12,1,32,2,1,20,1,9,12,12,5,32,14,1,22,1,12,5,32,32,32,32,32,32,32,32,32,32,32
32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,32,49,32,50,32,51,32,52,32,53,32,54,32,55,32,56,32,57,32,49,48,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,112,64,114,64,114,64,114,64,114,64,114,64,114,64,114,64,114,64,114,64,110,32,32,16,15,18,20,5,45,1,22,9,15,14,32,32,32,32
32,1,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,71,72,72,76,72,72,72,72,70,32,32,32,32,32,32
32,2,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,3,18,15,9,19,5,21,18,32,32,32,32,32,32,32
32,3,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,66,68,68,69,67,68,70,32,32,32,32,32,32,32,32
32,4,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,19,15,21,19,45,13,1,18,9,14,19,32,32,32,32
32,5,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,77,78,79,78,80,32,32,77,78,79,78,80,32,32,32
32,6,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,20,15,18,16,9,12,12,5,21,18,32,32,32,32,32
32,7,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,66,69,70,32,32,32,32,32,32,32,32,32,32,32,32
32,8,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,111,32,1,32,12,39,5,1,21,32,32,32,32,32,32
32,9,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,107,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,91,64,115,32,32,106,32,20,15,21,3,8,5,32,32,32,32,32,32,32
32,10,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,93,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32
32,32,109,64,113,64,113,64,113,64,113,64,113,64,113,64,113,64,113,64,113,64,125,32,32,19,20,15,16,61,18,5,20,15,21,18,32,32,32,32
12,5,32,10,15,21,5,21,18,32,17,21,9,32,20,15,21,3,8,5,32,15,21,32,3,15,21,12,5,32,18,5,3,15,13,13,5,14,3,5
```

### Couleurs (55296)

```
6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,1,14,1,14,1,14,1,14,1,14,1,14,1,14,1,14,1,14,1,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,15,15,15,15,15,15,15,15,15,14,14,14,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,1,1,1,1,1,1,1,1,1,1,1,1,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,15,15,15,15,15,15,15,14,14,14,14,14,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,15,15,15,15,15,14,14,15,15,15,15,15,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,1,1,1,1,1,1,1,1,1,1,1,1,1,1,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,15,15,15,14,14,14,14,14,14,14,14,14,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,3,14,1,1,1,1,1,1,1,14,14,14,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,7,14,1,1,1,1,1,1,14,14,14,14,14,14,14
14,1,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14
14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,3,3,3,3,3,3,3,3,3,3,3,14,14,14,14
6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
```
