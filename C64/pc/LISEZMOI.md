# Bataille navale pour PC

Le jeu du Commodore 64 pour Windows, macOS et Linux. Il joue contre l'ordinateur, ou en réseau contre un C64 ou un autre PC.

## Lancer

- **Windows** : double-cliquez sur `bataille-navale.exe`. Si Windows affiche « Windows a protégé votre ordinateur », cliquez sur « Informations complémentaires », puis « Exécuter quand même ».
- **macOS** : ouvrez `Bataille navale.app`. Si macOS bloque le jeu, ouvrez « Réglages Système », « Confidentialité et sécurité », puis cliquez sur « Ouvrir quand même ».
- **Linux** : lancez `./bataille-navale`. Les bibliothèques ALSA et udev sont nécessaires ; la plupart des bureaux les ont déjà.

Ces messages viennent de l'absence de signature payante du programme.

## Langue

Au départ, choisissez la langue avec les flèches, puis Entrée : anglais, français, espagnol, portugais ou italien. Pour changer ensuite, appuyez sur F7 au titre.

## Commandes

| Action | Clavier | Manette |
|---|---|---|
| Déplacer | flèches, ou W A S D | croix ou stick gauche |
| Choisir la case | lettre A à J, chiffre 1 à 9, 0 pour 10 ; Maj + A et Maj + D pour les lignes A et D | |
| Poser, confirmer, tirer | Entrée (RET) | bouton bref |
| Tourner le bateau, changer de vue | Espace | bouton tenu + direction |
| Placer la flotte au hasard | R | |
| Au titre : aide, ordinateur, réseau, langue | F1, F3, F5, F7 | |
| Quitter la partie | Échap | |

Avec un clavier AZERTY, les chiffres marchent avec ou sans Maj.

## Jouer en réseau

1. Un joueur lance le serveur : archive `bataille-navale-serveur` de la même release.
2. Choisissez « DEUX JOUEURS EN RESEAU », puis tapez l'adresse du serveur, par exemple `192.168.1.50:6464`.
3. Choisissez un joueur au hasard, une partie privée, ou un code reçu.

L'adversaire peut jouer sur un Commodore 64, dans VICE, ou avec cette version. Chaque joueur garde sa langue. Le jeu oublie la langue et l'adresse à sa fermeture. Vous pouvez la donner au lancement : `bataille-navale 192.168.1.50:6464`.
