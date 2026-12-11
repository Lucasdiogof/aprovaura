"""Demonstração gravada do laboratório de interação (fase 6): a mesma máquina de estados do lab/index.html,
renderizada quadro a quadro para revisão (o ChatGPT e quem não abrir o HTML veem o mesmo comportamento).

Cartão de questão com o Aurudo no canto em 96, 140 e 200 px lado a lado. Roteiro: entrada -> espera (idle E1)
-> acerto (E1) -> erro (acolhe, E2) -> sequência de acertos -> comemoração (E2 + confete desenhado fora do vídeo)
-> interrupção por novo evento (crossfade 120 ms) -> farmando aura (E2 + partículas) -> idle.
Clipes E2 a 24 fps são mostrados no relógio de 60 fps segurando quadros (sem interpolação).

Uso: python demo_interacao.py <clipes.json> <saida.mp4> [--escuro]
clipes.json: {"idle": ["pasta_rgba", fps, true], "acerto": [...], ...}
"""
import glob
import json
import math
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FPS = 60
W, H = 1920, 1080
SIZES = (96, 140, 200)
XF = 0.12  # crossfade de interrupção / troca de clipe, em segundos

# roteiro: (instante, evento, legenda, resposta destacada)
SCRIPT = [
    (0.0, 'entrada', 'Entrada: o Aurudo chega na tela', None),
    (3.6, 'idle', 'Espera: idle E1 (malha, 60 fps)', None),
    (5.6, 'acerto', 'Resposta correta: reação curta E1', 1),
    (8.0, 'erro', 'Resposta incorreta: acolhimento E2, sem ficar triste demais', 0),
    (12.0, 'acerto', 'Sequência: 2 acertos', 1),
    (14.0, 'comemora', 'Sequência de 3: comemoração E2 + confete (Flutter, fora do vídeo)', 1),
    (15.6, 'acerto', 'Interrupção: nova resposta corta a comemoração (crossfade 120 ms), o estudo não espera', 1),
    (18.0, 'farm', 'Farmando aura: E2 + partículas de aura desenhadas fora do vídeo', None),
    (22.5, 'idle', 'Retorno ao idle', None),
    (25.0, None, None, None),
]


def font(sz):
    for f in ('C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/arial.ttf'):
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            pass
    return ImageFont.load_default()


class Clip:
    def __init__(self, folder, fps, loop):
        self.fs = sorted(glob.glob(folder + '/*.png'))
        self.fps, self.loop = fps, loop
        self.cache = {}

    @property
    def dur(self):
        return len(self.fs) / self.fps

    def frame(self, t, size):
        i = int(t * self.fps)
        i = i % len(self.fs) if self.loop else min(i, len(self.fs) - 1)
        k = (i, size)
        if k not in self.cache:
            im = cv2.cvtColor(cv2.imread(self.fs[i], cv2.IMREAD_UNCHANGED), cv2.COLOR_BGRA2RGBA)
            self.cache[k] = cv2.resize(im, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        return self.cache[k]


def timeline(clips):
    """Para cada instante devolve [(clipe, tempo_no_clipe, peso)] respeitando fim de clipe e interrupções."""
    segs = []
    for (t0, ev, cap, ans), (t1, *_ ) in zip(SCRIPT, SCRIPT[1:]):
        if ev is None:
            break
        segs.append([t0, t1, ev, cap, ans])
    out = []  # lista de (início, clipe) já com o retorno automático ao idle quando um clipe termina
    for t0, t1, ev, cap, ans in segs:
        out.append((t0, ev, cap, ans))
        c = clips[ev]
        if not c.loop and t0 + c.dur < t1:
            out.append((t0 + c.dur, 'idle', None, None))
    return out


def state_at(t, tl, clips):
    cur = max(i for i, s in enumerate(tl) if s[0] <= t)
    t0, ev = tl[cur][0], tl[cur][1]
    res = [(clips[ev], t - t0, 1.0)]
    if cur > 0 and t - t0 < XF:
        pt0, pev = tl[cur - 1][0], tl[cur - 1][1]
        w = (t - t0) / XF
        res = [(clips[pev], t - pt0, 1 - w), (clips[ev], t - t0, w)]
    cap = next(s[2] for s in reversed(tl[:cur + 1]) if s[2])
    ans = next((s[3] for s in reversed(tl[:cur + 1]) if s[2]), None)
    return res, cap, ans, ev, t - t0


def particles(img, kind, k, cx, cy, size):
    if k > 1:
        return
    rng = np.random.default_rng(7)
    d = ImageDraw.Draw(img)
    cols = [(124, 77, 255), (0, 208, 224), (255, 204, 51), (255, 95, 162)]
    if kind == 'comemora':
        for _ in range(50):
            vx, vy = rng.uniform(-1, 1) * size * 1.4, -rng.uniform(0.6, 1.6) * size * 1.5
            x, y = cx + vx * k, cy + vy * k + 2.2 * size * k * k
            r = size * 0.035
            d.rectangle([x, y, x + r, y + r * 0.6], fill=cols[rng.integers(4)])
    else:
        for j in range(24):
            a = j / 24 * 6.28 + k * 5
            x = cx + math.cos(a) * size * 0.55
            y = cy - k * size * 0.5 + math.sin(a) * size * 0.14
            r = size * 0.025 * (1 - k)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(155, 123, 255))


def main():
    clips = {k: Clip(p, f, l) for k, (p, f, l) in json.load(open(sys.argv[1], encoding='utf-8')).items()}
    out = sys.argv[2]
    dark = '--escuro' in sys.argv
    pal = dict(bg=(18, 16, 32), card=(29, 25, 52), ink=(239, 234, 255), mut=(165, 159, 194)) if dark else \
        dict(bg=(244, 242, 250), card=(255, 255, 255), ink=(29, 24, 48), mut=(107, 100, 133))
    tl = timeline(clips)
    f_q, f_o, f_c, f_t = font(30), font(26), font(30), font(22)
    opts = ['Sydney', 'Canberra', 'Melbourne']
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS),
                          '-i', '-', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-r', str(FPS), out],
                         stdin=subprocess.PIPE)
    n = int(SCRIPT[-1][0] * FPS)
    for i in range(n):
        t = i / FPS
        layers, cap, ans, ev, tin = state_at(t, tl, clips)
        img = Image.new('RGB', (W, H), pal['bg'])
        d = ImageDraw.Draw(img)
        for col, size in enumerate(SIZES):
            x0 = 40 + col * 627
            d.rounded_rectangle([x0, 90, x0 + 587, 860], 28, fill=pal['card'])
            d.text((x0 + 24, 108), f'{size} px', font=f_t, fill=pal['mut'])
            d.multiline_text((x0 + 32, 150 + max(size - 110, 0)), 'Qual é a capital\nda Austrália?', font=f_q, fill=pal['ink'])
            for j, o in enumerate(opts):
                y = 330 + j * 96 + max(size - 110, 0)
                hl = ans is not None and j == ans and tin < 1.2
                fill = ((31, 184, 116) if ans == 1 else (229, 72, 77)) if hl else pal['card']
                d.rounded_rectangle([x0 + 32, y, x0 + 555, y + 76], 16, fill=fill, outline=pal['mut'], width=2)
                d.text((x0 + 56, y + 20), o, font=f_o, fill=(255, 255, 255) if hl else pal['ink'])
            mx, my = x0 + 587 - size - 18, 106
            acc = np.zeros((size, size, 4), np.float32)
            for c, tc, w in layers:
                acc += c.frame(tc, size) * w
            a = acc[..., 3:]
            rgb = np.where(a > 1e-4, acc[..., :3] / np.maximum(a, 1e-4), 0)
            base = np.asarray(img, np.float32)[my:my + size, mx:mx + size] / 255
            comp = rgb * a + base * (1 - a)
            arr = np.asarray(img).copy()
            arr[my:my + size, mx:mx + size] = (comp * 255).clip(0, 255).astype(np.uint8)
            img = Image.fromarray(arr)
            d = ImageDraw.Draw(img)
            if ev in ('comemora', 'farm'):
                particles(img, ev, tin / (1.6 if ev == 'comemora' else 2.5), mx + size / 2, my + size * 0.55, size)
                d = ImageDraw.Draw(img)
        d.text((40, 30), 'Aurudo · laboratório de interação (experimental, fora do app)', font=f_t, fill=pal['mut'])
        d.text((40, 900), cap, font=f_c, fill=pal['ink'])
        d.text((40, 950), f't = {t:5.2f} s   clipe: {ev}', font=f_t, fill=pal['mut'])
        p.stdin.write(np.asarray(img).tobytes())
    p.stdin.close()
    assert p.wait() == 0
    print(out, n, 'quadros a', FPS)


if __name__ == '__main__':
    main()
