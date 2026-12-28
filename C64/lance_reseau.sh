#!/bin/sh
# Ouvre le jeu dans VICE avec un modem simulé. Gardez le terminal ouvert.
cd "$(dirname "$0")" || exit 1
exec python3 reseau/pont_modem.py --jeu bataille_navale.prg
