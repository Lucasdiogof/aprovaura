#!/bin/sh
# Reconstrói a D2 e monta referência | D | D2 em $1 (png).
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
cd "$(dirname "$0")"
OUT=${1:?saida.png}
"$B" -b --python aurudo_model_d2.py -- aurudo_d2.blend logo.png 2>&1 | grep -iE "error|Traceback|File \"" | head
"$B" -b aurudo_d2.blend --python glow.py --python still.py -- "${OUT%.png}_raw.png" 2>&1 | grep -iE "error|Traceback" | head
python - "$OUT" <<'PY'
import sys
from PIL import Image
out=sys.argv[1]
a=Image.open(out[:-4]+'_raw.png').convert('RGBA'); b=Image.open('../_frames/d_idle/frame_0001.png').convert('RGBA'); r=Image.open('../../../lib/assets/mascot/aurudo_neutral.webp').convert('RGBA')
bg=(244,241,251,255)
def flat(i,h=540):
  i=i.crop(i.getbbox()); i.thumbnail((h,h)); c=Image.new('RGBA',(h,h),bg); c.alpha_composite(i,((h-i.width)//2,h-i.height)); return c
o=Image.new('RGBA',(1620,540)); [o.paste(flat(x),(540*k,0)) for k,x in enumerate((r,b,a))]; o.convert('RGB').save(out)
PY
