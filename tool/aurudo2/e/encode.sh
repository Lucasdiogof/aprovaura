#!/usr/bin/env bash
# Quadros RGBA -> WebM VP9 com alfa + MP4 de revisão sobre fundo claro e escuro, no FPS dos quadros.
# Uso: encode.sh <pasta_de_quadros> <saida_sem_extensao> [fps]
# Fase 5 tinha um bug: a fonte "color" do ffmpeg roda a 25 fps por padrão e o shortest=1 cortava o clipe.
# Agora a cor usa r=$fps e o script confere com ffprobe que FPS e número de quadros batem com a entrada.
set -euo pipefail
in="$1"; out="$2"; fps="${3:-60}"
n=$(ls "$in"/*.png | wc -l)
ffmpeg -v error -y -framerate "$fps" -i "$in/%04d.png" -c:v libvpx-vp9 -pix_fmt yuva420p -b:v 0 -crf 30 -row-mt 1 "$out.webm"
for bg in "claro:0xF4F2FA" "escuro:0x121020"; do
  name="${bg%%:*}"; color="${bg##*:}"
  ffmpeg -v error -y -framerate "$fps" -i "$in/%04d.png" -filter_complex \
    "color=c=$color:s=16x16:r=$fps[c];[c][0:v]scale2ref[c2][v];[c2][v]overlay=format=auto:shortest=1,pad=ceil(iw/2)*2:ceil(ih/2)*2,format=yuv420p" \
    -r "$fps" -c:v libx264 -crf 18 -preset slow -movflags +faststart "$out-$name.mp4"
done
for f in "$out.webm" "$out-claro.mp4" "$out-escuro.mp4"; do
  got=$(ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=r_frame_rate,nb_read_frames -of csv=p=0 "$f")
  [ "$got" = "$fps/1,$n" ] || { echo "ERRO $f: esperado $fps/1,$n e veio $got" >&2; exit 1; }
  echo "ok $f ($got)"
done
