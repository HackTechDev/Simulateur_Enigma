#!/usr/bin/env bash
# Construit le site complet, téléchargements compris, en une commande :
#   1. teste la démonstration de la page (website/enigma.js), si Node est installé ;
#   2. exporte la version navigateur (tools/export_web.sh) et la version Linux
#      (tools/export_linux.sh), l'une après l'autre (elles réimportent le même projet) ;
#   3. copie images, version navigateur et archive Linux dans website/ (website/build.sh) ;
#   4. écrit website/telecharger/SHA256SUMS, pour vérifier l'archive téléchargée.
#
#   tools/build_website.sh                   tout reconstruire
#   tools/build_website.sh --sans-export     réutiliser les exports déjà présents dans build/
#   tools/build_website.sh --sans-images     exports sans les images des fiches (plus légers)
#   tools/build_website.sh --serve [PORT]    puis servir le site (8070 par défaut)
#
# Godot : variable GODOT, comme pour les scripts d'export.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SITE="$ROOT/website"

EXPORT=1
IMAGES_OPT=()
SERVE=0
PORT=8070
while [[ $# -gt 0 ]]; do
  case "$1" in
    --sans-export) EXPORT=0 ;;
    --sans-images) IMAGES_OPT=(--sans-images) ;;
    --serve)
      SERVE=1
      if [[ "${2:-}" =~ ^[0-9]+$ ]]; then PORT="$2"; shift; fi ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Option inconnue : $1 (voir --help)" >&2; exit 2 ;;
  esac
  shift
done

etape() { printf '\n== %s\n' "$1"; }

etape "Démonstration de la page"
if command -v node >/dev/null; then
  node "$ROOT/tools/test_website.js"
else
  echo "Node absent : tests de website/enigma.js sautés." >&2
fi

if [[ $EXPORT == 1 ]]; then
  etape "Version navigateur"
  "$ROOT/tools/export_web.sh" "${IMAGES_OPT[@]}"
  etape "Version Linux"
  "$ROOT/tools/export_linux.sh" "${IMAGES_OPT[@]}"
else
  for f in "$ROOT/build/web/index.html" "$ROOT/build/SimulateurEnigma-linux.tar.gz"; do
    [[ -f "$f" ]] || { echo "Export absent : $f (relancer sans --sans-export)" >&2; exit 1; }
  done
fi

etape "Copie dans website/"
"$SITE/build.sh"

# website/build.sh ne fait que prévenir quand un export manque : ici, c'est une erreur.
[[ -f "$SITE/jouer/index.html" ]] || { echo "website/jouer/ n'a pas été rempli." >&2; exit 1; }
[[ -f "$SITE/telecharger/SimulateurEnigma-linux.tar.gz" ]] || { echo "website/telecharger/ n'a pas été rempli." >&2; exit 1; }

etape "Sommes de contrôle"
(cd "$SITE/telecharger" && sha256sum SimulateurEnigma-linux.tar.gz > SHA256SUMS && cat SHA256SUMS)

etape "Site prêt"
echo "Version navigateur : website/jouer/ ($(du -sh "$SITE/jouer" | cut -f1))"
echo "Téléchargements    : website/telecharger/"
ls -lh "$SITE/telecharger" | tail -n +2 | awk '{print "  " $9 "  " $5}'
echo "Total du site      : $(du -sh "$SITE" | cut -f1)"

if [[ $SERVE == 1 ]]; then
  echo "Ouvrir http://localhost:$PORT/ (Ctrl+C pour arrêter)"
  exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$SITE"
fi
