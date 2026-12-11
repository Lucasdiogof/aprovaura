"""Vídeo comparativo D2 × D4-A/B/C/D (idle + aceno), fundo claro em cima e escuro embaixo, 60 fps.

Uso: python demo_video.py <_frames/d4demo> <saida.mp4>
"""
import glob
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
MODELS = [('aurudo_d2', 'D2 atual'), ('aurudo_d4_a', 'D4-A Soft Cartoon'), ('aurudo_d4_b', 'D4-B Toy Premium'),
          ('aurudo_d4_c', 'D4-C Cartoon Expressivo'), ('aurudo_d4_d', 'D4-D Original Refinado')]
C, H = 380, 40
LIGHT, DARK = (246, 243, 252), (20, 16, 34)
try:
    font = ImageFont.truetype('segoeui.ttf', 20)
except OSError:
    font = ImageFont.load_default()
seqs = {m: sorted(glob.glob(os.path.join(src, m, '1idle', '*.png'))) + sorted(glob.glob(os.path.join(src, m, '2aceno', '*.png')))
        for m, _ in MODELS}
n = min(len(v) for v in seqs.values())
W, Ht = C * len(MODELS), (H + C) * 2
ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{Ht}',
                       '-r', '60', '-i', '-', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', out],
                      stdin=subprocess.PIPE)
for f in range(n):
    fr = Image.new('RGBA', (W, Ht), LIGHT + (255,))
    d = ImageDraw.Draw(fr)
    d.rectangle((0, H + C, W, Ht), fill=DARK)
    for k, (m, label) in enumerate(MODELS):
        im = Image.open(seqs[m][f]).convert('RGBA').resize((C, C), Image.LANCZOS)
        for row, (bg, ink) in enumerate(((LIGHT, (40, 20, 90)), (DARK, (230, 225, 250)))):
            y = row * (H + C)
            d.text((k * C + C // 2, y + H // 2), label, fill=ink, font=font, anchor='mm')
            fr.alpha_composite(im, (k * C, y + H))
    ff.stdin.write(fr.convert('RGB').tobytes())
ff.stdin.close()
ff.wait()
print(n, 'quadros')
