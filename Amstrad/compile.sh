#!/bin/sh
# Construit Sea-Battle.dsk et Sea-Battle.cdt.
cd "$(dirname "$0")" || exit 1
exec python3 outils/construit.py
