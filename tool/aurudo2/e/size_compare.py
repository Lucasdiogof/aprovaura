"""Fase 7: tamanho x qualidade x formato para os clipes com alfa.

Para cada clipe e cada resolução (256/360/480/640), codifica em VP9+alfa (WebM), WebP animado e H.264 com alfa
empilhado (cor em cima, alfa embaixo, decodificado por shader), decodifica de volta e mede SSIM contra o mestre
reduzido à mesma resolução (composto sobre cinza médio, para que erros de alfa também contem). Gera a tabela CSV e
uma prancha com o quadro do meio mostrado em 96/140/200 dp a 3x (288/420/600 px físicos).

Uso: python size_compare.py <saida_dir> nome=<pasta_rgba>@<fps> [...]
"""
import csv
import glob
import os
import subprocess
import sys
import tempfile

import cv2
import numpy as np

SIZES = (256, 360, 480, 640)
FMT = {
    'webm-vp9': ('webm', ['-c:v', 'libvpx-vp9', '-pix_fmt', 'yuva420p', '-b:v', '0', '-crf', '34', '-row-mt', '1']),
    'webp-anim': ('webp', ['-c:v', 'libwebp_anim', '-lossless', '0', '-quality', '75', '-loop', '0',
                           '-pix_fmt', 'yuva420p']),
    'h264-empilhado': ('mp4', ['-c:v', 'libx264', '-crf', '23', '-preset', 'slow', '-pix_fmt', 'yuv420p',
                               '-movflags', '+faststart']),
}


def load(src, s):
    fs = sorted(glob.glob(os.path.join(src, '*.png')))
    return np.stack([cv2.resize(cv2.imread(f, cv2.IMREAD_UNCHANGED), (s, s), interpolation=cv2.INTER_AREA)
                     for f in fs])


def encode(frames, fps, kind, path, tmp):
    for i, f in enumerate(frames):
        if kind == 'h264-empilhado':
            f = np.vstack([f[..., :3], cv2.cvtColor(f[..., 3], cv2.COLOR_GRAY2BGR)])
        cv2.imwrite(os.path.join(tmp, f'{i:04d}.png'), f)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(fps), '-i', os.path.join(tmp, '%04d.png'),
                    *FMT[kind][1], path], check=True)


def decode(path, kind, n, s):
    h = 2 * s if kind == 'h264-empilhado' else s
    pre = ['-c:v', 'libvpx-vp9'] if kind == 'webm-vp9' else []
    fmt = 'bgr24' if kind == 'h264-empilhado' else 'bgra'
    raw = subprocess.run(['ffmpeg', '-v', 'error', *pre, '-i', path, '-f', 'rawvideo', '-pix_fmt', fmt, '-'],
                         check=True, capture_output=True).stdout
    v = np.frombuffer(raw, np.uint8).reshape(-1, h, s, 3 if fmt == 'bgr24' else 4)[:n]
    if kind == 'h264-empilhado':
        v = np.concatenate([v[:, :s], v[:, s:, :, :1]], axis=3)
    return v


def over_grey(v):
    a = v[..., 3:].astype(np.float32) / 255
    return (v[..., :3] * a + 128 * (1 - a)).astype(np.uint8)


def ssim(a, b):
    a, b = cv2.cvtColor(a, cv2.COLOR_BGR2GRAY).astype(np.float64), cv2.cvtColor(b, cv2.COLOR_BGR2GRAY).astype(
        np.float64)
    c1, c2 = 6.5025, 58.5225
    mu_a, mu_b = cv2.GaussianBlur(a, (11, 11), 1.5), cv2.GaussianBlur(b, (11, 11), 1.5)
    va = cv2.GaussianBlur(a * a, (11, 11), 1.5) - mu_a ** 2
    vb = cv2.GaussianBlur(b * b, (11, 11), 1.5) - mu_b ** 2
    cov = cv2.GaussianBlur(a * b, (11, 11), 1.5) - mu_a * mu_b
    return float((((2 * mu_a * mu_b + c1) * (2 * cov + c2)) / ((mu_a ** 2 + mu_b ** 2 + c1) * (va + vb + c2))).mean())


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    rows, sheet = [], []
    for arg in sys.argv[2:]:
        name, rest = arg.split('=', 1)
        src, fps = rest.rsplit('@', 1)
        for s in SIZES:
            ref = load(src, s)
            for kind, (ext, _) in FMT.items():
                path = os.path.join(out, f'{name}-{s}.{ext}')
                with tempfile.TemporaryDirectory() as tmp:
                    encode(ref, fps, kind, path, tmp)
                dec = decode(path, kind, len(ref), s)
                assert len(dec) == len(ref), (path, len(dec), len(ref))
                q = np.mean([ssim(over_grey(ref[i]), over_grey(dec[i])) for i in range(0, len(ref), 4)])
                kb = os.path.getsize(path) / 1024
                rows.append([name, fps, len(ref), s, kind, round(kb), round(q, 4)])
                print(*rows[-1], flush=True)
                if kind == 'webp-anim':
                    mid = over_grey(dec[len(dec) // 2])
                    sheet.append((name, s, [cv2.resize(mid, (d, d), interpolation=cv2.INTER_AREA)
                                            for d in (288, 420, 600)]))
    with open(os.path.join(out, 'tamanhos.csv'), 'w', newline='', encoding='utf-8') as f:
        csv.writer(f).writerows([['clipe', 'fps', 'quadros', 'px', 'formato', 'KB', 'SSIM']] + rows)
    # prancha: uma linha por (clipe, resolução); colunas = exibição a 96/140/200 dp em 3x
    lines = []
    for name, s, ims in sheet:
        row = np.full((620, 1340, 3), 40, np.uint8)
        x = 10
        for im in ims:
            row[10:10 + im.shape[0], x:x + im.shape[1]] = im
            x += im.shape[1] + 10
        cv2.putText(row, f'{name} {s}px', (10, 610), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (240, 240, 240), 2)
        lines.append(row)
    cv2.imwrite(os.path.join(out, 'prancha_96_140_200dp.jpg'), np.vstack(lines), [cv2.IMWRITE_JPEG_QUALITY, 85])


if __name__ == '__main__':
    main()
