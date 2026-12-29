# Messages entre le C64 et le serveur

Une connexion TCP par joueur, port 6464. Le C64 appelle avec `ATDT adresse:6464`.

## Forme d'une ligne

```
<sens> <numéro> <type> <données> <contrôle> CR
```

| Partie | Taille | Contenu |
|---|---|---|
| sens | 1 | `<` du C64 vers le serveur, `>` du serveur vers le C64 |
| numéro | 2 | hexadécimal, `00` à `FF`, puis de nouveau `00`. Un compteur par sens |
| type | 1 | une lettre |
| données | 0 à 40 | chiffres et majuscules |
| contrôle | 4 | hexadécimal : deux sommes modulo 256, voir plus bas |
| CR | 1 | octet 13 |

Il n'y a pas d'espace entre les parties. Exemple : `<00H1NICO025D`, puis CR.

Le contrôle porte sur les octets du numéro à la fin des données. `S1` et `S2` partent de 0. Pour chaque octet : `S1 = S1 + octet`, puis `S2 = S2 + S1`. La ligne contient `S1`, puis `S2`.

Vers le C64, une ligne porte au plus 18 caractères de données : le C64 coupe la suite sans erreur. Le message le plus long, `V`, en a 16.

Tout ce qui précède `<` ou `>` est ignoré : textes du modem, `CONNECT`, `NO CARRIER`.

## Pertes

- Chaque camp numérote ses lignes à partir de `00`. Les lignes `R`, `K` et `P` ne comptent pas : leur numéro est celui de la prochaine ligne attendue ou à envoyer.
- Le C64 reçoit une ligne fausse, ou un numéro plus grand que prévu : il envoie `R` avec le numéro attendu. Le serveur renvoie tout à partir de ce numéro.
- Le serveur reçoit une ligne fausse ou un numéro trop grand : il envoie aussi `R`.
- Chaque camp envoie un seul `R` par trou. La ligne attendue met fin à la demande. Si le trou reste, le prochain `P` ou `K` provoque un nouveau `R`.
- Un numéro déjà vu est ignoré.
- Le serveur envoie `P` toutes les 10 secondes, avec le numéro de sa prochaine ligne. Le C64 voit ainsi une perte sur la dernière ligne. Il répond `K` avec le numéro de sa propre prochaine ligne.
- Le serveur ferme la liaison après 45 secondes sans rien recevoir.
- Le C64 déclare la liaison perdue après 35 secondes sans aucun octet.
- Le serveur garde ses 32 dernières lignes. Une demande plus ancienne ferme la liaison.
- Le C64 garde ses 4 dernières lignes. Si le serveur demande une ligne plus ancienne, le C64 déclare la liaison perdue.

## Du C64 vers le serveur

| Type | Données | Rôle |
|---|---|---|
| `H` | version `1`, puis nom de 1 à 8 lettres ou chiffres | Se présenter. Première ligne obligatoire |
| `C` | | Créer une partie privée |
| `J` | code de 4 caractères | Rejoindre une partie privée |
| `A` | | Jouer avec n'importe quel joueur |
| `F` | 5 bateaux de 3 chiffres : colonne, ligne, sens | Donner sa flotte. Sens : 0 horizontal, 1 vertical |
| `T` | colonne, ligne | Tirer |
| `S` | | Le dernier tir reçu est montré : voir « Rythme des tirs » |
| `N` | | Demander une nouvelle partie avec le même joueur |
| `Q` | | Quitter la partie ou l'attente, et revenir au choix |
| `B` | | Finir l'appel : le serveur ferme la liaison |
| `R`, `K` | | Voir « Pertes » |

L'ordre des bateaux est : porte-avions, croiseur, sous-marin, sous-marin, torpilleur. Colonnes et lignes vont de 0 à 9.

## Du serveur vers le C64

| Type | Données | Rôle |
|---|---|---|
| `H` | version `1`, puis `S` si le serveur comprend `S` | Accueil : choisir `C`, `J` ou `A` |
| `C` | code | Partie créée, attendre l'autre joueur |
| `A` | | Attente d'un joueur |
| `D` | nom de l'autre joueur | Deux joueurs réunis : placer sa flotte |
| `F` | | Flotte acceptée, attendre l'autre |
| `G` | `1` ou `0` | La partie commence. `1` : vous tirez en premier |
| `T` | colonne, ligne, résultat, suite | Résultat de votre tir |
| `O` | colonne, ligne, résultat, suite | Tir de l'adversaire sur votre flotte |
| `V` | `1` ou `0`, puis flotte adverse | Fin. `1` : vous gagnez |
| `N` | | L'autre joueur demande une nouvelle partie |
| `X` | | L'autre joueur est parti : retour au choix |
| `E` | code d'erreur | Demande refusée, rien n'a changé |
| `R`, `P` | | Voir « Pertes » |

Résultat d'un tir : `0` à l'eau, `1` touché, `2` coulé. Après « coulé », la suite donne le bateau : numéro de 0 à 4, colonne, ligne, sens.

Un tir touché ou coulé redonne la main au même joueur. Un tir à l'eau la passe.

### Rythme des tirs

Le joueur visé montre chaque tir pendant une ou deux secondes. Le tireur ne doit pas aller plus vite que lui.

1. Le serveur répond `H1S`. Le jeu envoie alors un premier `S` : il annonce qu'il confirmera les tirs reçus.
2. Après chaque `O`, le jeu montre le tir et son résultat, puis il envoie `S`.
3. Si le tireur envoie un autre `T` avant ce `S`, le serveur garde ce tir. Il le traite dès que `S` arrive, ou après 8 secondes.

Un ancien jeu n'envoie jamais `S` : le serveur n'attend pas. Un ancien serveur répond `H1` : le jeu n'envoie pas `S`.

| Erreur | Sens |
|---|---|
| `1` | Version inconnue : le serveur ferme la liaison |
| `2` | Données incorrectes |
| `3` | Code de partie inconnu |
| `4` | Demande impossible maintenant, par exemple hors de son tour |
| `5` | Flotte incorrecte |
| `6` | Case déjà jouée |
| `7` | Serveur plein : le serveur ferme la liaison |

## Exemple

```
C64 1                         Serveur                      C64 2
H1NICO  ->                    <- H1PAUL
        <- H1                 H1 ->
C       ->
        <- CK7F2
                              <- JK7F2
        <- DPAUL              DNICO ->
F...    ->                    <- F...
        <- F                  F ->
        <- G1                 G0 ->
T34     ->
        <- T341               O341 ->
```

## Limites

- La liaison n'est pas chiffrée. Le jeu ne demande donc aucune donnée personnelle ; le nom est un simple pseudo.
- Une coupure termine la partie : il n'y a pas de reprise.
