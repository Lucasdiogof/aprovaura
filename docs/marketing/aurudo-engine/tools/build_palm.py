"""Mão aberta com a palma para cima (luva do Aurudo) para o gesto de farmar Aura.

A arte original só tem punho, dedo apontando e mão de tchau. Esta mão é modelada em 3D (campo de
distância: palma em concha, três dedos gordinhos e polegar, punho da luva) e renderizada com a mesma
paleta e iluminação das luvas raster (branco-lilás fosco, sombra lavanda, borda ciano embaixo e
violeta na lateral). Saída: rig/palm_up.webp (mão direita do personagem; a esquerda é o espelho) e a
entrada `palm_up` em rig.json / rig-data.js, com o pivô no centro do punho da luva.

uso: python tools/build_palm.py [--preview arquivo.png]
"""
import json, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RIG = os.path.join(HERE, '..', 'rig')
PX = 2.4          # pixels por unidade do canvas na imagem gerada (o rig exibe em unidades do canvas)
SS = 3            # superamostragem
PITCH, YAW = 40.0, -8.0  # câmera um pouco acima (olha para baixo) e levemente de lado


def norm(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def sd_ellipsoid(p, c, r):
    q = (p - c) / r
    k0 = np.linalg.norm(q, axis=-1)
    k1 = np.linalg.norm(q / r, axis=-1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def sd_capsule(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    pa, ba = p - a, b - a
    h = np.clip((pa @ ba) / (ba @ ba), 0, 1)[..., None]
    return np.linalg.norm(pa - ba * h, axis=-1) - (ra + (rb - ra) * h[..., 0])


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


A = np.array
# palma em concha (o centro fica um pouco abaixo da borda), dedos para a frente e para fora, polegar para fora
FINGERS = [  # base, ponta, raio base, raio ponta
    (A([28., 4., 22.]), A([32., 17., 60.]), 14.5, 13.0),
    (A([4., 5., 26.]), A([3., 19., 66.]), 15.0, 13.5),
    (A([-21., 4., 22.]), A([-29., 17., 58.]), 14.5, 13.0),
]
THUMB = (A([-40., 4., -4.]), A([-70., 22., 14.]), 14.0, 12.5)


def sdf(p):
    d = sd_ellipsoid(p, A([0., 0., 0.]), A([52., 20., 44.]))
    d = smax(d, -(np.linalg.norm(p - A([0., 32., 6.]), axis=-1) - 29.0), 6.0)  # concavidade da palma
    for a, b, ra, rb in FINGERS:
        d = smin(d, sd_capsule(p, a, b, ra, rb), 7.0)
    a, b, ra, rb = THUMB
    d = smin(d, sd_capsule(p, a, b, ra, rb), 6.0)
    cuff = sd_capsule(p, A([2., -4., -24.]), A([3., -8., -58.]), 27.0, 26.0)  # punho da luva, para trás
    return smin(d, cuff, 9.0)


def cam_basis():
    pr, yr = np.radians(PITCH), np.radians(YAW)
    fwd = A([np.sin(yr) * np.cos(pr), -np.sin(pr), -np.cos(yr) * np.cos(pr)])  # direção do raio
    right = norm(np.cross(fwd, A([0., 1., 0.])))
    up = np.cross(right, fwd)
    return fwd, right, up


def render():
    fwd, right, up = cam_basis()
    # limites da imagem: projeta pontos do modelo
    W, H = 200, 160  # em unidades do canvas, centrado no modelo
    cx, cy = -2.0, -6.0
    nx, ny = int(W * PX * SS), int(H * PX * SS)
    xs = (np.arange(nx) + 0.5) / (PX * SS) - W / 2 + cx
    ys = H / 2 - (np.arange(ny) + 0.5) / (PX * SS) + cy
    gx, gy = np.meshgrid(xs, ys)
    o = gx[..., None] * right + gy[..., None] * up - fwd * 200.0
    o = o.reshape(-1, 3)
    t = np.zeros(len(o))
    hit = np.zeros(len(o), bool)
    alive = np.ones(len(o), bool)
    for _ in range(140):
        idx = np.nonzero(alive)[0]
        if not len(idx):
            break
        d = sdf(o[idx] + fwd * t[idx, None])
        hit[idx[d < 0.02]] = True
        t[idx] += d * 0.9
        alive[idx[(d < 0.02) | (t[idx] > 420)]] = False
    P = o + fwd * t[:, None]
    e = 0.25
    N = np.zeros_like(P)
    hi = np.nonzero(hit)[0]
    for k in range(3):
        dv = np.zeros(3); dv[k] = e
        N[hi, k] = sdf(P[hi] + dv) - sdf(P[hi] - dv)
    N[hi] = norm(N[hi])
    V = -fwd
    col = np.zeros((len(o), 3))
    n = N[hi]; pp = P[hi]
    # oclusão ambiente pelo campo de distância
    ao = np.ones(len(hi))
    for i, h in enumerate([3., 7., 12., 18., 26.]):
        ao -= (h - sdf(pp + n * h)) / h * 0.17 / (i + 1) ** 0.3
    ao = np.clip(ao, 0.35, 1.0)
    # sombra suave da luz principal (dedos sobre a palma)
    Lk = norm(A([-0.45, 0.85, 0.35]))
    sh = np.ones(len(hi)); ts = np.full(len(hi), 1.5)
    for _ in range(48):
        d = sdf(pp + n * 0.6 + Lk * ts[:, None])
        sh = np.minimum(sh, np.clip(10.0 * d / ts, 0, 1))
        ts += np.clip(d, 0.8, 8.0)
    sh = 0.55 + 0.45 * sh
    def wrap(L, w=0.5):
        return np.clip((n @ L + w) / (1 + w), 0, 1)
    base = A([0.99, 0.975, 0.98])       # branco-lilás
    shade = A([0.82, 0.74, 0.89])         # sombra lavanda
    deep = A([0.70, 0.61, 0.86])
    dk = wrap(Lk) ** 1.3 * sh
    c = shade + (base - shade) * dk[:, None]
    c = deep + (c - deep) * ao[:, None] ** 0.8
    fill = wrap(norm(A([0.7, 0.25, 0.6])), 0.3)
    c += A([0.05, 0.035, 0.06]) * fill[:, None]
    fr = np.clip(1 - n @ V, 0, 1) ** 2.4
    rim_c = np.clip(n @ norm(A([0.55, -0.75, 0.2])), 0, 1)       # ciano embaixo/à direita
    rim_v = np.clip(n @ norm(A([-0.95, -0.15, 0.1])), 0, 1)      # violeta na lateral esquerda
    c += (A([0.45, 0.80, 1.0]) - c) * (0.55 * fr * rim_c)[:, None]
    c += (A([0.70, 0.52, 1.0]) - c) * (0.45 * fr * rim_v)[:, None]
    hv = norm(Lk + V)
    spec = np.clip(n @ hv, 0, 1) ** 40 * 0.08 * sh
    c += spec[:, None]
    col[hi] = np.clip(c, 0, 1)
    img = np.concatenate([col, hit[:, None].astype(float)], 1).reshape(ny, nx, 4)
    # reduz a superamostragem (média com alfa pré-multiplicado)
    img = img.reshape(ny // SS, SS, nx // SS, SS, 4).mean((1, 3))
    rgb = img[..., :3] / np.maximum(img[..., 3:], 1e-6)
    out = np.concatenate([rgb, img[..., 3:]], -1)
    # pivô: centro do punho da luva, onde encaixa a manga
    wp = A([3., -4., -40.])
    rel = wp - (-fwd * 0)
    px_ = ((rel @ right) - (-W / 2 + cx)) * PX
    py_ = ((H / 2 + cy) - (rel @ up)) * PX
    return (np.clip(out, 0, 1) * 255).astype(np.uint8), (px_, py_), (W, H)


def main():
    img, (ax, ay), (W, H) = render()
    im = Image.fromarray(img, 'RGBA')
    bb = im.getbbox()
    im = im.crop(bb)
    ax -= bb[0]; ay -= bb[1]
    prev = None
    if '--preview' in sys.argv:
        prev = sys.argv[sys.argv.index('--preview') + 1]
        bg = Image.new('RGBA', im.size, (238, 234, 248, 255)); bg.alpha_composite(im)
        bg.resize((im.width * 2, im.height * 2), Image.LANCZOS).convert('RGB').save(prev)
    im.save(os.path.join(RIG, 'palm_up.webp'), lossless=True)
    rig = json.load(open(os.path.join(RIG, 'rig.json'), encoding='utf-8'))
    wr = rig['joints']['wrist_r']
    w, h = im.width / PX, im.height / PX
    piv = [round(wr[0], 1), round(wr[1], 1)]
    rig['parts']['palm_up'] = {'src': 'palm_up.webp', 'x': round(wr[0] - ax / PX, 1), 'y': round(wr[1] - ay / PX, 1),
                               'w': round(w, 1), 'h': round(h, 1), 'pivot': piv}
    json.dump(rig, open(os.path.join(RIG, 'rig.json'), 'w', encoding='utf-8'), indent=1)
    with open(os.path.join(RIG, 'rig-data.js'), 'w', encoding='utf-8') as f:
        f.write('window.AURUDO_RIG = ' + json.dumps(rig) + ';\n')
    print('palm_up', im.size, rig['parts']['palm_up'])


if __name__ == '__main__':
    main()
