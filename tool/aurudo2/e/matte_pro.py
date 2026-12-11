"""Alfa profissional para os vídeos do E2 (fase 6).

1. Corpo: máscara suave do BiRefNet (MIT, ONNX: só pesos, sem código remoto), quadro a quadro.
2. Tremor: mediana temporal de 3 quadros na máscara (o personagem se move pouco entre quadros a 24 fps).
3. Brilho: o vídeo é gerado sobre fundo escuro conhecido; numa faixa fora da máscara, o que é mais claro e
   colorido que o fundo vira alfa emissivo (anel, halo, estrela), sem bolsões escuros.
4. Cor: despremultiplicada contra o fundo, para não deixar contorno escuro nem branco em fundo claro.

Uso: python matte_pro.py <video.npy> <pasta_saida> [--end 77] [--cpu]
Modelo: C:/Users/lucas/tools/i2v/models/BiRefNet-general-epoch_244.onnx
  sha256 58f621f00f5d756097615970a88a791584600dcf7c45b18a0a6267535a1ebd3c
"""
import os
import sys

import cv2
import numpy as np

ONNX = 'C:/Users/lucas/tools/i2v/models/BiRefNet-general-epoch_244.onnx'
MEAN = np.array([0.485, 0.456, 0.406], np.float32)
STD = np.array([0.229, 0.224, 0.225], np.float32)


def session(cpu=False):
    import onnxruntime as ort
    if not cpu and hasattr(ort, 'preload_dlls'):
        ort.preload_dlls()  # usa as DLLs CUDA/cuDNN do torch instalado no mesmo venv
    prov = ['CPUExecutionProvider'] if cpu else ['CUDAExecutionProvider', 'CPUExecutionProvider']
    return ort.InferenceSession(ONNX, providers=prov)


def body_mask(sess, rgb):
    x = cv2.resize(rgb, (1024, 1024), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    x = ((x - MEAN) / STD).transpose(2, 0, 1)[None]
    y = sess.run(None, {sess.get_inputs()[0].name: x})[0][0, 0]
    y = 1 / (1 + np.exp(-y))
    return cv2.resize(y, rgb.shape[1::-1], interpolation=cv2.INTER_CUBIC).clip(0, 1)


def compose(rgb, m, bg, band=22, k=90.0):
    f = rgb.astype(np.float32)
    # a rede às vezes inclui "sombras" da cor do fundo; o que tem a cor do fundo e se liga à borda é ar
    nb = (np.abs(f - bg).max(2) < 14).astype(np.uint8)
    _, lab = cv2.connectedComponents(nb)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    # o visor cortado pela borda do quadro (entrada) também toca a borda: só vira ar onde a rede não tem certeza
    outside = np.isin(lab, edge[edge > 0]) & (m < 0.9)
    # bolsões fechados (entre anel e capacete): cor do fundo + rede em dúvida = ar; o visor tem m≈1 e fica
    outside = (outside | ((np.abs(f - bg).max(2) < 10) & (m < 0.9))).astype(np.float32)
    m = m * (1 - cv2.blur(outside, (3, 3)))
    # quanto o pixel é MAIS CLARO que o fundo: recupera brilho e dedos que a rede perde em quadros com borrão;
    # o que é mais escuro que o fundo (sombras e manchas do modelo) não ganha alfa, senão vira cinza no fundo claro
    dist = (f - bg).max(2)
    near = cv2.dilate((m > 0.5).astype(np.uint8), np.ones((2 * band + 1,) * 2, np.uint8)).astype(bool)
    glow = np.where(near & (dist > 16), np.clip((dist - 16) / k, 0, 1), 0).astype(np.float32)
    a = m + (1 - m) * glow
    a = np.where(a < 0.02, 0, a)
    rgb_out = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], 1e-3)
    return np.concatenate([rgb_out.clip(0, 255), a[..., None] * 255], 2).astype(np.uint8)


def main():
    src, out = sys.argv[1], sys.argv[2]
    end = int(sys.argv[sys.argv.index('--end') + 1]) if '--end' in sys.argv else None
    v = np.load(src)[:end]
    bg = np.median(np.concatenate([v[0, :6].reshape(-1, 3), v[0, -6:].reshape(-1, 3)]), 0).astype(np.float32)
    sess = session('--cpu' in sys.argv)
    masks = [body_mask(sess, fr) for fr in v]
    os.makedirs(out, exist_ok=True)
    for i, fr in enumerate(v):
        m = np.median(np.stack(masks[max(i - 1, 0):i + 2]), 0) if len(masks) > 2 else masks[i]
        cv2.imwrite(os.path.join(out, f'{i:04d}.png'), cv2.cvtColor(compose(fr, m, bg), cv2.COLOR_RGBA2BGRA))
    print(f'{len(v)} quadros, fundo {bg.round()}')


if __name__ == '__main__':
    t = np.full((30, 30, 3), 18, np.uint8)
    t[10:20, 10:20] = 250
    mm = np.zeros((30, 30), np.float32)
    mm[10:20, 10:20] = 1
    r = compose(t, mm, np.array([18, 18, 18], np.float32))
    assert r[15, 15, 3] == 255 and r[2, 2, 3] == 0 and abs(int(r[15, 15, 0]) - 250) <= 1
    main()
