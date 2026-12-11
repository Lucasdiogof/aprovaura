#!/usr/bin/env bash
# Fase 7: gera os WebP animados do laboratório Flutter (lib/assets/mascot/aurudo2_e/, não versionados).
# Uso: pack_e.sh <rascunho_fase6> <rascunho_fase7> [px=360]
set -euo pipefail
F6="$1"; F7="$2"; PX="${3:-360}"
OUT="$(cd "$(dirname "$0")/../../.." && pwd)/lib/assets/mascot/aurudo2_e"
mkdir -p "$OUT"
pack() { ffmpeg -v error -y -framerate "$3" -i "$2/%04d.png" -vf "scale=$PX:$PX:flags=area" \
  -c:v libwebp_anim -lossless 0 -quality 75 -loop 0 -pix_fmt yuva420p "$OUT/$1.webp"; echo "$1 $(du -k "$OUT/$1.webp" | cut -f1) KB"; }
pack idle "$F6/e1n_idle" 60
pack correct "$F6/e1n_acerto" 60
pack wrong "$F6/e1n_erro" 60
pack greet "$F7/rgba_e2-aceno-expressoes" 24
pack comfort "$F7/rgba_e2-acolhe-compreensivo" 24
pack celebrate "$F7/rgba_e2-comemora-empolgado" 24
pack entrance "$F7/rgba_lateral_fim" 24
pack entrance_bottom "$F7/rgba_baixo_fim" 24
pack farm_in "$F7/farm/farm-in" 60
pack farm_loop "$F7/farm/farm-loop" 60
pack farm_out "$F7/farm/farm-out" 60
