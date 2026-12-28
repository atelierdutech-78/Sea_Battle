# Bataille navale pour Commodore 64

`bataille_navale.prg` est le jeu, prêt à lancer. Il marche dans l'émulateur [VICE](https://vice-emu.sourceforge.io/) et sur un Commodore 64 Ultimate.

## Contre l'ordinateur

Glissez `bataille_navale.prg` dans la fenêtre de VICE. Avec Python 3.9 ou plus récent, vous pouvez aussi lancer `lance.bat` (Windows) ou `sh lance.sh` (macOS).

## À deux, en réseau

1. Un des joueurs installe le serveur : archive `bataille-navale-serveur` de la même release.
2. Chaque joueur lance `lance_reseau.bat` (Windows) ou `sh lance_reseau.sh` (macOS), et garde le terminal ouvert. Python est nécessaire.
3. Au titre, choisissez « DEUX JOUEURS EN RESEAU », puis tapez l'adresse du serveur, par exemple `192.168.1.50:6464`.

Si VICE est introuvable, mettez le chemin de `x64sc` dans la variable d'environnement `VICE`.

## Langue

Au départ, choisissez la langue avec les curseurs, puis RETURN : anglais, français, espagnol, portugais ou italien. Pour changer ensuite, appuyez sur F7 au titre.

## Commandes

| Action | Clavier | Joystick (port 2) |
|---|---|---|
| Déplacer | curseurs, ou W A S D | direction |
| Poser, confirmer, tirer | RETURN | feu bref |
| Tourner le bateau, changer de vue | ESPACE | feu tenu + direction |
| Placer la flotte au hasard | R | |
| Au titre : aide, ordinateur, réseau, langue | F1, F3, F5, F7 | |
| Quitter | STOP (Échap dans VICE) | |

Les règles, le code source et les réglages du modem sont dans le dépôt GitHub.
