#!/usr/bin/env bash
# Quadros RGBA -> WebM VP9 com alfa + MP4 de revisão sobre fundo claro e escuro.
# Uso: encode.sh <pasta_de_quadros> <saida_sem_extensao> [fps]
set -euo pipefail
in="$1"; out="$2"; fps="${3:-60}"
ffmpeg -v error -y -framerate "$fps" -i "$in/%04d.png" -c:v libvpx-vp9 -pix_fmt yuva420p -b:v 0 -crf 30 -row-mt 1 "$out.webm"
for bg in "claro:0xF4F2FA" "escuro:0x121020"; do
  name="${bg%%:*}"; color="${bg##*:}"
  ffmpeg -v error -y -framerate "$fps" -i "$in/%04d.png" -filter_complex \
    "color=c=$color:s=16x16[c];[c][0:v]scale2ref[c2][v];[c2][v]overlay=format=auto:shortest=1,pad=ceil(iw/2)*2:ceil(ih/2)*2,format=yuv420p" \
    -c:v libx264 -crf 18 -preset slow -movflags +faststart "$out-$name.mp4"
done
ls -la "$out".webm "$out"-*.mp4
