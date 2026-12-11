"""Farmando aura (fase 7): o rig de camadas que o app já usa (lib/assets/mascot/farm_hands, arte original
recortada em corpo, manga, mão e punho) portado para gerar clipes no enquadramento dos clipes E1/E2.

Mesma geometria e mesmo relógio de lib/features/aurudo_reaction/presentation/aurudo_farm_hands_animation.dart
(armPose, raise com cosseno, braço direito meio período atrás, inclinação do corpo para a palma erguida).
Só o corpo: halo, orbes e partículas ficam com a interface. Saída: RGBA no enquadramento da pose neutra A
(640 px, o mesmo de frame_in), para emendar com os outros clipes.

Clipes (60 fps): farm-in (1º ciclo, direito começa parado), farm-loop (1 período, loop exato),
farm-out (braço direito desce, esquerdo parado), farm-baixo.png (pose de repouso do farm, âncora de transição).

Uso: python farm_rig.py <saida_dir> [--size 640]
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image

LAYERS = 'lib/assets/mascot/farm_hands/aurudo_farm_hands_{}.webp'
ART_W, ART_H = 822, 800
SHOULDER, SLEEVE_END, HAND_O = (541, 447), (587, 548), (653.5, 428)
SQUASH = .64
LOW = dict(th=4.0, f=.97, lift=4.0, ha=176.0, hs=1.06)
HIGH = dict(th=7.0, f=.9, lift=62.0, ha=172.0, hs=1.1)  # fase 8: alternância mais alta (era 50)
PERIOD, RIGHT_OFF, FPS = .9, .45, 60
AXIS = math.atan2(SLEEVE_END[1] - SHOULDER[1], SLEEVE_END[0] - SHOULDER[0])


def T(x, y):
    return np.array([[1, 0, x], [0, 1, y], [0, 0, 1]], float)


def R(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], float)


def S(x, y):
    return np.diag([x, y, 1.0])


def arm_pose(r, v=0.0):
    """r: altura do braço (0..1); v: velocidade normalizada (-1..1). Fase 8: o pulso atrasa um pouco em relação
    ao antebraço (subindo, os dedos ficam para trás; descendo, sobem), em vez de girar junto com ele."""
    lerp = {k: LOW[k] + (HIGH[k] - LOW[k]) * r for k in LOW}
    lerp['ha'] += 4.0 * v
    vx, vy = (SLEEVE_END[0] - SHOULDER[0]) * lerp['f'], (SLEEVE_END[1] - SHOULDER[1]) * lerp['f']
    a = math.radians(lerp['th'])
    end = (SHOULDER[0] + math.cos(a) * vx - math.sin(a) * vy, SHOULDER[1] + math.sin(a) * vx + math.cos(a) * vy)
    sleeve = T(*SHOULDER) @ R(a) @ R(AXIS) @ S(lerp['f'], 1) @ R(-AXIS) @ T(-SHOULDER[0], -SHOULDER[1])
    wrist = (end[0] - 4 * r, end[1] - 10 - lerp['lift'])
    hand = T(*wrist) @ R(math.radians(lerp['ha'])) @ S(lerp['hs'], lerp['hs'] * SQUASH) @ T(-HAND_O[0], -HAND_O[1])
    return sleeve, hand


def speed(t, right):
    """Derivada de raise_ normalizada para -1..1."""
    tt = t - (RIGHT_OFF if right else 0)
    return 0.0 if tt < 0 else math.sin(2 * math.pi * tt / PERIOD)


def raise_(t, right, out=False):
    tt = t - (RIGHT_OFF if right else 0)
    if tt < 0 or (out and not right):
        return 0.0
    return (1 - math.cos(2 * math.pi * tt / PERIOD)) / 2


class Rig:
    def __init__(self, size, base_png):
        self.size = size
        self.L = [np.asarray(Image.open(LAYERS.format(n)).convert('RGBA'), np.float32) / 255
                  for n in ('body', 'sleeve', 'hand', 'cuff')]
        for im in self.L:  # pré-multiplicado: interpolação e composição sem franja
            im[..., :3] *= im[..., 3:]
        self.G = self._fit(base_png)

    def _fit(self, base_png):
        """Arte do farm -> quadro de saída, com a mesma altura e base da pose neutra A em frame_in."""
        a = np.asarray(Image.open(base_png).convert('RGBA'))[..., 3]
        ys, xs = np.nonzero(a > 20)
        k = int(self.size * 0.86) / max(a.shape)  # thumbnail de frame_in
        top, bot = ys.min() * k, ys.max() * k
        ox = (self.size - a.shape[1] * k) / 2
        oy = self.size - a.shape[0] * k - int(self.size * 0.05)
        b = self.L[0][..., 3]
        fy, fx = np.nonzero(b > 20 / 255)
        s = (bot - top) / (fy.max() - fy.min())
        # alinha pés e centro do corpo (sem o anel, que é assimétrico): coluna do meio da faixa das pernas
        legs = fx[fy > fy.max() - 0.25 * (fy.max() - fy.min())]
        cx_base = (xs[ys > ys.max() - 0.25 * (ys.max() - ys.min())].mean()) * k + ox
        return T(cx_base, oy + bot) @ S(s, s) @ T(-legs.mean(), -fy.max())

    def warp(self, im, M):
        return cv2.warpAffine(im, (self.G @ M)[:2], (self.size, self.size), flags=cv2.INTER_LINEAR,
                              borderMode=cv2.BORDER_CONSTANT, borderValue=0)

    def frame(self, rl, rr, vl=0.0, vr=0.0):
        lean = rr - rl
        c = (ART_W / 2, 400)
        whole = T(c[0] + .6 * lean * 4.19, c[1] - 1.6 * max(rl, rr) * 4.19) @ R(math.radians(.9 * lean)) @ T(-c[0], -c[1])
        out = self.warp(self.L[0], whole)
        mirror = T(824, 0) @ S(-1, 1)
        for right, r, v in ((False, rl, vl), (True, rr, vr)):
            sl, hd = arm_pose(r, v)
            m = whole if right else whole @ mirror
            parts = [(self.warp(self.L[1], m @ sl), 1)]
            hand = self.warp(self.L[2], m @ hd)
            cuff = self.warp(self.L[3], m @ hd)
            # sombra da palma, para cima e para trás (como no app): lê como mão em concha
            sh = self.warp(np.maximum(self.L[2], self.L[3]), m @ hd @ T(0, -24))[..., 3]
            sh = cv2.GaussianBlur(sh, (0, 0), 10 * self.G[0, 0]) * .45
            # fase 8: sombra de contato embaixo da mão, sobre o moletom: separa as duas palmas em 96–140 dp
            under = self.warp(np.maximum(self.L[2], self.L[3]), m @ hd @ T(0, 14))[..., 3]
            sh = np.maximum(sh, cv2.GaussianBlur(under, (0, 0), 5 * self.G[0, 0]) * .38)
            shadow = np.dstack([sh * 0x2E / 255, sh * 0x10 / 255, sh * 0x65 / 255, sh]).astype(np.float32)
            for layer in (parts[0][0], shadow, hand, cuff):
                out = layer + out * (1 - layer[..., 3:])
        rgb = np.where(out[..., 3:] > 1e-4, out[..., :3] / np.maximum(out[..., 3:], 1e-4), 0)
        return (np.dstack([rgb, out[..., 3]]).clip(0, 1) * 255).astype(np.uint8)


def main():
    out = sys.argv[1]
    size = int(sys.argv[sys.argv.index('--size') + 1]) if '--size' in sys.argv else 640
    base = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'refs', 'neutro_A_660.png')
    rig = Rig(size, base)
    n = round(PERIOD * FPS)
    def pose(t, left_on=True):
        return (raise_(t, False) if left_on else 0.0, raise_(t, True), speed(t, False) if left_on else 0.0,
                speed(t, True))

    clips = {'farm-in': [pose(i / FPS) for i in range(n)],
             'farm-loop': [pose(PERIOD + i / FPS) for i in range(n)],
             'farm-out': [pose(2 * PERIOD + i / FPS, False) for i in range(n // 2 + 1)]}
    # loop exato: o quadro seguinte ao último é o primeiro
    assert np.allclose(pose(2 * PERIOD), clips['farm-loop'][0])
    assert np.allclose(clips['farm-out'][-1][:2], 0) and np.allclose(clips['farm-in'][0][:2], 0)
    for name, poses in clips.items():
        d = os.path.join(out, name)
        os.makedirs(d, exist_ok=True)
        for i, p in enumerate(poses):
            Image.fromarray(rig.frame(*p)).save(f'{d}/{i:04d}.png')
    Image.fromarray(rig.frame(0, 0)).save(os.path.join(out, 'farm-baixo.png'))
    print({k: len(v) for k, v in clips.items()})


if __name__ == '__main__':
    main()
