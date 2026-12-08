#!/bin/sh
# Downloads from github.com/progress/ADE the AppBuilder files TreeView uses.
# Usage: tools/fetch-ade-source.sh <branch> <destination folder>
#   e.g. tools/fetch-ade-source.sh release-13.0.x /tmp/ade-13.0
# (_tview.w is encrypted in the Progress repository and is not used.)
set -e
BR=${1:?give the branch, e.g. release-12.8.x}
DEST=${2:?give the destination folder}
BASE="https://raw.githubusercontent.com/progress/ADE/$BR"
for f in adeuib/_rdwind.p adeuib/_c64tv.p adeuib/uniwidg.i adeuib/layout.i adeuib/triggers.i \
         adeuib/sharvars.i adeuib/pre_proc.i adeuib/name-rec.i adeuib/uibhlp.i \
         adeuib/windtrig.i adeuib/grptrig.i adeuib/ttobject.i adecomm/oeideservice.i \
         adeuib/_qssuckr.p; do
  mkdir -p "$DEST/$(dirname "$f")"
  if curl -fsSL "$BASE/$f" -o "$DEST/$f"; then echo "ok      $f"; else echo "MISSING $f"; fi
done
