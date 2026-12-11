"""Reconstrução image-to-3D do Aurudo com TripoSR (MIT), local na GPU.

Uso (no venv do TripoSR): python -I img23d_triposr.py <repo TripoSR> <imagem RGBA> <saida.glb> [resolucao_mc]
Não usa rembg (a arte já tem alfa) nem altera o repositório: o torchmcubes é trocado por PyMCubes.
"""
import sys
import time
import types

import mcubes
import numpy as np
import torch
from PIL import Image

repo, src, out = sys.argv[1:4]
res = int(sys.argv[4]) if len(sys.argv) > 4 else 256
sys.path.insert(0, repo)


def _mc(vol, iso):
    v, f = mcubes.marching_cubes(vol.cpu().numpy(), iso)
    return torch.from_numpy(np.ascontiguousarray(v[:, ::-1])).float(), torch.from_numpy(f.astype(np.int64))


sys.modules['torchmcubes'] = types.SimpleNamespace(marching_cubes=_mc)
from tsr.system import TSR  # noqa: E402

t0 = time.time()
model = TSR.from_pretrained('stabilityai/TripoSR', config_name='config.yaml', weight_name='model.ckpt')
model.renderer.set_chunk_size(8192)
model.to('cuda')

# fundo cinza 50% e personagem ocupando 85% do quadro, como o pré-processamento oficial
im = Image.open(src).convert('RGBA')
im = im.crop(im.getbbox())
side = int(max(im.size) / 0.85)
canvas = Image.new('RGBA', (side, side), (127, 127, 127, 255))
canvas.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
img = canvas.convert('RGB').resize((512, 512), Image.LANCZOS)

with torch.no_grad():
    codes = model([img], device='cuda')
    mesh = model.extract_mesh(codes, True, resolution=res)[0]
mesh.export(out)
print(f'ok {out}: {len(mesh.vertices)} vértices, {len(mesh.faces)} faces, {time.time() - t0:.1f} s, '
      f'VRAM pico {torch.cuda.max_memory_allocated() / 2**30:.2f} GB')
