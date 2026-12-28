#!/bin/sh
# Ouvre le jeu dans VICE.
cd "$(dirname "$0")" || exit 1
exec python3 outils/vice.py bataille_navale.prg
