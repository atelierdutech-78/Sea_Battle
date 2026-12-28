# Le serveur

Version 0.1.0

Le serveur relie deux joueurs, sur C64 ou sur PC, et joue l'arbitre. Il gère plusieurs parties en même temps. Il tourne dans Docker, sur Windows ou macOS, et écoute sur le port TCP 6464. Les messages sont décrits dans [PROTOCOLE.md](PROTOCOLE.md).

## 1. Installer Docker

### Windows

1. Ouvrez PowerShell en administrateur et installez WSL 2 : `wsl --install`. Redémarrez le PC si Windows le demande.
2. Installez Docker Desktop : `winget install Docker.DockerDesktop`, ou le programme de [la page Docker pour Windows](https://docs.docker.com/desktop/setup/install/windows-install/). Cette page donne aussi les versions de Windows acceptées.
3. Ouvrez Docker Desktop et attendez la fin du démarrage.

### macOS

1. Menu Pomme, « À propos de ce Mac » : notez si la puce est Apple ou Intel.
2. Téléchargez la version pour cette puce sur [la page Docker pour Mac](https://docs.docker.com/desktop/setup/install/mac-install/).
3. Ouvrez `Docker.dmg` et glissez Docker dans Applications.
4. Ouvrez Docker et attendez la fin du démarrage.

### Vérifier

```
docker compose version
```

## 2. Lancer le serveur

1. Téléchargez `bataille-navale-serveur-0.1.0.zip` dans les Releases et décompressez-le. Vous pouvez aussi utiliser ce dossier du dépôt.
2. Ouvrez PowerShell (Windows) ou le Terminal (macOS) dans le dossier qui contient `compose.yaml`.
3. Lancez :

   ```
   docker compose up -d --build
   ```

4. Vérifiez :

   ```
   docker compose ps
   docker compose logs
   ```

   L'état devient `healthy` après environ 30 secondes. Le journal contient `serveur 0.1.0 prêt, port 6464`.

| Action | Commande |
|---|---|
| Suivre le journal | `docker compose logs -f` |
| Arrêter | `docker compose down` |
| Installer une nouvelle version | Remplacez les fichiers, puis `docker compose up -d --build` |

Le serveur redémarre avec Docker Desktop, sauf si vous l'arrêtez. Un arrêt coupe toutes les parties : rien n'est gardé sur disque.

## 3. Connecter les joueurs

1. Trouvez l'adresse de l'ordinateur sur votre réseau :
   - Windows : `ipconfig`, ligne « Adresse IPv4 » ;
   - macOS : `ipconfig getifaddr en0` (essayez `en1` si la réponse est vide).
2. Si le pare-feu demande une autorisation pour Docker, acceptez pour le réseau privé.
3. Depuis un autre ordinateur, vérifiez le port, avec votre adresse :
   - Windows : `Test-NetConnection 192.168.1.50 -Port 6464` ;
   - macOS : `nc -vz 192.168.1.50 6464`.
4. Dans le jeu, choisissez « DEUX JOUEURS EN RESEAU » et tapez l'adresse, par exemple `192.168.1.50:6464`.

L'adresse de l'ordinateur peut changer. Réservez-la dans votre box.

## Réglages

Écrivez ces réglages dans un fichier `.env`, à côté de `compose.yaml`, puis relancez `docker compose up -d`.

| Variable | Défaut | Rôle |
|---|---|---|
| `BN_ADRESSE` | `0.0.0.0` | Adresse où le port 6464 est ouvert. `127.0.0.1` : cet ordinateur seulement |
| `BN_JOUEURS_MAX` | `400` | Joueurs connectés en même temps |

`serveur.py` lit aussi `BN_PING`, `BN_SILENCE`, `BN_ACCUEIL` et `BN_INACTIF`, en secondes. Pour les changer, ajoutez-les dans `environment` de `compose.yaml`.

## En cas de problème

| Problème | Solution |
|---|---|
| `failed to connect to the docker API` ou `Cannot connect to the Docker daemon` | Docker Desktop est arrêté. Ouvrez-le et attendez |
| `port is already allocated` | Un autre programme utilise le port 6464. Arrêtez-le, ou changez `:6464:6464` en `:6465:6464` dans `compose.yaml` et tapez le port 6465 dans le jeu |
| `container name ... is already in use` | Un ancien serveur existe. Arrêtez-le avec `docker rm -f bataille-navale-serveur` |
| Le jeu affiche « LE SERVEUR NE REPOND PAS » | Vérifiez l'adresse, puis le pare-feu, avec l'étape 3 |

## Avant une ouverture sur Internet

- La liaison n'est pas chiffrée. N'ajoutez ni mot de passe ni donnée personnelle.
- Le serveur ne limite pas le nombre de connexions par adresse. Sous Docker Desktop, il ne peut pas voir la vraie adresse des joueurs. Mettez cette limite dans un pare-feu.

## Fichiers

| Fichier | Contenu |
|---|---|
| `serveur.py` | Connexions, codes de partie, duos |
| `partie.py` | Règles du jeu |
| `lignes.py` | Numéros, contrôle et renvoi des lignes |
| `Dockerfile`, `compose.yaml` | Conteneur |
| `tests/` | Tests |

## Tests

Ils demandent Python 3. Remplacez `py` par `python3` sur macOS.

```
py -m unittest tests.test_regles
py tests/test_serveur.py 127.0.0.1 6464 150
```

Le dernier nombre est le nombre de duos en même temps ; le serveur doit tourner. `tests/test_limites.py` demande un serveur avec des réglages courts, indiqués au début du fichier.
