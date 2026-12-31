#!/bin/sh
# Ouvre le jeu dans konCePCja avec un modem simulé. Gardez le terminal ouvert.
cd "$(dirname "$0")" || exit 1
exec python3 outils/reseau.py "$@"
