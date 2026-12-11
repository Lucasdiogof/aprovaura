import sys, glob
from PIL import Image, ImageDraw
pat, out = sys.argv[1], sys.argv[2]
fs = sorted(glob.glob(pat)); ims=[Image.open(f).convert('RGBA') for f in fs]
w,h=ims[0].size; cols=min(5,len(ims)); rows=(len(ims)+cols-1)//cols
o=Image.new('RGBA',(w*cols,h*rows),(235,232,245,255))
for i,(f,im) in enumerate(zip(fs,ims)):
    o.alpha_composite(im,((i%cols)*w,(i//cols)*h)); ImageDraw.Draw(o).text(((i%cols)*w+4,(i//cols)*h+4),f.replace('\\', '/').split('/')[-1][:-4],fill=(0,0,0,255))
o.convert('RGB').save(out)
