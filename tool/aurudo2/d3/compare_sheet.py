"""Folha Original × D × D2 × D3 em 4 vistas (frente, 3/4, lado, costas), fundo claro ou escuro.

Uso: python compare_sheet.py <docs/aurudo-2> <saida.png> [escuro]
"""
import os
import sys

from PIL import Image, ImageDraw

docs, out = sys.argv[1], sys.argv[2]
dark = len(sys.argv) > 3
bg = (20, 16, 34, 255) if dark else (246, 243, 252, 255)
ink = (235, 230, 250) if dark else (46, 16, 101)
C, H = 300, 28
views = ['1frente', '2tres-quartos', '3lado', '4costas']
rows = [('Original', None), ('D', 'aurudo_d'), ('D2', 'aurudo_d2'), ('D3', 'aurudo_d3')]
sheet = Image.new('RGBA', (90 + C * 4, H + C * len(rows)), bg)
d = ImageDraw.Draw(sheet)
for k, v in enumerate(['frente', '3/4', 'lado', 'costas']):
    d.text((90 + k * C + C // 2 - 12, 8), v, fill=ink)


def cell(img):
    img = img.crop((90, 60, 630, 600)) if img.size == (720, 720) else img
    img.thumbnail((C - 10, C - 10))
    c = Image.new('RGBA', (C, C), bg)
    c.alpha_composite(img, ((C - img.width) // 2, (C - img.height) // 2))
    return c


root = os.path.join(docs, '..', '..', 'lib', 'assets', 'mascot', 'aurudo_neutral.webp')
for r, (label, folder) in enumerate(rows):
    y = H + r * C
    d.text((10, y + C // 2), label, fill=ink)
    if folder is None:
        art = Image.open(root).convert('RGBA')
        sheet.alpha_composite(cell(art.crop(art.getbbox())), (90, y))
        d.text((90 + C + 10, y + C // 2), '(a ilustracao so existe de frente)', fill=ink)
        continue
    for k, v in enumerate(views):
        p = os.path.join(docs, 'vistas', folder, v + '.png')
        if os.path.exists(p):
            sheet.alpha_composite(cell(Image.open(p).convert('RGBA')), (90 + k * C, y))
sheet.convert('RGB').save(out)
