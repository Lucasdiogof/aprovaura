"""Gera os ícones do Aprovaura a partir do ícone oficial (tool/assets/app_icon_source.webp: quadrado arredondado
com contorno branco ao redor). Remove o contorno branco e produz:
  lib/assets/branding/aprovaura_app_icon_1024.png         iOS/legado: opaco, quadrado cheio (o SO aplica a máscara)
  lib/assets/branding/aprovaura_adaptive_foreground.png   Android adaptive: ícone na safe zone, borda esmaecida
  lib/assets/branding/aprovaura_adaptive_background.png   Android adaptive: o mesmo ícone ampliado
  lib/assets/branding/aprovaura_mark.png                  monograma in-app (quadrado arredondado, cantos transparentes)
  lib/assets/branding/aprovaura_logo_{dark,light}.png     símbolo + wordmark (1400x384)
  web/favicon.png, web/icons/Icon-*.png
Depois: dart run flutter_launcher_icons   (mipmaps Android e AppIcon iOS)
Uso: python tool/gen_app_icon.py [caminho/icone.webp]"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parent.parent
B = ROOT / 'lib' / 'assets' / 'branding'
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'tool' / 'assets' / 'app_icon_source.webp'
N = 1024

im = Image.open(SRC).convert('RGB')
a = np.array(im).astype(int)
white = a.min(axis=2) >= 235
lab, _ = ndi.label(white)
edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
mask = ndi.binary_fill_holes(~np.isin(lab, list(edge)))
solid = ndi.binary_erosion(mask, iterations=4)  # sem o halo claro da borda
ys, xs = np.nonzero(solid)
x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1

# quadrado cheio: pixels fora do ícone recebem o vizinho válido mais próximo (só aparece nos cantos)
idx = ndi.distance_transform_edt(~solid, return_distances=False, return_indices=True)
filled = np.array(im)[idx[0], idx[1]]
full = Image.fromarray(filled.astype('uint8'))
inset = 0.035
w = full.width
full_sq = full.crop((int(w * inset), int(w * inset), int(w * (1 - inset)), int(w * (1 - inset)))).resize((N, N), Image.LANCZOS)
full_sq.save(B / 'aprovaura_app_icon_1024.png')

# adaptive: fundo = degradê liso com as cores das bordas do ícone; frente = ícone a 66% fundido no fundo
arr = np.array(full_sq).astype(float)
c = lambda y, x: arr[y:y + 40, x:x + 40].reshape(-1, 3).mean(0)
tl, tr, bl, br = c(0, 0), c(0, N - 40), c(N - 40, 0), c(N - 40, N - 40)
u = np.linspace(0, 1, N)[None, :, None]; v = np.linspace(0, 1, N)[:, None, None]
grad = (tl * (1 - u) + tr * u) * (1 - v) + (bl * (1 - u) + br * u) * v
Image.fromarray(grad.astype('uint8')).save(B / 'aprovaura_adaptive_background.png')
s = int(N * 0.66)
fg = Image.new('RGBA', (N, N), (0, 0, 0, 0))
tile = full_sq.resize((s, s), Image.LANCZOS).convert('RGBA')
feather = int(s * 0.10)
m = Image.new('L', (s, s), 0)
m.paste(255, (feather, feather, s - feather, s - feather))
tile.putalpha(m.filter(ImageFilter.GaussianBlur(feather / 2)))
fg.alpha_composite(tile, ((N - s) // 2, (N - s) // 2))
fg.save(B / 'aprovaura_adaptive_foreground.png')

# monograma: só o A + anel, sem o fundo (transparente), mantendo a proporção
import sys as _s; _s.path.insert(0, str(ROOT / 'tool'))
from app_icon_matte import matte
mark = matte(SRC)
mw = 512; mark512 = mark.resize((mw, round(mark.height * mw / mark.width)), Image.LANCZOS)
mark512.save(B / 'aprovaura_mark.png')
print('mark aspect', mark.width / mark.height)

# splash nativa: o A centralizado em tela quadrada
def square(img, size, fill=0.78):
    w = int(size * fill); h = round(img.height * w / img.width)
    if h > size * fill: h = int(size * fill); w = round(img.width * h / img.height)
    c = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    c.alpha_composite(img.resize((w, h), Image.LANCZOS), ((size - w) // 2, (size - h) // 2))
    return c
for d, sz in (('mdpi', 96), ('hdpi', 144), ('xhdpi', 192), ('xxhdpi', 288), ('xxxhdpi', 384)):
    square(mark, sz, 1.0).save(ROOT / 'android/app/src/main/res' / f'drawable-{d}' / 'launch_logo.png')
for n, sz in (('LaunchImage', 96), ('LaunchImage@2x', 192), ('LaunchImage@3x', 288)):
    square(mark, sz, 1.0).save(ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset' / f'{n}.png')

# lockup: símbolo + wordmark
for tone in ('dark', 'light'):
    wm = Image.open(B / f'aprovaura_wordmark_{tone}.png').convert('RGBA')
    H = 384; icon = mark.resize((round(mark.width * H / mark.height), H), Image.LANCZOS)
    gap = 44; tw = 1400 - icon.width - gap
    wm = wm.resize((tw, round(wm.height * tw / wm.width)), Image.LANCZOS)
    canvas = Image.new('RGBA', (1400, H), (0, 0, 0, 0))
    canvas.alpha_composite(icon, (0, 0)); canvas.alpha_composite(wm, (icon.width + gap, (H - wm.height) // 2))
    canvas.save(B / f'aprovaura_logo_{tone}.png')

# web
(ROOT / 'web' / 'icons').mkdir(exist_ok=True)
square(mark, 32, 1.0).save(ROOT / 'web' / 'favicon.png')
for size in (192, 512):
    full_sq.resize((size, size), Image.LANCZOS).save(ROOT / 'web' / 'icons' / f'Icon-{size}.png')
    pad = Image.new('RGB', (size, size), tuple(int(v) for v in np.array(full_sq)[8, 8]))  # maskable: ícone a 80% na safe zone
    t = full_sq.resize((int(size * 0.8), int(size * 0.8)), Image.LANCZOS)
    pad.paste(t, ((size - t.width) // 2, (size - t.height) // 2))
    pad.save(ROOT / 'web' / 'icons' / f'Icon-maskable-{size}.png')
print('ok')
