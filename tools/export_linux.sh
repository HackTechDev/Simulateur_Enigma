#!/bin/sh
# Exporte le simulateur pour Linux x86_64 : un seul exécutable (données intégrées),
# plus une archive .tar.gz prête à partager.
#   tools/export_linux.sh          -> build/linux/SimulateurEnigma.x86_64 et build/SimulateurEnigma-linux.tar.gz
#   tools/export_linux.sh --run    -> exporte puis lance l'exécutable
#   … --sans-images                -> sans les 33 images de l'article Hackaday (contenu tiers, à retirer avant de publier)
. "$(dirname "$0")/export_common.sh"

OUT="$ROOT/build/linux"
BIN="$OUT/SimulateurEnigma.x86_64"
prepare_project
rm -rf "$OUT"
export_preset "Linux" "$BIN"
chmod +x "$BIN"
tar -C "$ROOT/build" -czf "$ROOT/build/SimulateurEnigma-linux.tar.gz" linux
echo "Terminé : $BIN ($(du -h "$BIN" | cut -f1))"
echo "Archive : $ROOT/build/SimulateurEnigma-linux.tar.gz ($(du -h "$ROOT/build/SimulateurEnigma-linux.tar.gz" | cut -f1))"
if [ "$1" = "--run" ]; then
  restore_images; trap - EXIT INT TERM
  exec "$BIN"
fi
