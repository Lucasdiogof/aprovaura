#!/bin/sh
# Uso: sh sheets.sh <pasta_nova> "clipe:q1,q2 clipe:q1,..."  -> folha de contato <pasta>.png
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")"
OUT="$1"; mkdir -p "$OUT"
for spec in $2; do
  "$B" -b aurudo_d.blend --python still_at.py -- "${spec%%:*}" "$OUT" "${spec#*:}" 2>&1 | grep -iE "Traceback|Error" | head -3
done
python "$(dirname "$0")/sheet.py" "$OUT/*.png" "$OUT.png"
