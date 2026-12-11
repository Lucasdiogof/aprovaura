#!/bin/sh
# D4: gera os 4 .blend e renderiza as 6 poses de avaliação (1024 px, lente 100, mesma câmera) + D2 de referência.
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")"
OUT=${OUT:-../../../docs/aurudo-2/d4/poses}
for v in ${1:-A B C D}; do
  l=$(echo $v | tr ABCD abcd)
  "$B" -b --python aurudo_model_d4.py -- $v aurudo_d4_$l.blend ../d/logo.png 2>&1 | grep -iE "Traceback|Error" | head -3
  AURUDO_RES=1024 AURUDO_LENS=100 "$B" -b aurudo_d4_$l.blend --python ../d/glow.py --python ../d/poses.py -- $OUT/D4-$v d4 2>&1 | grep -iE "Traceback|Error" | head -3
  echo "D4-$v ok"
done
if [ -z "$1" ]; then
  AURUDO_RES=1024 AURUDO_LENS=100 "$B" -b ../d/aurudo_d2.blend --python ../d/glow.py --python ../d/poses.py -- $OUT/D2 d4 2>&1 | grep -iE "Traceback|Error" | head -3
  echo "D2 ok"
fi
