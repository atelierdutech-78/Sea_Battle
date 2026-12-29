#!/bin/sh
# Ouvre le jeu dans FS-UAE.
cd "$(dirname "$0")" || exit 1
exec python3 outils/fsuae.py
