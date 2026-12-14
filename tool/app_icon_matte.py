import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def matte(src, lo=125, hi=165, hole=9000):
    """Recorta o A do fundo escuro: devolve RGBA (A, anel e brilho), cortado no conteúdo."""
    a = np.array(Image.open(src).convert('RGB')).astype(float)
    white = a.min(axis=2) >= 235
    lab, _ = ndi.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    inside = ndi.binary_erosion(ndi.binary_fill_holes(~np.isin(lab, list(edge))), iterations=12)
    w = (inside & (a.max(axis=2) < 75)).astype(float)
    bg = np.stack([ndi.gaussian_filter(a[..., c] * w, 60) / np.maximum(ndi.gaussian_filter(w, 60), 1e-3) for c in range(3)], -1)
    # o A é bem mais claro que o fundo/halo escuro: o canal máximo separa limpo, inclusive a perna esquerda
    al = np.clip((a.max(axis=2) - lo) / (hi - lo), 0, 1); al = al * al * (3 - 2 * al); al[~inside] = 0
    m = al > 0.5
    l2, n = ndi.label(m); sizes = ndi.sum(m, l2, range(1, n + 1))
    keep = np.isin(l2, [i + 1 for i, s in enumerate(sizes) if s > 2000])
    hl, hn = ndi.label(~keep); hs = ndi.sum(~keep, hl, range(1, hn + 1))
    small = np.isin(hl, [i + 1 for i, s in enumerate(hs) if s < hole])
    keep |= small
    al = np.where(small, 1.0, al) * ndi.binary_dilation(keep, iterations=2)
    al = np.clip(ndi.gaussian_filter(al, 1.6) * 1.15, 0, 1)  # suaviza o serrilhado
    col = np.clip((a - (1 - al[..., None]) * bg) / np.maximum(al, 1e-3)[..., None], 0, 255)
    im = Image.fromarray(np.dstack([col, al * 255]).astype('uint8'), 'RGBA')
    ys, xs = np.nonzero(al > 0.05)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
