"""E1 refinado (fase 6): o mesmo rig de malha do E1, agora sobre a pose neutra oficial (braços abaixados).

Diferenças para o E1 da fase 5:
- uma camada só (a pose neutra não tem braço sobreposto ao corpo), então não há buraco a reconstruir;
- pontos do rosto achados automaticamente (visor e traços via face_lock); corpo e braços em polígonos suaves;
- saída no MESMO enquadramento das gerações do E2 (frame_in: 86 % do quadro, ancorado embaixo), para trocar
  E1 <-> E2 na pose neutra sem salto visível.

Clipes: idle (loop 5,2 s), acerto (pulinho 1,6 s), erro (acolhe: inclina e se recompõe, 2,0 s). 60 fps nativos.
Uso: python e1n_rig.py <neutro_1254.png> <saida> idle|acerto|erro [--size 640]
"""
import math
import os
import sys

import cv2
import numpy as np

import e1_rig as R

N, PAD, xx, yy = R.N, R.PAD, R.xx, R.yy
FEET, HIPS, NECK = (646, 1175), (646, 930), (646, 640)
EYE_L, EYE_R, MOUTH, SPARK = (565, 408), (805, 405), (702, 493), (988, 190)
SH_L, SH_R = (440, 715), (860, 715)  # ombros: L = à esquerda de quem olha


def weights():
    order = [
        ('spark', R.ellipse(*SPARK, 80, 80, 0.3)),
        ('eyeL', R.ellipse(*EYE_L, 100, 66, 0.35)),
        ('eyeR', R.ellipse(*EYE_R, 74, 62, 0.35)),
        ('face', R.ellipse(655, 440, 250, 125, 0.45)),
        ('armL', R.poly([(330, 690), (470, 700), (470, 790), (430, 930), (390, 960), (300, 950), (270, 870),
                         (300, 760)], 12)),
        ('armR', R.poly([(830, 700), (960, 690), (1000, 760), (1030, 870), (1000, 960), (900, 965), (860, 930),
                         (830, 790)], 12)),
        ('head', R.sig((NECK[1] - yy) / 14)),
        ('legs', R.sig((yy - 975) / 20)),
    ]
    rem = np.ones((N, N), np.float32)
    w = {}
    for name, m in order:
        w[name] = rem * m
        rem = rem - w[name]
    w['torso'] = rem
    return w


def pose(t, clip):
    p = dict(root_dy=0.0, root_sx=1.0, root_sy=1.0, torso_rot=0.0, breath=0.0, head_rot=0.0, head_dy=0.0,
             face_dx=0.0, face_dy=0.0, blink=0.0, armL=0.0, armR=0.0, spark_dy=0.0, spark_rot=0.0)
    L = 5.2  # tudo fecha em 5,2 s: loop exato
    ph = 2 * math.pi * t / L
    p['breath'] = math.sin(2 * ph)
    p['torso_rot'] = 0.5 * math.sin(ph)
    p['head_rot'] = 1.6 * math.sin(ph - 0.55)
    p['face_dx'] = -5.0 * math.sin(ph - 0.55)
    p['head_dy'] = -2.0 * math.sin(2 * ph - 0.4)
    p['armL'] = 1.2 * math.sin(2 * ph - 0.9)  # braços acompanham a respiração com atraso
    p['armR'] = -1.2 * math.sin(2 * ph - 0.9)
    p['spark_dy'] = 7 * math.sin(2 * ph + 1.0)
    p['spark_rot'] = 6 * math.sin(2 * ph)
    for b in ({'idle': [1.7, 4.4], 'acerto': [1.35], 'erro': [0.35]}[clip]):
        p['blink'] = max(p['blink'], math.exp(-((t - b) / 0.055) ** 2))
    if clip == 'acerto':  # antecipação, pulinho com esticada, aterrissagem amassando, assentamento
        p['root_dy'] = R.keys(t, [(0, 0), (0.12, 8), (0.22, 10), (0.42, -70), (0.58, -60), (0.72, 0), (0.86, 4),
                                  (1.05, 0), (1.6, 0)])
        p['root_sy'] = R.keys(t, [(0, 1), (0.2, 0.92), (0.34, 1.1), (0.55, 1.02), (0.72, 0.9), (0.9, 1.03),
                                  (1.1, 1.0), (1.6, 1.0)])
        p['root_sx'] = p['root_sy'] ** -0.5
        p['armL'] += R.keys(t, [(0, 0), (0.2, 4), (0.45, -14), (0.7, -6), (1.0, 2), (1.4, 0)])
        p['armR'] += R.keys(t, [(0, 0), (0.2, -4), (0.45, 14), (0.7, 6), (1.0, -2), (1.4, 0)])
        p['head_rot'] += R.keys(t, [(0, 0), (0.22, 2), (0.5, -4), (0.8, 3), (1.1, -1), (1.5, 0)])
        p['face_dy'] += R.keys(t, [(0, 0), (0.22, 3), (0.5, -6), (0.9, 0)])
    if clip == 'erro':  # acolhe: inclina a cabeça, ombros cedem um pouco, respira e volta confiante
        p['head_rot'] += R.keys(t, [(0, 0), (0.35, 7), (1.1, 8), (1.6, -1.5), (2.0, 0)])
        p['face_dx'] += R.keys(t, [(0, 0), (0.35, 8), (1.1, 9), (1.6, -1), (2.0, 0)])
        p['face_dy'] += R.keys(t, [(0, 0), (0.35, 5), (1.1, 5), (1.6, -2), (2.0, 0)])
        p['torso_rot'] += R.keys(t, [(0, 0), (0.4, 1.5), (1.1, 1.8), (1.6, -0.5), (2.0, 0)])
        p['root_sy'] = R.keys(t, [(0, 1), (0.4, 0.975), (1.1, 0.975), (1.5, 1.012), (2.0, 1.0)])
        p['root_sx'] = p['root_sy'] ** -0.5
        p['armL'] += R.keys(t, [(0, 0), (0.4, 2), (1.1, 2), (1.6, -1), (2.0, 0)])
        p['armR'] += R.keys(t, [(0, 0), (0.4, -2), (1.1, -2), (1.6, 1), (2.0, 0)])
    return p


def matrices(p):
    root = R.T(0, p['root_dy']) @ R.about(FEET, 0, p['root_sx'], p['root_sy'])
    b = p['breath']
    torso = root @ R.about(HIPS, p['torso_rot'], 1 - 0.006 * b, 1 + 0.012 * b)
    head = torso @ R.T(0, p['head_dy']) @ R.about(NECK, p['head_rot'])
    face = head @ R.T(p['face_dx'], p['face_dy'])
    sq = 1 - 0.82 * p['blink']
    return dict(root=root, legs=root, torso=torso, head=head, face=face,
                eyeL=face @ R.about(EYE_L, 0, 1 + 0.04 * p['blink'], sq),
                eyeR=face @ R.about(EYE_R, 0, 1 + 0.04 * p['blink'], sq),
                armL=torso @ R.about(SH_L, p['armL']), armR=torso @ R.about(SH_R, p['armR']),
                spark=head @ R.T(0, p['spark_dy']) @ R.about(SPARK, p['spark_rot']))


def to_frame(img, size):
    """Mesmo enquadramento do frame_in do E2: personagem em 86 % do lado, 5 % de margem embaixo."""
    s = size * 0.86 / 1254
    big = cv2.resize(img, (round(N * s),) * 2, interpolation=cv2.INTER_AREA)
    ox = round((size - 1254 * s) / 2 - PAD * s)
    oy = round(size - 1254 * s - size * 0.05 - PAD * s)
    out = np.zeros((size, size, 4), np.float32)
    x0, y0 = max(ox, 0), max(oy, 0)
    x1, y1 = min(ox + big.shape[1], size), min(oy + big.shape[0], size)
    out[y0:y1, x0:x1] = big[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    return out


def main():
    src, out, clip = sys.argv[1], sys.argv[2], sys.argv[3]
    size = int(sys.argv[sys.argv.index('--size') + 1]) if '--size' in sys.argv else 640
    os.makedirs(out, exist_ok=True)
    base = R.load_pm(src)
    w = weights()
    n = int(round({'idle': 5.2, 'acerto': 1.6, 'erro': 2.0}[clip] * R.FPS))
    for i in range(n):
        img = to_frame(np.clip(R.warp(base, w, matrices(pose(i / R.FPS, clip))), 0, 1), size)
        a = img[..., 3:4]
        rgb = np.where(a > 1e-4, img[..., :3] / np.maximum(a, 1e-4), 0)
        cv2.imwrite(os.path.join(out, f'{i:04d}.png'), (np.concatenate([rgb, a], 2) * 255 + 0.5).astype(np.uint8))
    print(f'{clip}: {n} quadros a {R.FPS} fps')


if __name__ == '__main__':
    p0 = pose(0.0, 'idle')
    assert abs(p0['blink']) < 1e-6 and all(abs(pose(5.2, 'idle')[k] - p0[k]) < 1e-6 for k in p0)  # loop exato
    main()
