#!/bin/sh
# Exporte le simulateur pour navigateur (WebGL 2, moteur de rendu Compatibility).
# Variante sans threads : pas besoin des en-têtes COOP/COEP, n'importe quel serveur statique convient.
# La page ne s'ouvre pas en file:// : il faut la servir en HTTP.
#   tools/export_web.sh               -> build/web/ (index.html, .wasm, .pck…)
#   tools/export_web.sh --serve [PORT] -> exporte puis sert build/web sur http://localhost:PORT (8060 par défaut)
#   … --sans-images                -> sans les 33 images de l'article Hackaday (contenu tiers, à retirer avant de publier)
. "$(dirname "$0")/export_common.sh"

OUT="$ROOT/build/web"
prepare_project
rm -rf "$OUT"
export_preset "Web" "$OUT/index.html"
echo "Terminé : $OUT ($(du -sh "$OUT" | cut -f1))"
if [ "$1" = "--serve" ]; then
  PORT="${2:-8060}"
  case "$PORT" in *[!0-9]*) PORT=8060 ;; esac
  restore_images; trap - EXIT INT TERM
  echo "Ouvrir http://localhost:$PORT/ (Ctrl+C pour arrêter)"
  exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$OUT"
fi
