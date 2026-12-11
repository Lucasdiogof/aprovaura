"""Comparativo lado a lado sincronizado, fundo claro e escuro, mesma escala aparente (altura do personagem).

Fontes (label=tipo:caminho[@início_s][#recorte]):
  frames:<pasta de PNG RGBA a 60 fps>   frames24:<pasta a 24 fps nativos>   frames16:<pasta a 16 fps (Wan 2.1)>   sufixo * no caminho = repete em loop   webp:<WebP animado RGBA>   img:<imagem estática RGBA>
  mp4:<vídeo opaco>#x,y,w,h,linha_escura  (já tem o próprio fundo; recorte claro, e o escuro deslocado em y)
Uso: python compare.py <saida.mp4> <duração_s> <fonte> [<fonte> ...] [--sizes]
--sizes: em vez de grande, mostra cada proposta a 96/140/200 px lógicos (2x físicos).
"""
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

FPS = 60
CELL = 360
BGS = [(244, 242, 250), (18, 16, 32)]


def fit(rgba, h):
    """Escala pelo bbox do alfa para que o personagem tenha altura h (mesma escala aparente)."""
    a = rgba[..., 3]
    ys, xs = np.nonzero(a > 24)
    if len(ys) == 0:
        return rgba
    crop = rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    s = h / crop.shape[0]
    return cv2.resize(crop, (max(1, int(crop.shape[1] * s)), h), interpolation=cv2.INTER_AREA)


class Src:
    def __init__(self, spec):
        self.label, rest = spec.split('=', 1)
        kind, path = rest.split(':', 1)
        self.crop = None
        if '#' in path:
            path, c = path.split('#')
            self.crop = [int(v) for v in c.split(',')]
        self.t0 = 0.0
        if '@' in path:
            path, t0 = path.rsplit('@', 1)
            self.t0 = float(t0)
        self.loop = path.endswith('*')
        path = path.rstrip('*')
        self.fps = {'frames24': 24, 'frames16': 16}.get(kind, FPS)
        kind = 'frames' if kind in ('frames24', 'frames16') else kind
        self.kind = kind
        self.fixed_h = None
        if kind == 'frames':
            import glob
            self.files = sorted(glob.glob(path + '/*.png'))
        elif kind == 'webp':
            im = Image.open(path)
            self.frames = []
            for i in range(im.n_frames):
                im.seek(i)
                self.frames.append(np.array(im.convert('RGBA')))
        elif kind == 'img':
            self.frames = [np.array(Image.open(path).convert('RGBA'))]
        elif kind == 'mp4':
            cap = cv2.VideoCapture(path)
            self.frames = []
            while True:
                ok, f = cap.read()
                if not ok:
                    break
                self.frames.append(f[..., ::-1])
        # escala comum: altura do personagem no 1º quadro
        if kind != 'mp4':
            first = self.get(0, raw=True)
            ys = np.nonzero(first[..., 3] > 24)[0]
            self.ref_h = ys.max() - ys.min() + 1

    def get(self, t, raw=False):
        i = int((t + self.t0) * self.fps + 1e-6)
        n = len(self.files) if self.kind == 'frames' else len(self.frames)
        i = i % n if self.loop else min(max(i, 0), n - 1)
        if self.kind == 'frames':
            return cv2.cvtColor(cv2.imread(self.files[i], cv2.IMREAD_UNCHANGED), cv2.COLOR_BGRA2RGBA)
        return self.frames[i]

    def cell(self, t, dark, h):
        f = self.get(t)
        if self.kind == 'mp4':
            x, y, w, hh, dy = self.crop
            f = f[y + (dy if dark else 0): y + (dy if dark else 0) + hh, x:x + w]
            s = CELL / max(w, hh)
            f = cv2.resize(np.ascontiguousarray(f), (int(w * s), int(hh * s)), interpolation=cv2.INTER_AREA)
            out = np.full((CELL, CELL, 3), BGS[dark], np.uint8)
            out[(CELL - f.shape[0]) // 2:(CELL - f.shape[0]) // 2 + f.shape[0],
                (CELL - f.shape[1]) // 2:(CELL - f.shape[1]) // 2 + f.shape[1]] = f
            return out
        # escala fixa por fonte (não reescala a cada quadro: o movimento continua visível)
        s = h / self.ref_h
        f = cv2.resize(f, (int(f.shape[1] * s), int(f.shape[0] * s)), interpolation=cv2.INTER_AREA)
        bg = Image.new('RGB', (CELL, CELL), BGS[dark])
        im = Image.fromarray(f)
        bg.paste(im, ((CELL - im.width) // 2, CELL - im.height - 12 + (im.height - int(self.ref_h * s)) // 2), im)
        return np.array(bg)


def main():
    out, dur = sys.argv[1], float(sys.argv[2])
    sizes = '--sizes' in sys.argv
    srcs = [Src(s) for s in sys.argv[3:] if not s.startswith('--')]
    n = int(dur * FPS)
    cw = 460 if sizes else CELL
    W, H = cw * len(srcs), CELL * 2 + 26
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r',
                           str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', out],
                          stdin=subprocess.PIPE)
    for i in range(n):
        t = i / FPS
        canvas = Image.new('RGB', (W, H), (255, 255, 255))
        d = ImageDraw.Draw(canvas)
        for j, s in enumerate(srcs):
            d.text((j * cw + 8, 6), s.label, fill=(40, 30, 70))
            for dark in (0, 1):
                if sizes:  # o mesmo quadro com o personagem a 96, 140 e 200 px de altura (pixels reais, 1x)
                    c = np.full((CELL, cw, 3), BGS[dark], np.uint8)
                    x = 6
                    for px in (96, 140, 200):
                        tile = s.cell(t, dark, int(px * 0.9)) if s.kind != 'mp4' else cv2.resize(
                            s.cell(t, dark, 0), (px, px), interpolation=cv2.INTER_AREA)
                        h0 = tile.shape[0]
                        cx = tile.shape[1] // 2
                        tile = tile[h0 - px:h0, cx - px // 2:cx - px // 2 + px] if s.kind != 'mp4' else tile
                        c[CELL - px - 10:CELL - 10, x:x + px] = tile
                        x += px + 4
                    cellimg = c
                else:
                    cellimg = s.cell(t, dark, int(CELL * 0.86))
                canvas.paste(Image.fromarray(cellimg), (j * cw, 26 + dark * CELL))
        ff.stdin.write(np.array(canvas).tobytes())
    ff.stdin.close()
    ff.wait()
    print(out)


if __name__ == '__main__':
    main()
