"""Vídeo de revisão de transparência: o personagem segue animado enquanto o fundo troca a cada 1,2 s
(branco, escuro do app, roxo, verde, gradiente, card branco, card escuro, xadrez). Defeitos de alfa
(contorno escuro/branco, bolsões, glow sujo, tremor) aparecem na troca.

Uso: python bgcycle.py <pasta_rgba> <saida.mp4> <fps> [--seg 1.2] [--loops 2]
"""
import glob
import subprocess
import sys

import cv2
import numpy as np

W = H = 640


def backgrounds():
    yy, xx = np.mgrid[0:H, 0:W] / H
    flat = lambda c: np.ones((H, W, 3)) * np.array(c) / 255  # noqa: E731
    grad = (1 - yy)[..., None] * np.array([124, 77, 255]) / 255 + yy[..., None] * np.array([0, 200, 220]) / 255
    card = flat((236, 233, 245))
    cv2.rectangle(card, (60, 70), (580, 600), (1, 1, 1), -1)
    card_dark = flat((18, 16, 32))
    cv2.rectangle(card_dark, (60, 70), (580, 600), (0.16, 0.13, 0.27), -1)
    checker = ((np.floor(xx * 16) + np.floor(yy * 16)) % 2)[..., None] * 0.35 + 0.5 + np.zeros((H, W, 3))
    out = [('branco', flat((255, 255, 255))), ('escuro app', flat((18, 16, 32))), ('roxo', flat((124, 77, 255))),
           ('verde', flat((46, 204, 113))), ('gradiente', grad), ('card claro', card), ('card escuro', card_dark),
           ('xadrez', checker)]
    return [(n, b.astype(np.float32)) for n, b in out]


def main():
    src, out, fps = sys.argv[1], sys.argv[2], float(sys.argv[3])
    seg = float(sys.argv[sys.argv.index('--seg') + 1]) if '--seg' in sys.argv else 1.2
    loops = int(sys.argv[sys.argv.index('--loops') + 1]) if '--loops' in sys.argv else 1
    fs = sorted(glob.glob(src + '/*.png'))
    bgs = backgrounds()
    total = max(len(fs) * loops, int(len(bgs) * seg * fps))
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                          '-r', f'{fps:g}', '-i', '-', '-c:v', 'libx264', '-crf', '16', '-pix_fmt', 'yuv420p',
                          '-r', f'{fps:g}', out], stdin=subprocess.PIPE)
    for i in range(total):
        im = cv2.imread(fs[i % len(fs)], cv2.IMREAD_UNCHANGED)
        im = cv2.resize(cv2.cvtColor(im, cv2.COLOR_BGRA2RGBA), (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        name, bg = bgs[int(i / fps / seg) % len(bgs)]
        a = im[..., 3:]
        fr = im[..., :3] * a + bg * (1 - a)
        fr = (fr * 255).clip(0, 255).astype(np.uint8)
        cv2.putText(fr, name, (12, 28), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (128, 128, 128), 2)
        p.stdin.write(fr.tobytes())
    p.stdin.close()
    assert p.wait() == 0
    print(out, total, 'quadros')


if __name__ == '__main__':
    main()
