"""Empacota os PNG RGBA renderizados (tool/aurudo2/_frames/<clipe>/) em WebP animado
para o app e gera prévias MP4 sobre fundo claro e escuro.

- idle (de _frames/idle_base): 3,8 s renderizados -> loop de 3,2 s; os últimos 0,6 s são
  fundidos no começo. idle_look e idle_tilt são variações que o player sorteia entre loops.
- farm: 9,6 s -> farm_in (0-0,8), farm_loop (0,8-4,6, fundido igual), farm_out (8,4-9,6).

Uso: python -I tool/aurudo2/pack.py
"""
import glob
import os
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FRAMES = os.path.join(HERE, '_frames')
OUT = os.path.join(ROOT, 'lib', 'assets', 'mascot', 'aurudo2')
PREV = os.path.join(ROOT, 'docs', 'aurudo-2', 'videos')
FPS = 60
CROP = (64, 136, 568, 720)  # contorno de todos os clipes (salto e braços incluídos)
SIZE = (360, 418)
LIGHT, DARK = (246, 243, 252, 255), (20, 16, 34, 255)


def load(clip):
    files = sorted(glob.glob(os.path.join(FRAMES, clip, '**', '*.png'), recursive=True))
    if not files:
        sys.exit(f'sem quadros para {clip}')
    return [Image.open(f).convert('RGBA').crop(CROP).resize(SIZE, Image.LANCZOS) for f in files]


# Trocas de arte do rig V3 que acontecem num único quadro (índice do último quadro antes
# da troca): braço que acena trocando de punho para mão aberta, braço da comemoração.
# Correção de raiz: arte do braço com mão aberta em todos os ângulos.
SWAPS = {'greet': [36, 131], 'correct': [51]}


def soften_swaps(name, frames):
    for n in SWAPS.get(name, []):
        a, b = frames[n], frames[n + 1]
        frames[n], frames[n + 1] = Image.blend(a, b, 1 / 3), Image.blend(a, b, 2 / 3)
    return frames


def smooth(x):
    return x * x * (3 - 2 * x)


def seamless(frames, start, length, blend):
    """Loop [start, start+length) cujo fim emenda no começo: os `blend` quadros depois
    do fim são misturados nos primeiros do loop."""
    body = frames[start:start + length]
    tail = frames[start + length:start + length + blend]
    assert len(body) == length and len(tail) == blend, (len(body), len(tail))
    out = list(body)
    for i in range(blend):
        out[i] = Image.blend(tail[i], body[i], smooth((i + 1) / (blend + 1)))
    return out


def save_webp(name, frames):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, f'{name}.webp')
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=1000 / FPS,
                   loop=0, quality=75, method=4, minimize_size=True)
    print(f'{name}: {len(frames)} quadros, {os.path.getsize(path) / 1024:.0f} KB')


def preview(name, frames):
    os.makedirs(PREV, exist_ok=True)
    tmp = os.path.join(FRAMES, '_prev', name)
    os.makedirs(tmp, exist_ok=True)
    w, h = SIZE
    for i, f in enumerate(frames):
        canvas = Image.new('RGBA', (w * 2, h), LIGHT)
        canvas.paste(Image.new('RGBA', (w, h), DARK), (w, 0))
        canvas.alpha_composite(f, (0, 0))
        canvas.alpha_composite(f, (w, 0))
        canvas.convert('RGB').save(os.path.join(tmp, f'{i:05d}.png'))
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(FPS), '-i',
                    os.path.join(tmp, '%05d.png'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p',
                    '-crf', '16', os.path.join(PREV, f'clip-{name}-60fps.mp4')], check=True)


def main():
    out = {}
    out['idle'] = seamless(load('idle_base'), 0, int(3.2 * FPS), int(0.6 * FPS))
    out['idle_look'] = load('idle_look')
    out['idle_tilt'] = load('idle_tilt_r')  # 1º render teve falha de carga do torso
    for c in ('greet', 'correct', 'wrong'):
        out[c] = soften_swaps(c, load(c))
    farm = load('farm')
    out['farm_in'] = farm[:int(0.8 * FPS)]
    out['farm_loop'] = seamless(farm, int(0.8 * FPS), int(3.8 * FPS), int(0.4 * FPS))
    out['farm_out'] = farm[int(8.4 * FPS):]
    for name, frames in out.items():
        save_webp(name, frames)
        if '--no-preview' not in sys.argv:
            preview(name, frames)


if __name__ == '__main__':
    main()
