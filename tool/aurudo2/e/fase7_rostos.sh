#!/usr/bin/env bash
# Fase 7: aplica as expressões (expressions.py) nos clipes E2 existentes, sem gerar corpo nem recortar de novo.
# Uso: fase7_rostos.sh <pasta_geracoes_npy> <pasta_rgba_fase6> <pasta_expressoes> <saida_clipes> <rascunho>
set -euo pipefail
E="$(cd "$(dirname "$0")" && pwd)"; A="$1"; F6="$2"; X="$3"; R="$4"; S="$5"
PY=/c/Users/lucas/tools/i2v/venv/Scripts/python.exe
mkdir -p "$R" "$S"
run() { k=$1; src=$2; out=$3; face=$4; shift 4
  "$PY" "$E/face_lock.py" "$A/$k.npy" "$S/$out.npy" --ref "$E/refs/rosto_base_640.png" --face "$face" "$@" | tail -1
  "$PY" "$E/reface.py" "$A/$k.npy" "$S/$out.npy" "$F6/$src" "$S/rgba_$out" | tail -1
  bash "$E/encode.sh" "$S/rgba_$out" "$R/$out" 24 | tail -1; }
run aceno_n-s202 rgba_aceno e2-aceno-expressoes "$X/feliz.png@0,$X/piscando.png@1.35,$X/feliz.png@1.75" --blink 0.4
run acolhe_n-s202 rgba_acolhe e2-acolhe-compreensivo "$X/compreensivo.png@0,$X/confiante.png@1.9"
run comemora_n2-s404 rgba_comemora2 e2-comemora-empolgado "$X/empolgado.png@0" --blink 2.6
run entrada_lado-s11 rgba_entrada_lado3 e2-entrada-lateral "$X/feliz.png@0" --blink 2.4
run entrada_baixo-s11 rgba_entrada_baixo3 e2-entrada-por-baixo "$X/empolgado.png@0,$X/feliz.png@2.0"
