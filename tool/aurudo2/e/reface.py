"""Troca o rosto de um clipe E2 já recortado sem recortar de novo (fase 7).

O face_lock só altera pixels dentro do visor, que é opaco no recorte: basta copiar esses pixels do vídeo com o
rosto novo para os quadros RGBA existentes, mantendo o alfa. Evita rodar o BiRefNet em CPU outra vez.

Uso: python reface.py <bruto.npy> <com_rosto_novo.npy> <rgba_existente_dir> <saida_dir>
"""
import glob
import os
import sys

import cv2
import numpy as np


def main():
    raw, new, src, out = sys.argv[1:5]
    a, b = np.load(raw, mmap_mode='r'), np.load(new, mmap_mode='r')
    fs = sorted(glob.glob(os.path.join(src, '*.png')))
    assert len(fs) <= len(b), (len(fs), len(b))
    os.makedirs(out, exist_ok=True)
    n = 0
    for i, f in enumerate(fs):
        im = cv2.imread(f, cv2.IMREAD_UNCHANGED)
        ch = (np.abs(b[i].astype(np.int16) - a[i].astype(np.int16)).max(2) > 2).astype(np.uint8)
        ch = cv2.dilate(ch, np.ones((3, 3), np.uint8)).astype(bool) & (im[..., 3] > 240)
        im[ch, :3] = b[i][ch][:, ::-1]
        n += int(ch.sum())
        cv2.imwrite(os.path.join(out, os.path.basename(f)), im)
    print(f'{len(fs)} quadros; {n / max(len(fs), 1):.0f} px trocados por quadro')


if __name__ == '__main__':
    main()
