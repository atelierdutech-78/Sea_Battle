#!/bin/sh
# Ouvre le jeu dans konCePCja. "lance.sh 464" ouvre la cassette sur un CPC 464.
cd "$(dirname "$0")" || exit 1
exec python3 outils/emulateur.py "$@"
