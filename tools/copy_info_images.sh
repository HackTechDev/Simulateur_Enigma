#!/bin/sh
# Copie les 33 images de la page Hackaday sauvegardée (non versionnée) dans le projet Godot,
# pour les fiches d'information. La destination est ignorée par git, comme le modèle 3D.
# Ensuite : Godot --headless --path godot --import
set -e
cd "$(dirname "$0")/.."
SRC="Simplified Enigma Replica _ Details _ Hackaday.io_files"
DST="godot/info/images"
if [ ! -d "$SRC" ]; then
  echo "Page Hackaday introuvable : $SRC" >&2
  echo "Enregistrez la page « Simplified Enigma Replica | Details » de Hackaday.io à la racine du dépôt." >&2
  exit 1
fi
mkdir -p "$DST"
n=0
for f in "$SRC"/[0-9][0-9]-*.png; do
  cp "$f" "$DST/"
  n=$((n + 1))
done
echo "$n images copiées dans $DST"
