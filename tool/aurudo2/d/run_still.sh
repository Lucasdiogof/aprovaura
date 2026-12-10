#!/bin/sh
# Reconstrói o modelo e renderiza um still comparado à referência.
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
S=${S:-../_frames}
cd "$(dirname "$0")"
"$B" -b --python aurudo_model.py -- aurudo_d.blend logo.png 2>&1 | grep -iE "error|Traceback|File \"" | head
"$B" -b aurudo_d.blend --python still.py -- $S/d_still.png ${1:-} 2>&1 | grep -iE "error|Traceback" | head
python -c "
from PIL import Image
a=Image.open('$S/d_still.png').convert('RGBA'); r=Image.open(r'../../../lib/assets/mascot/aurudo_neutral.webp').convert('RGBA')
bg=(235,232,245,255)
def flat(i,h=540):
  i=i.crop(i.getbbox()); i.thumbnail((h,h)); c=Image.new('RGBA',(h,h),bg); c.alpha_composite(i,((h-i.width)//2,h-i.height)); return c
o=Image.new('RGBA',(1080,540)); o.paste(flat(a),(0,0)); o.paste(flat(r),(540,0)); o.convert('RGB').save('$S/d_cmp.png')"
