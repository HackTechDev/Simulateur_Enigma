#!/bin/sh
# Rend les vues des fiches d'information avec Blender (voir tools/renders/).
# Blender : variable BLENDER, sinon l'exécutable habituel de cette machine.
# Ensuite : Godot --headless --path godot --import
exec python3 "$(dirname "$0")/renders/build_renders.py" "$@"
