"""Comparativos da D4: Original × D2 × D4-A/B/C/D nas 6 poses (fundo claro e escuro) e nos tamanhos do app.

Uso: python sheet_d4.py <docs/aurudo-2/d4> <lib/assets/mascot>
Mesmo recorte para todas as versões (mesma câmera, mesma escala).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

root, mascot = sys.argv[1], sys.argv[2]
POSES = ['repouso_natural', 'tres_quartos_d4', 'sorrindo', 'aceno', 'comemorando', 'farm']
TITLES = ['repouso', '3/4', 'sorrindo', 'acenando', 'comemorando', 'farmando aura']
ROWS = ['Original', 'D2', 'D4-A', 'D4-B', 'D4-C', 'D4-D']
SUB = {'Original': 'ilustração', 'D2': 'atual', 'D4-A': 'Soft Cartoon', 'D4-B': 'Toy Premium',
       'D4-C': 'Cartoon Expressivo', 'D4-D': 'Original Refinado'}
ART = {'repouso_natural': 'aurudo_neutral', 'aceno': 'aurudo_neutral', 'comemorando': 'aurudo_celebrating',
       'farm': 'aurudo_farming_aura'}
LIGHT, DARK = (246, 243, 252), (20, 16, 34)


def font(size):
    for f in ('segoeui.ttf', 'arial.ttf'):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def solid(im):
    """Caixa do personagem sem o halo do glow (alfa fraco)."""
    return im.getchannel('A').point(lambda a: 255 if a > 60 else 0).getbbox()


def load(row, pose):
    p = os.path.join(root, 'poses', row, pose + '.png')
    return Image.open(p).convert('RGBA') if os.path.exists(p) else None


# recorte comum: união das caixas de todas as renderizações
box = None
for r in ROWS[1:]:
    for p in POSES:
        im = load(r, p)
        if im:
            b = solid(im)
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
side = max(box[2] - box[0], box[3] - box[1]) + 40
cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
CROP = (cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)
ref = solid(load('D2', 'repouso_natural').crop(CROP))
char_h = ref[3] - ref[1]  # altura do personagem no recorte, usada para escalar a ilustração


def cell(row, pose, size):
    if row == 'Original':
        if pose not in ART:
            return None
        art = Image.open(os.path.join(mascot, ART[pose] + '.webp')).convert('RGBA')
        art = art.crop(solid(art))
        k = char_h / art.height
        art = art.resize((int(art.width * k), int(art.height * k)), Image.LANCZOS)
        c = Image.new('RGBA', (side, side), (0, 0, 0, 0))
        c.alpha_composite(art, ((side - art.width) // 2, side - (side - char_h) // 2 - art.height))
        im = c
    else:
        im = load(row, pose)
        if im is None:
            return None
        im = im.crop(CROP)
    return im.resize((size, size), Image.LANCZOS)


def grid(bg, out, size=420):
    ink = (40, 20, 90) if bg == LIGHT else (230, 225, 250)
    sub = (120, 110, 150) if bg == LIGHT else (150, 140, 180)
    lw, th = 190, 56
    sheet = Image.new('RGBA', (lw + size * len(POSES), th + size * len(ROWS)), bg + (255,))
    d = ImageDraw.Draw(sheet)
    for k, t in enumerate(TITLES):
        d.text((lw + k * size + size // 2, th // 2), t, fill=ink, font=font(26), anchor='mm')
    for r, row in enumerate(ROWS):
        y = th + r * size
        d.text((18, y + size // 2 - 16), row, fill=ink, font=font(32), anchor='lm')
        d.text((18, y + size // 2 + 22), SUB[row], fill=sub, font=font(20), anchor='lm')
        d.line((0, y, sheet.width, y), fill=sub + (60,) if False else sub, width=1)
        for k, p in enumerate(POSES):
            c = cell(row, p, size)
            if c:
                sheet.alpha_composite(c, (lw + k * size, y))
    sheet.convert('RGB').save(out)


def app_sizes(out):
    sizes = [96, 140, 200]
    pad, lw = 24, 190
    colw = sum(sizes) + pad * (len(sizes) + 1)
    w = lw + colw * 2
    h = 50 + len(ROWS) * (max(sizes) + pad)
    sheet = Image.new('RGBA', (w, h), LIGHT + (255,))
    d = ImageDraw.Draw(sheet)
    d.rectangle((lw + colw, 0, w, h), fill=DARK)
    for half, (bg, ink) in enumerate(((LIGHT, (40, 20, 90)), (DARK, (230, 225, 250)))):
        x = lw + half * colw + pad
        for s in sizes:
            d.text((x + s // 2, 25), f'{s} px', fill=ink, font=font(20), anchor='mm')
            x += s + pad
    for r, row in enumerate(ROWS):
        y = 50 + r * (max(sizes) + pad)
        d.text((18, y + max(sizes) // 2), f'{row}  {SUB[row]}', fill=(40, 20, 90), font=font(18), anchor='lm')
        for half in range(2):
            x = lw + half * colw + pad
            for s in sizes:
                c = cell(row, 'repouso_natural', s) if row != 'Original' else cell(row, 'aceno', s)
                if c:
                    sheet.alpha_composite(c, (x, y + max(sizes) - s))
                x += s + pad
    sheet.convert('RGB').save(out)


grid(LIGHT, os.path.join(root, 'comparativo-D4-claro.png'))
grid(DARK, os.path.join(root, 'comparativo-D4-escuro.png'))
app_sizes(os.path.join(root, 'tamanhos-do-app.png'))
# uma folha grande por proposta (pose de repouso e 3/4 lado a lado, 1024 cada) para avaliar o acabamento
for row in ROWS[1:]:
    for bg, tag in ((LIGHT, 'claro'), (DARK, 'escuro')):
        s = Image.new('RGBA', (2048, 1024), bg + (255,))
        for k, p in enumerate(('repouso_natural', 'tres_quartos_d4')):
            c = cell(row, p, 1024)
            if c:
                s.alpha_composite(c, (k * 1024, 0))
        s.convert('RGB').save(os.path.join(root, f'grande-{row}-{tag}.png'))
print('recorte', CROP)
