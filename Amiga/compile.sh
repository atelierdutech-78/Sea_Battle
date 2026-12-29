#!/bin/sh
# Construit SeaBattle et Sea-Battle.adf.
cd "$(dirname "$0")" || exit 1
exec python3 outils/construit.py
