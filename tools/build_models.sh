#!/usr/bin/env bash
# Régénère godot/models/enigma_full.glb depuis l'assemblage FreeCAD principal (~1 min, ~1 Go de RAM).
# Maillage volontairement grossier (0,25 mm) : la carte graphique cible est un Intel HD 630.
# Les sous-ensembles animés sont détaillés pièce par pièce avec --explode : touches, ampoules,
# douilles et fiche du tableau de connexions, volet des rotors, manette d'alimentation,
# rotors (bague à lettres séparée du corps), réflecteur D, coffret (couvercle, porte, compas).
set -e
cd "$(dirname "$0")"
mkdir -p ../godot/models
.venv/bin/python fcstd2glb.py "../FreeCad Files/Assembly/Enigma Assembly.FCStd" ../godot/models/enigma_full.glb \
  --deflection 0.25 --angle 0.8 \
  --explode "Keyboard Key Stop-Guide Assembly" "Lamp Board Assembly/Lamp Board Socket Plate Assembly" \
            "Patch Panel Assembly" "Lid Assembly/Lid Rotor Cover Assembly_002" \
            "Lid Assembly/Lid Power Switch And External Power Assembly/Lid Power Switch Actuator Assembly" \
            "Rotor 1 Assembly/Thumb Wheel Number 1 Assembly" "Rotor 2 Assembly/Thumb Wheel Number 2 Assembly" \
            "Rotor 3 Assembly/Thumb Wheel Number 3 Assembly" "Reflector Assembly" "Box Assembly" "$@"
