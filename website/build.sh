#!/usr/bin/env bash
# Prépare le site : images (captures du dépôt, rendus Blender des fiches) et,
# si elles existent, la version navigateur du simulateur dans website/jouer/ et
# l'archive Linux dans website/telecharger/.
#   website/build.sh            images + jouer/ et telecharger/ (si les exports existent)
#   website/build.sh --serve    puis sert le site sur http://localhost:8070/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SITE="$ROOT/website"
RENDUS="$ROOT/godot/info/images"

mkdir -p "$SITE/images/captures" "$SITE/images/rendus"
cp "$ROOT"/docs/captures/*.jpg "$SITE/images/captures/"

# Rendus Blender (tools/build_renders.sh) -> JPEG 960 px pour la galerie.
declare -A GALERIE=(
  [rotors]=10-
  [rotor-eclate]=12-
  [reflecteur-eclate]=16-
  [fiche-eclatee]=07-
  [clavier]=02-
  [lampes]=05-
  [forme-couvercle]=23-
  [boite-piles]=29-
)
manquants=0
for nom in "${!GALERIE[@]}"; do
  src=$(ls "$RENDUS/${GALERIE[$nom]}"*.png 2>/dev/null | head -1 || true)
  if [[ -z "$src" ]]; then
    echo "absent : ${GALERIE[$nom]} (lancer tools/build_renders.sh)" >&2
    manquants=1
    continue
  fi
  convert "$src" -resize 960x -quality 84 -strip "$SITE/images/rendus/$nom.jpg"
done

# Version navigateur (tools/export_web.sh).
if [[ -f "$ROOT/build/web/index.html" ]]; then
  rm -rf "$SITE/jouer"
  cp -r "$ROOT/build/web" "$SITE/jouer"
  echo "version navigateur copiée dans website/jouer/"
else
  echo "pas de build/web : lancer tools/export_web.sh pour le lien « Version 3D »" >&2
fi

# Version Linux (tools/export_linux.sh).
ARCHIVE="$ROOT/build/SimulateurEnigma-linux.tar.gz"
if [[ -f "$ARCHIVE" ]]; then
  mkdir -p "$SITE/telecharger"
  cp "$ARCHIVE" "$SITE/telecharger/"
  echo "version Linux copiée dans website/telecharger/"
else
  echo "pas d'archive Linux : lancer tools/export_linux.sh pour le lien « Version Linux »" >&2
fi

[[ $manquants == 0 ]] && echo "site prêt dans website/"
if [[ "${1:-}" == "--serve" ]]; then
  echo "http://localhost:8070/"
  exec python3 -m http.server 8070 --directory "$SITE"
fi
