# Fonctions communes aux scripts d'export (à inclure avec « . »).
# Godot : variable GODOT, sinon l'exécutable habituel de cette machine, sinon « godot » du PATH.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/home/util01/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64}"
[ -x "$GODOT" ] || GODOT="$(command -v godot || true)"
if [ -z "$GODOT" ]; then
  echo "Godot introuvable : définir GODOT=/chemin/vers/Godot_v4.7.2-stable_linux.x86_64" >&2
  exit 1
fi

# --sans-images : exporter sans les images de l'article Hackaday (contenu tiers), par
# exemple avant de publier. Elles sont mises de côté le temps de l'export, puis remises.
NO_IMAGES=0
for a in "$@"; do [ "$a" = "--sans-images" ] && NO_IMAGES=1; done
IMAGES="$ROOT/godot/info/images"
ASIDE="$ROOT/build/.images-de-cote"
restore_images() {
  if [ -d "$ASIDE" ]; then
    mkdir -p "$(dirname "$IMAGES")"
    rm -rf "$IMAGES"
    mv "$ASIDE" "$IMAGES"
    "$GODOT" --headless --path "$ROOT/godot" --import >/dev/null 2>&1 || true
  fi
}
restore_images   # au cas où un export précédent aurait été interrompu

# Vérifie que le modèle est généré, prévient si les images des fiches manquent,
# puis réimporte le projet.
prepare_project() {
  if [ ! -f "$ROOT/godot/models/enigma_full.glb" ]; then
    echo "Modèle absent : lancer d'abord tools/build_models.sh" >&2
    exit 1
  fi
  if [ "$NO_IMAGES" = 1 ] && [ -d "$IMAGES" ]; then
    echo "Export sans les images des fiches."
    mkdir -p "$ROOT/build"
    mv "$IMAGES" "$ASIDE"
    trap restore_images EXIT INT TERM
  elif ! ls "$IMAGES"/*.png >/dev/null 2>&1; then
    echo "Attention : images des fiches absentes (tools/copy_info_images.sh) ; l'export se fera sans elles." >&2
  fi
  echo "Import du projet…"
  "$GODOT" --headless --path "$ROOT/godot" --import >/dev/null 2>&1
}

# export_preset NOM_PRESET CHEMIN_SORTIE
export_preset() {
  mkdir -p "$(dirname "$2")"
  echo "Export « $1 » vers $2…"
  "$GODOT" --headless --path "$ROOT/godot" --export-release "$1" "$2" 2>&1 \
    | grep -E "ERROR|WARNING" || true
  [ -s "$2" ] || { echo "Échec de l'export « $1 »." >&2; exit 1; }
}
