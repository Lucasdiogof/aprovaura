"""Fase 7: faz uma entrada terminar exatamente na pose do idle.

As entradas E2 param maiores e mais baixas que o repouso (pernas saindo do quadro). Um crossfade sozinho
mostraria dois corpos. Aqui: nos últimos quadros a entrada é levada por uma similaridade (escala + translação,
medida pelo visor) até o tamanho e a posição do idle; depois uma mistura curta já com os corpos sobrepostos
termina no quadro 0 do idle, então a troca para o idle não tem salto.

Uso: python settle.py <entrada_rgba_dir> <idle_quadro0.png> <saida_dir> [quadros_ajuste=12] [quadros_mistura=8]
"""
import glob
import os
import sys

import cv2
import numpy as np

from face_lock import visor

DARK = np.array([32, 16, 18], np.float32)  # #121020 em BGR


def visor_of(im):
    a = im[..., 3:].astype(np.float32) / 255
    rgb = (im[..., :3] * a + DARK * (1 - a)).astype(np.uint8)[..., ::-1]
    _, p = visor(np.ascontiguousarray(rgb))
    assert p is not None, 'visor não encontrado'
    return p


def smooth(t):
    return t * t * (3 - 2 * t)


def main():
    src, idle_png, out = sys.argv[1:4]
    n_ramp = int(sys.argv[4]) if len(sys.argv) > 4 else 12
    n_fade = int(sys.argv[5]) if len(sys.argv) > 5 else 8
    fs = sorted(glob.glob(os.path.join(src, '*.png')))
    frames = [cv2.imread(f, cv2.IMREAD_UNCHANGED) for f in fs]
    idle = cv2.imread(idle_png, cv2.IMREAD_UNCHANGED)
    h, w = idle.shape[:2]
    pe, pi = visor_of(frames[-1]), visor_of(idle)
    k = pi[2] / pe[2]  # largura do visor
    # alinha o topo do visor e o centro horizontal (a altura do visor varia com o giro da cabeça)
    top_e, top_i = pe[1] - pe[3] / 2, pi[1] - pi[3] / 2
    dx, dy = pi[0] - k * pe[0], top_i - k * top_e
    print(f'escala {k:.3f}, deslocamento ({dx:.1f}, {dy:.1f})')

    # as pernas da entrada são mais longas (e saem do quadro): abaixo de y0 o corpo é encolhido na vertical por sy.
    # y0 e sy saem de uma busca que maximiza a sobreposição do alfa com o idle.
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)

    def remap(pm, t, y0, sy):
        s = 1 + (k - 1) * t
        s_y = 1 + (sy - 1) * t
        yd = np.where(ys > y0, y0 + (ys - y0) / s_y, ys)  # destino -> origem no espaço já alinhado
        return cv2.remap(pm, ((xs - dx * t) / s).astype(np.float32), ((yd - dy * t) / s).astype(np.float32),
                         cv2.INTER_LINEAR,
                         borderMode=cv2.BORDER_CONSTANT, borderValue=0)

    la, ia = frames[-1][..., 3].astype(np.float32), idle[..., 3] > 128

    def iou(q):
        m = remap(la, 1, *q) > 128
        return (m & ia).sum() / (m | ia).sum()

    y0, sy = max(((y0, sy) for y0 in range(300, 481, 20) for sy in np.arange(0.6, 1.001, 0.025)), key=iou)
    print(f'pernas: abaixo de y={y0}, escala vertical {sy:.3f}, IoU do alfa {iou((y0, sy)):.3f}')

    def warp(im, t):
        # alfa pré-multiplicado para a interpolação não criar halo
        a = im[..., 3:].astype(np.float32) / 255
        pm = np.dstack([im[..., :3] * a, im[..., 3:]]).astype(np.float32)
        r = remap(pm, t, y0, sy)
        al = np.maximum(r[..., 3:] / 255, 1e-6)
        return np.dstack([r[..., :3] / al, r[..., 3:]]).clip(0, 255)

    start = len(frames) - n_ramp
    res = [f.astype(np.float32) for f in frames[:start]]
    for j in range(n_ramp):
        res.append(warp(frames[start + j], smooth((j + 1) / n_ramp)))
    last, idf = res[-1], idle.astype(np.float32)
    for j in range(1, n_fade):
        t = smooth(j / n_fade)
        a0, a1 = last[..., 3:] / 255, idf[..., 3:] / 255
        a = a0 * (1 - t) + a1 * t
        rgb = (last[..., :3] * a0 * (1 - t) + idf[..., :3] * a1 * t) / np.maximum(a, 1e-6)
        res.append(np.dstack([rgb, a * 255]))
    res.append(idf)
    assert np.array_equal(res[-1].round().astype(np.uint8), idle), 'o último quadro tem de ser o quadro 0 do idle'
    os.makedirs(out, exist_ok=True)
    for i, f in enumerate(res):
        cv2.imwrite(os.path.join(out, f'{i:04d}.png'), f.round().clip(0, 255).astype(np.uint8))
    print(len(res), 'quadros')


if __name__ == '__main__':
    main()
