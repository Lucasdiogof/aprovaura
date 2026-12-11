"""Interpola um clipe do E2 (24 fps nativos) para outro FPS com RIFE v4.6 (rife-ncnn-vulkan, MIT).

Interpola o vídeo bruto sobre o fundo escuro e só depois recorta (matte_pro): interpolar alfa separado
desalinha cor e máscara. O loop é preservado: o último quadro é igual ao primeiro, então N = (n-1)*fator + 1.

Uso: python interp.py <entrada.npy> <saida.npy> <fps_alvo> [--end 77]
"""
import os
import subprocess
import sys
import tempfile

import cv2
import numpy as np

RIFE = 'C:/Users/lucas/tools/rife/rife-ncnn-vulkan-20221029-windows'


def main():
    src, out, fps = sys.argv[1], sys.argv[2], float(sys.argv[3])
    end = int(sys.argv[sys.argv.index('--end') + 1]) if '--end' in sys.argv else None
    v = np.load(src)[:end]
    n = round((len(v) - 1) * fps / 24) + 1
    with tempfile.TemporaryDirectory() as d:
        os.makedirs(f'{d}/i')
        os.makedirs(f'{d}/o')
        for i, fr in enumerate(v):
            cv2.imwrite(f'{d}/i/{i:04d}.png', cv2.cvtColor(fr, cv2.COLOR_RGB2BGR))
        subprocess.run([f'{RIFE}/rife-ncnn-vulkan.exe', '-i', f'{d}/i', '-o', f'{d}/o', '-m', f'{RIFE}/rife-v4.6',
                        '-n', str(n), '-f', '%04d.png'], check=True, capture_output=True)
        fs = sorted(os.listdir(f'{d}/o'))
        r = np.stack([cv2.cvtColor(cv2.imread(f'{d}/o/{f}'), cv2.COLOR_BGR2RGB) for f in fs])
    assert len(r) == n, (len(r), n)
    np.save(out, r)
    print(f'{len(v)} quadros a 24 fps -> {len(r)} quadros a {fps:g} fps')


if __name__ == '__main__':
    main()
