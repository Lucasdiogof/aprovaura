"""E1 — rig 2.5D por malha deformável sobre a ilustração original do Aurudo (neutro acenando).

Não gira recortes rígidos (proposta C). Cada camada do kit é deformada por linear blend skinning:
pesos suaves por osso (raiz, tronco, cabeça, rosto, olhos, braço de baixo, ombro e punho do aceno,
brilho), cadeia hierárquica de transformações e warp inverso por iteração de ponto fixo.
As juntas dobram de forma contínua, sem fresta, e o rosto ganha paralaxe dentro do visor.

Uso: python e1_rig.py <kit_neutral_wave> <saida> [demo|idle|wave] [--scale 0.5]
Kit: aprovaura-brand/aurudo-animation-kit/neutral-wave (camadas 1254 x 1254 na posição original).
"""
import math
import os
import sys

import cv2
import numpy as np

FPS = 60
PAD = 180  # margem para squash & stretch e salto sem cortar o capacete
N = 1254 + 2 * PAD


# ---------- matrizes 3x3 ----------
def T(dx, dy):
    return np.array([[1, 0, dx], [0, 1, dy], [0, 0, 1]], np.float64)


def about(c, deg=0.0, sx=1.0, sy=1.0):
    a = math.radians(deg)
    r = np.array([[math.cos(a) * sx, -math.sin(a) * sy, 0], [math.sin(a) * sx, math.cos(a) * sy, 0], [0, 0, 1]])
    return T(*c) @ r @ T(-c[0], -c[1])


# ---------- curvas ----------
def keys(t, ks):
    """Catmull-Rom sobre (tempo, valor): velocidade contínua, arcos e assentamento natural."""
    ts = [k[0] for k in ks]
    if t <= ts[0]:
        return ks[0][1]
    if t >= ts[-1]:
        return ks[-1][1]
    i = max(j for j in range(len(ts) - 1) if ts[j] <= t)
    p0 = ks[max(i - 1, 0)]
    p1, p2 = ks[i], ks[i + 1]
    p3 = ks[min(i + 2, len(ks) - 1)]
    h = p2[0] - p1[0]
    u = (t - p1[0]) / h
    m1 = (p2[1] - p0[1]) / (p2[0] - p0[0]) * h if p2[0] != p0[0] else 0
    m2 = (p3[1] - p1[1]) / (p3[0] - p1[0]) * h if p3[0] != p1[0] else 0
    u2, u3 = u * u, u * u * u
    return (2 * u3 - 3 * u2 + 1) * p1[1] + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * p2[1] + (u3 - u2) * m2


def smooth(e0, e1, t):
    x = min(max((t - e0) / (e1 - e0), 0.0), 1.0)
    return x * x * x * (x * (x * 6 - 15) + 10)


# ---------- pesos ----------
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) - PAD  # coordenadas do canvas original (1254)


def sig(v):
    return 1 / (1 + np.exp(-np.clip(v, -60, 60)))


def ellipse(cx, cy, rx, ry, feather=0.25):
    r = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    return sig((1 - r) / feather * 4)


def poly(pts, blur):
    m = np.zeros((N, N), np.float32)
    cv2.fillPoly(m, [np.array(pts, np.int32) + PAD], 1.0)
    return cv2.GaussianBlur(m, (0, 0), blur)


# pontos do personagem (canvas 1254, x para a direita, y para baixo)
FEET = (650, 1175)
HIPS = (650, 990)
NECK = (640, 628)
SHOULDER_L = (826, 748)  # braço que acena (esquerdo do personagem)
WRIST_L = (1012, 672)
SHOULDER_R = (455, 690)  # braço de baixo
EYE_L = (565, 412)  # olho à esquerda de quem olha
EYE_R = (812, 410)
SPARK = (985, 192)


def base_weights():
    order = [
        ('spark', ellipse(*SPARK, 88, 86, 0.3)),
        ('eyeL', ellipse(*EYE_L, 95, 62, 0.35)),
        ('eyeR', ellipse(*EYE_R, 85, 60, 0.35)),
        ('face', ellipse(690, 425, 270, 105, 0.45)),
        ('armR', poly([(380, 648), (505, 655), (505, 760), (440, 830), (440, 965), (330, 985), (262, 935),
                       (262, 860), (305, 790), (325, 700)], 10)),
        ('head', sig((NECK[1] - yy) / 14)),
        ('legs', sig((yy - 1010) / 20)),
    ]
    rem = np.ones((N, N), np.float32)
    w = {}
    for name, m in order:
        w[name] = rem * m
        rem = rem - w[name]
    w['torso'] = rem
    return w


def arm_weights():
    d = np.array(WRIST_L, np.float32) - np.array(SHOULDER_L, np.float32)
    s = ((xx - SHOULDER_L[0]) * d[0] + (yy - SHOULDER_L[1]) * d[1]) / float(d @ d)
    root = sig((0.12 - s) / 0.05)
    hand = sig((s - 0.97) / 0.07) * (1 - root)
    return {'torso': root, 'hand': hand, 'upper': 1 - root - hand}


# ---------- poses ao longo do tempo ----------
def pose(t, clip):
    p = dict(root_dy=0.0, root_sx=1.0, root_sy=1.0, root_scale=1.0, torso_rot=0.0, breath=0.0, head_rot=0.0,
             head_dy=0.0, face_dx=0.0, face_dy=0.0, blink=0.0, armR_rot=0.0, sh_rot=0.0, wr_rot=0.0, spark_dy=0.0,
             spark_rot=0.0)
    # vida parada: respiração, balanço com defasagem cabeça/tronco, brilho flutuando (períodos que fecham em 5,2 s)
    L = 5.2
    ph = 2 * math.pi * t / L
    p['breath'] = math.sin(2 * ph)
    p['torso_rot'] = 0.6 * math.sin(ph)
    p['head_rot'] = 1.4 * math.sin(ph - 0.55)
    p['face_dx'] = -5.0 * math.sin(ph - 0.55)
    p['head_dy'] = -2.0 * math.sin(2 * ph - 0.4)
    p['armR_rot'] = -0.9 * math.sin(2 * ph - 0.9)
    p['wr_rot'] = 2.0 * math.sin(2 * ph - 1.2)
    p['sh_rot'] = -0.8 * math.sin(2 * ph - 0.7)
    p['spark_dy'] = 7 * math.sin(ph * 2 + 1.0)
    p['spark_rot'] = 6 * math.sin(ph * 2)
    blink_at = [1.7, 4.4] if clip == 'idle' else [1.25, 6.9]
    for b in blink_at:  # piscada dos olhos fechados: espreme e volta em ~0,2 s
        p['blink'] = max(p['blink'], math.exp(-((t - b) / 0.055) ** 2))

    if clip == 'demo':
        # entrada: surge dos pés com esticada, aterrissa amassando, assenta com overshoot
        p['root_scale'] = keys(t, [(0, 0.0), (0.12, 0.35), (0.30, 1.04), (0.46, 1.0), (0.9, 1.0)])
        p['root_dy'] = keys(t, [(0, 0), (0.18, -70), (0.32, -40), (0.44, 0), (0.62, 0), (0.9, 0)])
        p['root_sy'] = keys(t, [(0, 1.0), (0.2, 1.14), (0.38, 1.05), (0.47, 0.9), (0.6, 1.03), (0.75, 0.99), (0.95, 1.0)])
        p['root_sx'] = p['root_sy'] ** -0.5  # preserva volume no squash & stretch
        p['head_rot'] += keys(t, [(0, -6), (0.3, -5), (0.5, 4), (0.7, -2), (0.95, 0)]) * (1 - smooth(0.7, 1.0, t))
        # aceno: antecipação, subida do braço, três balanços com amortecimento, inclinação da cabeça para a mão
        a0 = 2.6
        w = lambda k: [(a0 + a, v) for a, v in k]  # noqa: E731
        p['sh_rot'] += keys(t, w([(-0.3, 0), (0, 0), (0.18, 4), (0.42, -16), (0.7, -14), (1.0, -15), (1.3, -14),
                                  (1.6, -15), (1.85, -13), (2.2, 2), (2.45, -1), (2.7, 0)]))
        p['wr_rot'] += keys(t, w([(-0.3, 0), (0.18, 3), (0.42, -10), (0.62, 16), (0.84, -18), (1.06, 15), (1.28, -15),
                                  (1.5, 11), (1.7, -8), (1.95, 3), (2.25, -2), (2.6, 0)]))
        p['torso_rot'] += keys(t, w([(-0.3, 0), (0, 0), (0.2, 1.2), (0.45, -2.2), (1.7, -2.0), (2.15, 0.5), (2.6, 0)]))
        p['head_rot'] += keys(t, w([(-0.3, 0), (0, 0), (0.24, 1.5), (0.55, -5.5), (1.0, -4.5), (1.5, -6), (1.9, -3),
                                    (2.35, 0.8), (2.8, 0)]))
        p['face_dx'] += keys(t, w([(-0.3, 0), (0, 0), (0.3, -3), (0.6, 12), (1.8, 11), (2.3, -2), (2.8, 0)]))
        p['face_dy'] += keys(t, w([(0, 0), (0.6, -3), (1.8, -3), (2.4, 0)]))
        p['armR_rot'] += keys(t, w([(0, 0), (0.25, -1.5), (0.6, 3), (1.8, 2.5), (2.4, -1), (2.9, 0)]))
        p['root_dy'] += keys(t, w([(-0.2, 0), (0, 0), (0.2, 6), (0.42, -10), (0.65, 0), (1.9, 0), (2.4, 0)]))
    return p


def matrices(p):
    root = about(FEET, 0, p['root_sx'] * p['root_scale'], p['root_sy'] * p['root_scale'])
    root = T(0, p['root_dy']) @ root
    b = p['breath']
    torso = root @ about(HIPS, p['torso_rot'], 1 - 0.006 * b, 1 + 0.012 * b)
    head = torso @ T(0, p['head_dy']) @ about(NECK, p['head_rot'])
    face = head @ T(p['face_dx'], p['face_dy'])
    sq = 1 - 0.82 * p['blink']
    eyeL = face @ about(EYE_L, 0, 1 + 0.04 * p['blink'], sq)
    eyeR = face @ about(EYE_R, 0, 1 + 0.04 * p['blink'], sq)
    armR = torso @ about(SHOULDER_R, p['armR_rot'])
    upper = torso @ about(SHOULDER_L, p['sh_rot'])
    hand = upper @ about(WRIST_L, p['wr_rot'])
    spark = head @ T(0, p['spark_dy']) @ about(SPARK, p['spark_rot'])
    return dict(root=root, legs=root, torso=torso, head=head, face=face, eyeL=eyeL, eyeR=eyeR, armR=armR,
                upper=upper, hand=hand, spark=spark)


# ---------- warp ----------
def warp(img_pm, weights, mats, iters=8):
    """Imagem pré-multiplicada deformada por LBS: resolve u + d(u) = x por ponto fixo (converge para rotações < 60°)."""
    dx = np.zeros((N, N), np.float32)
    dy = np.zeros((N, N), np.float32)
    for name, wgt in weights.items():
        m = mats[name]
        dx += wgt * (m[0, 0] * xx + m[0, 1] * yy + m[0, 2] - xx)
        dy += wgt * (m[1, 0] * xx + m[1, 1] * yy + m[1, 2] - yy)
    ux, uy = xx.copy(), yy.copy()
    for _ in range(iters):
        sx = cv2.remap(dx, ux + PAD, uy + PAD, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        sy = cv2.remap(dy, ux + PAD, uy + PAD, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        ux, uy = xx - sx, yy - sy
    return cv2.remap(img_pm, ux + PAD, uy + PAD, cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def load_pm(path):
    im = cv2.imread(path, cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    im = cv2.copyMakeBorder(im, PAD, PAD, PAD, PAD, cv2.BORDER_CONSTANT, value=0)
    im[..., :3] *= im[..., 3:4]
    return im


def over(dst, src):
    return src + dst * (1 - src[..., 3:4])


def fill_behind(base, part, grow=6, radius=15, ring_y=575):
    """Atrás do braço é ar: apaga lascas e underpaint fora da raiz do ombro e reconstrói só o halo do anel."""
    d = np.array(WRIST_L, np.float32) - np.array(SHOULDER_L, np.float32)
    s = ((xx - SHOULDER_L[0]) * d[0] + (yy - SHOULDER_L[1]) * d[1]) / float(d @ d)
    hole = cv2.dilate((part[..., 3] > 0.02).astype(np.uint8), np.ones((2 * grow + 1,) * 2, np.uint8))
    hole &= (s > 0.35).astype(np.uint8)
    out = base.copy()
    out[hole > 0] = 0
    ring = hole & (yy < ring_y).astype(np.uint8)
    for c in range(4):
        ch = (out[..., c] * 255).astype(np.uint8)
        out[..., c] = cv2.inpaint(ch, ring, radius, cv2.INPAINT_TELEA).astype(np.float32) / 255
    out[..., :3] = np.minimum(out[..., :3], out[..., 3:4])  # mantém pré-multiplicado válido
    return out


def main():
    kit, out = sys.argv[1], sys.argv[2]
    clip = sys.argv[3] if len(sys.argv) > 3 and not sys.argv[3].startswith('--') else 'demo'
    scale = float(sys.argv[sys.argv.index('--scale') + 1]) if '--scale' in sys.argv else 0.5
    os.makedirs(out, exist_ok=True)
    base = load_pm(os.path.join(kit, '01_base_body.png'))
    arm = load_pm(os.path.join(kit, '02_forearm.png'))
    for f in ('03_hand.png', '04_cuff_front.png'):
        arm = over(arm, load_pm(os.path.join(kit, f)))
    strap = load_pm(os.path.join(kit, '05_strap_front.png'))
    base = fill_behind(base, arm)
    wb, wa = base_weights(), arm_weights()
    dur = {'demo': 8.0, 'idle': 5.2, 'wave': 3.0}[clip]
    n = int(round(dur * FPS))
    size = int(N * scale)
    for i in range(n):
        t = i / FPS
        mats = matrices(pose(t, clip))
        img = warp(base, wb, mats)
        img = over(img, warp(arm, wa, mats))
        img = over(img, warp(strap, {'torso': np.ones((N, N), np.float32)}, mats, iters=4))
        img = cv2.resize(np.clip(img, 0, 1), (size, size), interpolation=cv2.INTER_AREA)
        a = img[..., 3:4]
        rgb = np.where(a > 1e-4, img[..., :3] / np.maximum(a, 1e-4), 0)
        cv2.imwrite(os.path.join(out, f'{i:04d}.png'), (np.concatenate([rgb, a], 2) * 255 + 0.5).astype(np.uint8))
    print(f'{clip}: {n} quadros a {FPS} fps em {out}')


if __name__ == '__main__':
    assert abs(keys(0.5, [(0, 0), (1, 1)]) - 0.5) < 1e-9 and keys(2, [(0, 0), (1, 1)]) == 1
    m = about((10, 10), 90)
    assert np.allclose(m @ [20, 10, 1], [10, 20, 1])  # +90° gira no sentido horário na tela (y para baixo)
    main()
