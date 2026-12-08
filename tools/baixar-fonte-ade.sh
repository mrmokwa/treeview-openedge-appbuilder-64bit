#!/bin/sh
# Baixa do github.com/progress/ADE os arquivos do AppBuilder que o TreeView usa.
# Uso: tools/baixar-fonte-ade.sh <branch> <pasta destino>
#   ex.: tools/baixar-fonte-ade.sh release-13.0.x /tmp/ade-13.0
# O _tview.w é criptografado no repositório da Progress e não é usado.
set -e
BR=${1:?informe o branch, ex. release-12.8.x}
DEST=${2:?informe a pasta destino}
BASE="https://raw.githubusercontent.com/progress/ADE/$BR"
for f in adeuib/_rdwind.p adeuib/_c64tv.p adeuib/uniwidg.i adeuib/layout.i adeuib/triggers.i \
         adeuib/sharvars.i adeuib/pre_proc.i adeuib/name-rec.i adeuib/uibhlp.i \
         adeuib/windtrig.i adeuib/grptrig.i adeuib/ttobject.i adecomm/oeideservice.i \
         adeuib/_qssuckr.p adeuib/_wintrig.p; do
  mkdir -p "$DEST/$(dirname "$f")"
  if curl -fsSL "$BASE/$f" -o "$DEST/$f"; then echo "ok    $f"; else echo "FALTA $f"; fi
done
