"""Reconstrução de forma (sem textura) do Aurudo com Hunyuan3D-2 (Tencent Hunyuan 3D 2.0 Community License).

Uso (no venv do Hunyuan): python -I img23d_hunyuan.py <repo Hunyuan3D-2> <saida.glb> mini <front.png>
                          python -I img23d_hunyuan.py <repo Hunyuan3D-2> <saida.glb> mv front=<png> left=<png> back=<png>
Pesos carregados em safetensors (sem pickle). A imagem precisa ter alfa (não usa rembg).
"""
import sys
import time

import torch
from PIL import Image

repo, out, mode = sys.argv[1:4]
sys.path.insert(0, repo)
from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline  # noqa: E402
from hy3dgen.shapegen import FloaterRemover, DegenerateFaceRemover  # noqa: E402

t0 = time.time()
if mode == 'mv':
    image = {k: Image.open(v).convert('RGBA') for k, v in (a.split('=', 1) for a in sys.argv[4:])}
    pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained('tencent/Hunyuan3D-2mv', subfolder='hunyuan3d-dit-v2-mv',
                                                            variant='fp16')
else:
    image = Image.open(sys.argv[4]).convert('RGBA')
    pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained('tencent/Hunyuan3D-2mini',
                                                            subfolder='hunyuan3d-dit-v2-mini', variant='fp16')
mesh = pipe(image=image, num_inference_steps=50, octree_resolution=380, num_chunks=20000,
            generator=torch.manual_seed(12345), output_type='trimesh')[0]
mesh = DegenerateFaceRemover()(FloaterRemover()(mesh))
mesh.export(out)
print(f'ok {out}: {len(mesh.vertices)} vértices, {len(mesh.faces)} faces, {time.time() - t0:.1f} s, '
      f'VRAM pico {torch.cuda.max_memory_allocated() / 2**30:.2f} GB')
