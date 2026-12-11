"""Expressões faciais do Aurudo (fase 7) a partir dos traços do rosto original.

Nada é desenhado do zero: o olho esquerdo e a boca são os próprios traços emissivos do quadro de referência (pose
neutra A decodificada pelo VAE, fundo escuro), recortados com o brilho em volta. O olho direito é o esquerdo
espelhado, na posição do direito: a arte é simétrica e o direito encosta no reflexo azul da borda do visor, onde
não dá para recortá-lo limpo. Cada componente é transformado (escala, giro, deslocamento) por expressão.

Saída: uma camada RGBA de rosto por expressão, nas coordenadas do quadro de referência, que `face_lock.py
--ref refs/rosto_base_640.png --face <expressao>.png` reprojeta no visor de cada quadro de um clipe existente.

Uso: python expressions.py <saida_dir>   (gera <expressao>.png e expressoes.png, comparativo ampliado)
"""
import os
import sys

import cv2
import numpy as np

from face_lock import clean, features, visor

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, 'refs', 'rosto_base_640.png')

# por componente: (escala x, escala y, giro em graus, dx, dy) em px do quadro 640; olho_e/olho_d = esquerda/direita
# de quem olha. 'anel': o traço vira um anel com a cor e a espessura do traço (olho redondo, boca em "o").
EXPR = {
    'feliz': {},
    'empolgado': {'olho_e': (1.12, 1.2, 0, -2, -4), 'olho_d': (1.12, 1.2, 0, 2, -4), 'boca': (1.25, 1.7, 0, 0, 2)},
    # fase 8: compreensivo e pensativo se diferenciam do feliz pela inclinação e pela assimetria, que ainda se
    # leem a 96–140 dp; a curva do sorriso fica mais rasa
    'compreensivo': {'olho_e': (0.92, 0.6, 18, 2, 4), 'olho_d': (0.92, 0.6, -18, -2, 4), 'boca': (0.85, 0.5, 0, 0, 2)},
    'pensativo': {'olho_e': (0.95, 0.28, -6, 12, -4), 'olho_d': (0.9, 0.75, 10, 12, -9), 'boca': (0.62, 0.35, -14, 16, 4)},
    'confiante': {'olho_e': (1.0, 0.5, 4, 0, 3), 'olho_d': (1.0, 0.5, -4, 0, 3), 'boca': (0.9, 0.8, -9, 4, 0)},
    'surpreso': {'olho_e': (0.46, 0.5, 0, 0, -2, 'anel'), 'olho_d': (0.46, 0.5, 0, 0, -2, 'anel'),
                 'boca': (0.2, 0.45, 0, 0, 4, 'anel')},
    'piscando': {'olho_d': (0.95, 0.22, 0, 0, 3)},
}


def parts(fr, m):
    """Camadas RGBA (float) de olho esquerdo, olho direito (espelho do esquerdo) e boca, e seus centros."""
    f = features(fr, m).astype(np.uint8)
    n, lab, st, cen = cv2.connectedComponentsWithStats(cv2.dilate(f, np.ones((9, 9), np.uint8)))
    lab = np.where(f > 0, lab, 0)
    big = sorted(range(1, n), key=lambda i: -st[i][4])[:3]
    assert len(big) == 3, 'esperava dois olhos e uma boca'
    mouth = max(big, key=lambda i: cen[i][1])
    le, re_ = sorted((i for i in big if i != mouth), key=lambda i: cen[i][0])
    rgb = fr.astype(np.float32)
    h, w = f.shape

    def layer(i):  # mesmo alfa que o face_lock usa para o rosto de referência
        a = cv2.GaussianBlur(cv2.dilate((lab == i).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32),
                             (9, 9), 0)
        ys, xs = np.nonzero(lab == i)
        return np.dstack([rgb, a]), np.array([xs.mean(), ys.mean()])

    L, cl = layer(le)
    B, cb = layer(mouth)
    _, cr = layer(re_)
    # espelho horizontal em volta do centro do olho esquerdo, levado ao centro do direito
    Mr = np.float32([[-1, 0, cl[0] + cr[0]], [0, 1, cr[1] - cl[1]]])
    R = cv2.warpAffine(L, Mr, (w, h))
    return {'olho_e': (L, cl), 'olho_d': (R, cr), 'boca': (B, cb)}


def build(fr, spec):
    """Camada RGBA do rosto (float, alfa 0..1) para uma expressão."""
    m, _ = visor(fr)
    h, w = m.shape
    out = np.zeros((h, w, 4), np.float32)
    for k, (lay, (cx, cy)) in parts(fr, m).items():
        sx, sy, rot, dx, dy, *flag = spec.get(k, (1, 1, 0, 0, 0))
        if flag:  # anel no tamanho do traço transformado, com a cor e a espessura do miolo do traço
            core = lay[..., 3] > 0.9
            ys, xs = np.nonzero(core)
            thick = max(2, int(round(cv2.distanceTransform(core.astype(np.uint8), cv2.DIST_L2, 5).max())))
            col = np.median(lay[..., :3][core & (lay[..., :3].max(2) > 150)], axis=0)
            ring = np.zeros((h, w), np.float32)
            ax = int((xs.max() - xs.min()) * sx / 2)
            cv2.ellipse(ring, (int(cx + dx), int(cy + dy)), (ax, int(ax * sy / sx * 1.1)), 0, 0, 360, 1.0, thick,
                        cv2.LINE_AA)
            # fase 8: anel nítido (sem a dilatação extra) + brilho suave por fora, como os traços originais
            a = np.maximum(ring, cv2.GaussianBlur(ring, (0, 0), 3) * 0.6)
            moved = np.dstack([np.broadcast_to(col, (h, w, 3)), a]).astype(np.float32)
        else:
            M = cv2.getRotationMatrix2D((cx, cy), rot, 1.0) @ np.array([[sx, 0, cx * (1 - sx)],
                                                                         [0, sy, cy * (1 - sy)], [0, 0, 1]])
            M[:, 2] += (dx, dy)
            moved = cv2.warpAffine(lay, M, (w, h))
        a = moved[..., 3:]
        out[..., :3] = out[..., :3] * (1 - a) + moved[..., :3] * a
        out[..., 3:] = np.maximum(out[..., 3:], a)
    return out


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    # 2º argumento opcional: outro quadro-base (ex.: o farm, cuja arte tem o rosto em outra escala)
    fr = cv2.cvtColor(cv2.imread(sys.argv[2] if len(sys.argv) > 2 else BASE), cv2.COLOR_BGR2RGB)
    m, p = visor(fr)
    base, _ = clean(fr, m)  # o mesmo visor limpo que o face_lock usa nos clipes
    tiles = []
    for name, spec in EXPR.items():
        lay = build(fr, spec)
        rgba = np.dstack([lay[..., :3], lay[..., 3] * 255]).clip(0, 255).astype(np.uint8)
        cv2.imwrite(os.path.join(out, f'{name}.png'), cv2.cvtColor(rgba, cv2.COLOR_RGBA2BGRA))
        im = (base * (1 - lay[..., 3:]) + lay[..., :3] * lay[..., 3:]).clip(0, 255).astype(np.uint8)
        cx, cy = int(p[0]), int(p[1])
        crop = cv2.resize(im[cy - 110:cy + 110, cx - 160:cx + 160], (480, 330))
        cv2.putText(crop, name, (12, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (240, 240, 240), 2)
        tiles.append(crop)
    tiles.append(np.zeros_like(tiles[0]))
    grid = np.vstack([np.hstack(tiles[i:i + 4]) for i in (0, 4)])
    cv2.imwrite(os.path.join(out, 'expressoes.png'), cv2.cvtColor(grid, cv2.COLOR_RGB2BGR))
    print(len(EXPR), 'expressões')


if __name__ == '__main__':
    main()
