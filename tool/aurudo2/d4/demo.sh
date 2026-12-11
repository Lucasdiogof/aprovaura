#!/bin/sh
# Idle (0-2,5 s) + aceno (2,4-4,9 s da entrada) a 720 px e 60 fps para D2 e D4-A/B/C/D.
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")"
F=../_frames/d4demo
for m in ../d/aurudo_d2.blend aurudo_d4_a.blend aurudo_d4_b.blend aurudo_d4_c.blend aurudo_d4_d.blend; do
  n=$(basename $m .blend)
  "$B" -b $m --python ../d/glow.py --python demo.py -- idle 0 149 $F/$n/1idle 2>&1 | grep -i traceback
  "$B" -b $m --python ../d/glow.py --python demo.py -- entrance 144 293 $F/$n/2aceno 2>&1 | grep -i traceback
  echo "$n ok"
done
