"""Triagem automática das gerações do E2 (fase 6). NÃO aprova nada: só descarta defeitos objetivos e ordena
os candidatos para a revisão visual, que continua obrigatória.

Métricas por clipe (vídeo bruto sobre fundo escuro, quadros 0..end-1):
- salto:   maior pico isolado: passo / mediana dos 6 passos vizinhos (corte, troca de pose, anel virando fita)
- visor:   fração de quadros com o visor achado e de área parecida com a do quadro 0 (capacete íntegro)
- olhos:   fração de quadros em que os traços do rosto têm ao menos 40 % do brilho do quadro 0 (olhos sumindo)
- escala:  maior variação da área da silhueta (enquadramento/zoom mudando)
- cor:     maior distância da cor média do personagem em relação ao quadro 0 (deriva de cor)
- emenda:  diferença último->primeiro / mediana (loop)
- movimento: diferença média para o quadro 0 (clipe parado demais ou agitado demais)

Uso: python score_clips.py <pasta_com_npy> [--end 77] > ranking.tsv
"""
import glob
import os
import sys

import numpy as np

import face_lock as F


def score(path, end):
    v = np.load(path)[:end].astype(np.int16)
    bg = np.median(np.concatenate([v[0, :6].reshape(-1, 3), v[0, -6:].reshape(-1, 3)]), 0)
    d = np.array([np.abs(v[i + 1] - v[i]).mean() for i in range(len(v) - 1)])
    med = np.median(d) + 1e-6
    # corte = pico isolado: compara cada passo com a mediana dos vizinhos (movimento rápido contínuo não conta)
    spike = max(d[i] / (np.median(np.r_[d[max(i - 3, 0):i], d[i + 1:i + 4]]) + 1e-6) for i in range(len(d)))
    fg = np.abs(v - bg).max(3) > 30
    area = fg.reshape(len(v), -1).sum(1).astype(float)
    col = np.array([v[i][fg[i]].mean(0) for i in range(len(v))])
    entrada = os.path.basename(path).startswith('entrada')
    ref = v[-1] if entrada else v[0]  # a entrada começa sem personagem: referência é a pose final
    m0, p0 = F.visor(ref.astype(np.uint8))
    f0 = F.features(ref.astype(np.uint8), m0).sum() if m0 is not None else 1
    vis_ok = eyes_ok = 0
    for fr in v.astype(np.uint8):
        m, p = F.visor(fr)
        if m is None or p0 is None:
            continue
        if 0.6 < m.sum() / m0.sum() < 1.5:
            vis_ok += 1
        if F.features(fr, m).sum() >= 0.4 * f0:
            eyes_ok += 1
    n = len(v)
    if entrada:  # só conta os quadros com o personagem inteiro em cena (último terço)
        n = len(v) // 3
        vis_ok = min(vis_ok, n)
        eyes_ok = min(eyes_ok, n)
        area[:] = area[-1]
        col[:] = col[-1]
    return dict(clipe=os.path.basename(path)[:-4], salto=spike, visor=vis_ok / n, olhos=eyes_ok / n,
                escala=np.abs(area / area[0] - 1).max(), cor=np.linalg.norm(col - col[0], axis=1).max(),
                emenda=np.abs(v[-1] - v[0]).mean() / med, movimento=np.abs(v - v[0]).mean())


def main():
    folder = sys.argv[1]
    end = int(sys.argv[sys.argv.index('--end') + 1]) if '--end' in sys.argv else 77
    rows = [score(p, end) for p in sorted(glob.glob(os.path.join(folder, '*.npy')))]
    for r in rows:  # reprovação objetiva; o resto vai para a revisão visual ordenado
        r['ok'] = r['salto'] < 5 and r['visor'] > 0.9 and r['escala'] < 0.35 and r['cor'] < 18 and (
            r['emenda'] < 4 or r['clipe'].startswith(('entrada', 'neutro')))  # esses não são loop
        r['nota'] = r['ok'] * (2 * r['olhos'] + r['visor'] - r['escala'] - r['cor'] / 100)
    rows.sort(key=lambda r: (r['clipe'].split('-')[0], -r['nota']))
    keys = list(rows[0])
    print('\t'.join(keys))
    for r in rows:
        print('\t'.join(f'{r[k]:.3f}' if isinstance(r[k], float) else str(r[k]) for k in keys))


if __name__ == '__main__':
    main()
