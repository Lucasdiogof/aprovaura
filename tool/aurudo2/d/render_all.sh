#!/bin/sh
# Renderiza os clipes (PNG RGBA 720x720, 60 fps) em tool/aurudo2/_frames/<modelo>_<clipe>/. MODEL=aurudo_d2 usa a D2.
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")"
for c in ${1:-idle entrance celebrate celebrate_big comfort farm_in farm_loop farm_out}; do
  start=$(date +%s)
  "$B" -b ${MODEL:-aurudo_d}.blend --python glow.py --python aurudo_anim.py -- $c ../_frames/${MODEL:-d}_$c 2>&1 | grep -iE "Traceback|Error" | head -3
  echo "$c $(ls ../_frames/${MODEL:-d}_$c | wc -l) quadros em $(( $(date +%s) - start )) s"
done
