#!/bin/sh
# Assemble bataille_navale.asm en seabat.prg.
cd "$(dirname "$0")" || exit 1
exec python3 outils/assemble.py bataille_navale.asm seabat.prg
