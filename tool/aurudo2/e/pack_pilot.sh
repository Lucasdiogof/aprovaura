#!/usr/bin/env bash
# Fases 8-10: assets do Aurudo 2.0 em dois sets (lib/assets/mascot/):
#   aurudo2_pilot/  produção (no app): idle, correct, comfort, celebrate + still.webp
#   aurudo2_lab/    laboratório (versionado, fora do pubspec): entradas, aceno, farm, idle_e2
# Em cada set:
#   <px>/<clipe>.mp4  H.264 com alfa empilhado (cor em cima, máscara embaixo), 360 e 480 px, sem áudio
#   webp/<clipe>.webp WebP animado (piloto 480 px, versionado: é o que o app usa; lab 360 px)
#   manifest.json     tamanhos, quadros e sha256 (manifest.py)
# still.webp: quadro 0 do idle, 480 px (último recurso). Versionados desde a fase 9: MP4, still e
# manifestos. Um checkout limpo compila sem este script;
# ele só é preciso para refazer os clipes a partir dos quadros RGBA das fases 6-8.
# Fora da máscara a cor vira preto (o RGB lixo dos pixels transparentes custava bitrate); na
# borda semitransparente a cor fica sem pré-multiplicar, porque o player multiplica pela máscara.
# O format=rgb24 antes do yuv420p é obrigatório: sem ele o maskedmerge negocia YUV e a conversão
# sai escura e dessaturada (azul médio 193 -> 154 no idle; corrigido na integração).
# Uso: pack_pilot.sh <rascunho_f6> <rascunho_f7> <rascunho_f8>
set -euo pipefail
F6="$1"; F7="$2"; F8="$3"
MASCOT="$(cd "$(dirname "$0")/../../.." && pwd)/lib/assets/mascot"
for set in aurudo2_pilot aurudo2_lab; do mkdir -p "$MASCOT/$set/360" "$MASCOT/$set/480" "$MASCOT/$set/webp"; done
pack() { name=$1; src=$2; fps=$3
  case $name in idle|correct|comfort|celebrate) OUT="$MASCOT/aurudo2_pilot";; *) OUT="$MASCOT/aurudo2_lab";; esac
  for px in 360 480; do
    ffmpeg -v error -y -framerate "$fps" -i "$src/%04d.png" -filter_complex \
      "[0:v]scale=$px:$px:flags=area,format=rgba,split=3[c][m][k];[c]format=rgb24,split[rgb][z];[z]lutrgb=r=0:g=0:b=0[black];[k]alphaextract,lut=c0='if(gt(val,0),255,0)',format=rgb24[bin];[black][rgb][bin]maskedmerge[col];[m]alphaextract,format=gray,format=rgb24[mask];[col][mask]vstack,format=rgb24,format=yuv420p" \
      -an -c:v libx264 -profile:v main -crf 23 -preset slow -movflags +faststart "$OUT/$px/$name.mp4"
  done
  wpx=360; [ "$OUT" = "$MASCOT/aurudo2_pilot" ] && wpx=480
  ffmpeg -v error -y -framerate "$fps" -i "$src/%04d.png" -vf "scale=$wpx:$wpx:flags=area" \
    -c:v libwebp_anim -lossless 0 -quality 75 -loop 0 -pix_fmt yuva420p "$OUT/webp/$name.webp"
  echo "$name ok"; }
pack idle "$F6/e1n_idle" 60
pack idle_e2 "$F6/rgba_idle" 24
pack greet "$F7/rgba_e2-aceno-expressoes" 24
pack correct "$F6/e1n_acerto" 60
pack comfort "$F8/rgba_acolhe" 24
pack celebrate "$F7/rgba_e2-comemora-empolgado" 24
pack farm_in "$F8/farmc/farm-in" 60
pack farm_loop "$F8/farmc/farm-loop" 60
pack farm_out "$F8/farmc/farm-out" 60
pack entrance_side "$F7/rgba_lateral_fim" 24
pack entrance_bottom "$F7/rgba_baixo_fim" 24
ffmpeg -v error -y -i "$F6/e1n_idle/0000.png" -vf "scale=480:480:flags=area" -c:v libwebp -quality 85 "$MASCOT/aurudo2_pilot/still.webp"
python "$(dirname "$0")/manifest.py" write
