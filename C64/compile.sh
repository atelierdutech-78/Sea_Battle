#!/bin/sh
# Assemble bataille_navale.asm en bataille_navale.prg.
cd "$(dirname "$0")" || exit 1
exec python3 outils/assemble.py bataille_navale.asm bataille_navale.prg
