"""Vídeo de validação das emendas: idle > olhadinha > idle > aceno > acerto > erro > farm (entrada,
2 loops, saída) > idle > inclinação > idle, com o mesmo fade de 100 ms do player, a 60 fps.

Uso: python -I tool/aurudo2/sequence.py
"""
import os
import subprocess

from PIL import Image

import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pack  # noqa: E402

FADE = 6  # quadros (100 ms)


def main():
    idle = pack.seamless(pack.load('idle_base'), 0, int(3.2 * pack.FPS), int(0.6 * pack.FPS))
    farm = pack.load('farm')
    f_in, f_loop = farm[:48], pack.seamless(farm, 48, 228, 24)
    clips = [idle, pack.load('idle_look'), idle, pack.soften_swaps('greet', pack.load('greet')), pack.soften_swaps('correct', pack.load('correct')), pack.load('wrong'),
             f_in, f_loop, f_loop, farm[504:], idle, pack.load('idle_tilt_r'), idle]
    out = list(clips[0])
    for clip in clips[1:]:
        last = out[-1]
        for i, f in enumerate(clip):
            if i < FADE:
                # como o player: o clipe novo entra por cima do último quadro do anterior
                a = f.getchannel('A').point(lambda v, k=(i + 1) / FADE: int(v * k))
                faded = f.copy()
                faded.putalpha(a)
                f = Image.alpha_composite(last, faded)
            out.append(f)
    tmp = os.path.join(pack.FRAMES, '_prev', 'sequence')
    os.makedirs(tmp, exist_ok=True)
    w, h = pack.SIZE
    for i, f in enumerate(out):
        c = Image.new('RGBA', (w * 2, h), pack.LIGHT)
        c.paste(Image.new('RGBA', (w, h), pack.DARK), (w, 0))
        c.alpha_composite(f, (0, 0))
        c.alpha_composite(f, (w, 0))
        c.convert('RGB').save(os.path.join(tmp, f'{i:05d}.png'))
    dst = os.path.join(pack.PREV, 'sequencia-sem-cortes-60fps.mp4')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', '60', '-i', os.path.join(tmp, '%05d.png'),
                    '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '16', dst], check=True)
    print(dst, len(out), 'quadros')


if __name__ == '__main__':
    main()
