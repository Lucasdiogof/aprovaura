"""Alfa para os vídeos do E2 gerados sobre fundo liso conhecido.

Fundo = o que está ligado à borda do quadro e é parecido com a cor de fundo (flood fill).
Interior (traje branco, parecido com o fundo) fica opaco porque não toca a borda.
Na faixa de fundo, o alfa sai da distância de cor (halo e brilho viram semitransparentes) e a cor
é despremultiplicada contra o fundo. Corta os quadros finais lavados do último latente fixado.

Uso: python e2_matte.py <video.npy> <pasta_saida> [--end 77]
"""
import os
import sys

import cv2
import numpy as np


def matte(frame, bg, near=26.0, soft=70.0):
    f = frame.astype(np.float32)
    dist = np.linalg.norm(f - bg, axis=2)
    cand = (dist < near).astype(np.uint8)
    n, lab = cv2.connectedComponents(cand, connectivity=4)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    outside = np.isin(lab, border[border > 0])
    # o halo fica na faixa logo fora do contorno: alfa suave numa coroa de 14 px a partir do fundo
    ring = cv2.dilate(outside.astype(np.uint8), np.ones((29, 29), np.uint8)).astype(bool)
    a = np.ones(dist.shape, np.float32)
    # brilho é colorido e a borda antisserrilhada é escura; só traje/capacete (neutro e claro) fica opaco
    glow = ring & ((f.max(2) - f.min(2) > 20) | (f.mean(2) < 150))
    a[glow] = np.clip(dist[glow] / soft, 0, 1)
    a[outside] = np.clip((dist[outside] - near * 0.45) / soft, 0, 1)
    a = cv2.GaussianBlur(a, (3, 3), 0)
    rgb = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], 1e-3)
    return np.concatenate([np.clip(rgb, 0, 255), a[..., None] * 255], 2).astype(np.uint8)


def main():
    src, out = sys.argv[1], sys.argv[2]
    end = int(sys.argv[sys.argv.index('--end') + 1]) if '--end' in sys.argv else 77
    v = np.load(src)[:end]
    bg = np.median(np.concatenate([v[0, :8].reshape(-1, 3), v[0, -8:].reshape(-1, 3)]), 0).astype(np.float32)
    os.makedirs(out, exist_ok=True)
    for i, fr in enumerate(v):
        cv2.imwrite(os.path.join(out, f'{i:04d}.png'), cv2.cvtColor(matte(fr, bg), cv2.COLOR_RGBA2BGRA))
    print(f'{len(v)} quadros, fundo {bg.round()}')


if __name__ == '__main__':
    t = np.full((40, 40, 3), 240, np.uint8)
    t[8:32, 8:32] = (150, 90, 200)  # contorno sombreado/colorido, como na arte
    t[10:30, 10:30] = 250  # interior parecido com o fundo dentro do contorno: precisa ficar opaco
    assert matte(t, np.array([240, 240, 240], np.float32))[20, 20, 3] == 255
    main()
