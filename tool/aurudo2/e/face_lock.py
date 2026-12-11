"""Proteção facial do E2 (fase 6): o vídeo gerado cuida do corpo, o rosto vem do original.

Por quadro:
1. Visor: maior região escura fechada (não liga à borda) na metade de cima; elipse ajustada (centro, eixos, ângulo),
   suavizada no tempo.
2. Remove olhos e boca gerados (pixels roxos emissivos dentro do visor) por inpainting: o visor é um gradiente escuro.
3. Rosto de referência = emissão do quadro 0 (âncora = arte original) menos o visor limpo do quadro 0.
   É mapeado da elipse de referência para a elipse atual (afim) com giro de cabeça modelado como esfera:
   intensidade do giro pela compressão do visor (largura/altura), sentido pelo deslocamento dos traços gerados.
4. Soma aditiva (os traços são luz) recortada pelo visor atual. Piscada procedural só nos olhos.

Uso: python face_lock.py <entrada.npy> <saida.npy> [--blink 1.2,2.9] [--fps 24] [--debug pasta]
"""
import argparse
import os

import cv2
import numpy as np


def visor(fr):
    dark = (fr.max(2) < 70).astype(np.uint8)
    n, lab, st, cen = cv2.connectedComponentsWithStats(dark)
    h, w = dark.shape
    best, area = 0, 0
    for i in range(1, n):
        x, y, bw, bh, a = st[i]
        if x == 0 or y == 0 or x + bw >= w or y + bh >= h or cen[i][1] > h * 0.55:
            continue
        if a > area:
            best, area = i, a
    if not best or area < 500:  # sem visor plausível (personagem fora do quadro)
        return None, None
    cs, _ = cv2.findContours((lab == best).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = cv2.convexHull(max(cs, key=cv2.contourArea))  # visor é convexo; o casco fecha entalhes de olhos e reflexos
    m = np.zeros((h, w), np.uint8)
    cv2.drawContours(m, [c], -1, 1, -1)
    c = _complete(fr, m, c)
    m[:] = 0
    cv2.drawContours(m, [c], -1, 1, -1)
    (cx, cy), (ax, ay), ang = cv2.fitEllipse(c)
    if ang > 135:  # fitEllipse devolve ângulo em [0,180) e eixos em qualquer ordem; normaliza para perto de 0
        ang -= 180
    elif ang > 45:
        ax, ay, ang = ay, ax, ang - 90
    return m.astype(bool), np.array([cx, cy, ax, ay, ang], np.float64)


def _complete(fr, m, c):
    """O lado direito do visor tem o reflexo azul, claro demais para "escuro": o casco sai cortado e corta o olho
    direito. Completa espelhando o visor em torno da boca (o rosto é simétrico), só sobre pixels que não são a
    casca branca do capacete."""
    ys, xs = np.nonzero(m)
    f = features(fr, m.astype(bool))
    fy, fx = np.nonzero(f & (np.arange(m.shape[0])[:, None] > ys.min() + 0.55 * (ys.max() - ys.min())))
    if len(fx) < 15:
        return c
    mx = fx.mean()
    cols = np.clip(np.round(2 * mx - np.arange(m.shape[1])).astype(int), 0, m.shape[1] - 1)
    ext = m[:, cols].astype(bool) & (fr.min(2) < 170)
    cs, _ = cv2.findContours((m.astype(bool) | ext).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    return cv2.convexHull(max(cs, key=cv2.contourArea))


def features(fr, m):
    # tudo que brilha no miolo do visor (olhos, boca, pontos gerados); o reflexo especular fica na borda
    f = fr.astype(np.float32)
    inner = cv2.erode(m.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool)
    # traços são roxo/branco (R alto); o reflexo da borda do visor é azul/ciano (R baixo) e fica
    return inner & (f.max(2) > 75) & (f[..., 0] > 0.6 * f[..., 2])


def strokes(fr, m):
    """features + a ponta azulada dos traços: o filtro de cor a deixa de fora e o visor rastreado sai cortado à
    direita (o reflexo azul não conta como escuro), então sobrava um pedaço do olho gerado."""
    f = features(fr, m)
    zone = cv2.dilate(m.astype(np.uint8), np.ones((31, 31), np.uint8)).astype(bool)
    # traços são roxo/branco (R alto); o reflexo da borda é azul/ciano (R baixo) e não pode ligar o olho à casca
    bright = ((fr[..., 0] > 110) & zone).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(bright)
    # a casca branca do capacete é grande e encosta na borda da zona; olho/boca gerados são manchas fechadas
    edge = np.unique(lab[zone & ~cv2.erode(zone.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)])
    ok = np.zeros(n, bool)
    ok[1:] = st[1:, 4] < 0.08 * m.sum()
    ok[edge] = False
    near = cv2.dilate(f.astype(np.uint8), np.ones((15, 15), np.uint8)).astype(bool)
    touch = np.unique(lab[near & (lab > 0)])
    keep = np.zeros(n, bool)
    keep[touch] = True
    tip = (ok & keep)[lab]
    return f | tip


CLEAN_GROW = 9  # --grow: arte com brilho mais largo em volta dos traços (farm) pede mais


def clean(fr, m):
    feat = cv2.dilate(strokes(fr, m).astype(np.uint8), np.ones((CLEAN_GROW, CLEAN_GROW), np.uint8))
    return cv2.inpaint(fr, feat, 7, cv2.INPAINT_TELEA), feat.astype(bool)


def smooth(p, k=5):
    out = p.copy()
    for j in range(p.shape[1]):
        q = np.pad(p[:, j], k // 2, mode='edge')
        out[:, j] = np.convolve(q, np.ones(k) / k, 'valid')
    return out


def blink_amount(t, times, dur=0.16):
    s = 0.0
    for t0 in times:
        x = (t - t0) / dur
        if 0 <= x <= 1:
            s = max(s, np.sin(np.pi * x))
    return s


def warp_face(emis, eyes, ref, cur, yaw, blink):
    """emis: rosto de referência (float RGB); ref/cur: elipses; yaw em rad (+ = olha para a direita da tela)."""
    h, w = emis.shape[:2]
    if blink > 0:  # piscada: achata os olhos verticalmente em torno do próprio centro
        n, lab, st, cen = cv2.connectedComponentsWithStats(eyes.astype(np.uint8))
        sq = emis.copy()
        sq[eyes] = 0
        for i in range(1, n):
            if st[i][4] < 30:
                continue
            cx, cy = cen[i]
            Ms = np.float32([[1, 0, 0], [0, 1 - 0.75 * blink, cy * 0.75 * blink]])
            part = np.where((lab == i)[..., None], emis, 0).astype(np.float32)
            sq += cv2.warpAffine(part, Ms, (w, h))
        emis = sq
    # coordenadas do visor atual -> visor de referência (mapa inverso), com esfera para o giro
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy, ax, ay, ang = cur
    a = np.deg2rad(ang)
    dx, dy = xx - cx, yy - cy
    u = (dx * np.cos(a) + dy * np.sin(a)) / (ax / 2)
    v = (-dx * np.sin(a) + dy * np.cos(a)) / (ay / 2)
    # na esfera: ponto visto em u veio do ângulo asin(u) - yaw no rosto de referência (frontal)
    th = np.arcsin(np.clip(u, -0.999, 0.999)) - yaw
    u0 = np.sin(np.clip(th, -1.5, 1.5)) / max(np.cos(yaw), 0.35)  # reescala: o visor atual já está comprimido
    rcx, rcy, rax, ray, rang = ref
    ra = np.deg2rad(rang)
    px, py = u0 * rax / 2, v * ray / 2
    mx = (rcx + px * np.cos(ra) - py * np.sin(ra)).astype(np.float32)
    my = (rcy + px * np.sin(ra) + py * np.cos(ra)).astype(np.float32)
    out = cv2.remap(emis, mx, my, cv2.INTER_LINEAR, borderValue=0)
    out[..., 3] *= np.cos(np.clip(th, -1.5, 1.5)).clip(0.6, 1) ** 0.5  # traços na lateral do visor esmaecem
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--blink', default='')
    ap.add_argument('--fps', type=float, default=24)
    ap.add_argument('--debug')
    ap.add_argument('--grow', type=int, default=9, help='dilatação (px) da limpeza dos traços antigos')
    ap.add_argument('--face', help='expressões (camadas RGBA de expressions.py, nas coordenadas de --ref) com o '
                                   'instante em que entram: feliz.png@0,confiante.png@2.1 (troca em 0,2 s)')
    ap.add_argument('--ref', help="'ultimo' (último quadro bom da geração) ou PNG de um quadro decodificado pelo VAE na mesma pose/enquadramento, quando o 1º quadro não mostra o rosto (entrada)")
    a = ap.parse_args()
    global CLEAN_GROW
    CLEAN_GROW = a.grow
    v = np.load(a.src)
    if a.ref:  # entra como quadro 0 só para servir de referência e sai no fim
        # o último quadro passou pelo mesmo VAE que os demais; a arte limpa rastreia o visor diferente (olhos o partem)
        r = v[min(len(v), 81) - 5] if a.ref == 'ultimo' else cv2.cvtColor(cv2.imread(a.ref), cv2.COLOR_BGR2RGB)
        v = np.concatenate([r[None], v])
    times = [float(x) for x in a.blink.split(',') if x]
    vis = [visor(fr) for fr in v]
    # visor muito menor que o de referência = cabeça cortada pela borda do quadro (entrada): não mexe no rosto
    a0 = vis[0][1][2] * vis[0][1][3] if vis[0][1] is not None else 0
    vis = [(m, p) if p is None or p[2] * p[3] > 0.45 * a0 else (None, None) for m, p in vis]
    ok = [p is not None for _, p in vis]
    assert ok[0], 'visor não encontrado no quadro de referência'
    P = np.array([p if p is not None else vis[0][1] for _, p in vis])
    # sentido do giro: deslocamento horizontal dos traços gerados em relação ao centro do visor
    off = np.zeros(len(v))
    for i, (fr, (m, p)) in enumerate(zip(v, vis)):
        if m is None:
            continue
        ys, xs = np.nonzero(features(fr, m))
        if len(xs) > 20:
            off[i] = (xs.mean() - p[0]) / (p[2] / 2)
    ratio = (P[:, 2] / P[:, 3]) / (P[0, 2] / P[0, 3])
    # 0.45: a frente do visor é mais plana que uma esfera; giro esférico pleno desloca os traços demais
    yaw = 0.45 * np.arccos(np.clip(ratio, 0.3, 1.0)) * np.sign(off - off[0] + 1e-6)
    yaw = np.where(np.abs(off - off[0]) < 0.05, yaw * np.abs(off - off[0]) / 0.05, yaw)
    P0 = P[0].copy()
    P = smooth(P)
    yaw = smooth(yaw[:, None], 7)[:, 0]
    if a.ref:  # o quadro de referência foi anexado: não pode ser suavizado com o começo do clipe
        P[0], yaw[0] = P0, 0
    ref = P[0]
    # o visor gira de contorno na vista 3/4 sem a cabeça rolar tanto: amortece o ângulo
    P[:, 4] = P[0, 4] + 0.35 * (P[:, 4] - P[0, 4])
    # rosto de referência em RGBA: cor original do quadro 0 e alfa suave nos traços (olhos, boca e brilho em volta)
    f0 = features(v[0], vis[0][0])
    alpha = cv2.GaussianBlur(cv2.dilate(f0.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32), (9, 9), 0)
    emis = np.dstack([v[0].astype(np.float32), alpha * vis[0][0]])
    eyes = f0
    eyes = cv2.dilate(eyes.astype(np.uint8), np.ones((15, 15), np.uint8)).astype(bool) & (np.arange(v.shape[1])[:, None] < ref[1] + 0.12 * ref[3])
    faces = [(0.0, emis, eyes)]
    if a.face:
        # a camada já traz o olho direito inteiro: recorta pelo visor dilatado, não pelo visor rastreado (cortado)
        vm = cv2.dilate(vis[0][0].astype(np.uint8), np.ones((13, 13), np.uint8)).astype(np.float32)
        faces = []
        for item in a.face.split(','):
            path, t0 = item.rsplit('@', 1)
            fl = cv2.cvtColor(cv2.imread(path, cv2.IMREAD_UNCHANGED), cv2.COLOR_BGRA2RGBA).astype(np.float32)
            fe = cv2.dilate((fl[..., 3] > 80).astype(np.uint8), np.ones((15, 15), np.uint8)).astype(bool)
            fe &= np.arange(v.shape[1])[:, None] < ref[1] + 0.12 * ref[3]
            faces.append((float(t0), np.dstack([fl[..., :3], fl[..., 3] / 255 * vm]), fe))
        faces.sort(key=lambda x: x[0])
    out = v.copy()
    for i, fr in enumerate(v):
        m, _ = vis[i]
        if m is None:
            continue
        cf, _ch = clean(fr, m)
        _ch = _ch.astype(np.uint8)
        t = (i - (1 if a.ref else 0)) / a.fps
        b = blink_amount(t, times)
        k = max(j for j, f in enumerate(faces) if f[0] <= t or j == 0)
        face = warp_face(faces[k][1], faces[k][2], ref, P[i], yaw[i], b)
        w = min(1.0, (t - faces[k][0]) / 0.2) if k > 0 else 1.0
        if w < 1:  # troca de expressão: mistura curta com a anterior
            face = w * face + (1 - w) * warp_face(faces[k - 1][1], faces[k - 1][2], ref, P[i], yaw[i], b)
        # o reflexo azul na borda do visor fica fora da região escura: o rosto pode passar um pouco por cima dele
        mv = cv2.dilate(m.astype(np.uint8), np.ones((13, 13), np.uint8))
        if a.face:  # a limpeza agora alcança a ponta do olho direito: a área trocada precisa cobri-la
            mv = np.maximum(mv, cv2.dilate(_ch, np.ones((3, 3), np.uint8)))
        inner = cv2.GaussianBlur(mv.astype(np.float32), (9, 9), 0)
        al = (face[..., 3] * inner)[..., None]
        res = cf.astype(np.float32) * (1 - al) + face[..., :3] * al
        # fora do visor nada muda; dentro, troca o rosto gerado pelo rosto do original
        out[i] = np.where(mv[..., None] > 0, res, fr.astype(np.float32)).clip(0, 255).astype(np.uint8)
    np.save(a.out, out[1:] if a.ref else out)
    for i in range(0, len(v), 6):
        print(i, P[i].round(1), round(float(off[i]), 2), round(float(np.degrees(yaw[i])), 1))
    print(f'{len(v)} quadros; visor perdido em {ok.count(False)}; giro máx {np.degrees(np.abs(yaw).max()):.0f}°')
    if a.debug:
        os.makedirs(a.debug, exist_ok=True)
        for i in range(0, len(v), 6):
            x0, y0 = int(P[i, 0] - P[i, 2]), int(P[i, 1] - P[i, 3])
            crop = lambda im: im[max(y0, 0):y0 + int(2 * P[i, 3]), max(x0, 0):x0 + int(2 * P[i, 2])]
            cv2.imwrite(f'{a.debug}/{i:03d}.png', cv2.cvtColor(np.hstack([crop(v[i]), crop(out[i])]), cv2.COLOR_RGB2BGR))


if __name__ == '__main__':
    assert blink_amount(1.08, [1.0]) > 0.9 and blink_amount(0.5, [1.0]) == 0
    main()
