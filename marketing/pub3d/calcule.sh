#!/bin/bash
# bash calcule.sh <film> <dossier> <python de Blender> "159 207" "0 674" … : calcule ces passages, dans l'ordre. Relancer la même commande reprend où ça s'est arrêté.
cd "$(dirname "$0")"; film=$1; T=$2; py=$3; shift 3; mkdir -p "$T/f"
for r in "$@"; do set -- $r; rm -f "$T"/p_* "$T"/fini "$T"/f/*.tmp.png
  node vers_blender.mjs "$film" --de "$1" --a "$2" --tmp "$T" 2>&1 | grep -iE "error|erreur" & 
  "$py" blender_rendu.py "$T" --n "${N:-12}" 2>&1 | grep --line-buffered -E "^image .*0 :|rror:"; wait; echo "passage $1-$2 fini : $(ls "$T/f" | wc -l) images"
done
