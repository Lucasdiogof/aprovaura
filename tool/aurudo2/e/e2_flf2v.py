"""Teste do Wan 2.1 FLF2V-14B (primeiro + último quadro) quantizado em GGUF Q4_K_M, em 12 GB de VRAM.

Pesos: city96/Wan2.1-FLF2V-14B-720P-gguf (Apache-2.0) + componentes de Wan-AI/Wan2.1-FLF2V-14B-720P-diffusers
(Apache-2.0); o UMT5-XXL é reaproveitado do Wan 2.2 5B já instalado. Transformer com group offload por bloco
(só um bloco por vez na GPU), embeddings de imagem e texto calculados antes na CPU. FPS nativo do Wan 2.1: 16.

Uso: python e2_flf2v.py <primeiro.png> <ultimo.png> <saida.mp4> <acao> [--seed 5 --size 512 --frames 49 --steps 30]
"""
import argparse
import json
import time

import numpy as np
import torch
from diffusers import (AutoencoderKLWan, GGUFQuantizationConfig, WanImageToVideoPipeline,
                       WanTransformer3DModel)
from diffusers.utils import export_to_video
from huggingface_hub import hf_hub_download
from transformers import CLIPVisionModel, UMT5EncoderModel

from e2_wan_i2v import ACTIONS, BASE, NEG, frame_in

import diffusers.loaders.single_file_model as _sfm

REPO = 'Wan-AI/Wan2.1-FLF2V-14B-720P-diffusers'

# o conversor do diffusers 0.39 não mapeia 'img_emb.emb_pos' (só existe no FLF2V); sem ele o parâmetro fica em meta
_reg = _sfm.SINGLE_FILE_LOADABLE_CLASSES['WanTransformer3DModel']
_orig_map = _reg['checkpoint_mapping_fn']


def _map_with_pos(checkpoint, **kw):
    pos = checkpoint.pop('img_emb.emb_pos', None)
    out = _orig_map(checkpoint, **kw)
    if pos is not None:
        out['condition_embedder.image_embedder.pos_embed'] = pos
    return out


_reg['checkpoint_mapping_fn'] = _map_with_pos
GGUF = ('city96/Wan2.1-FLF2V-14B-720P-gguf', 'wan2.1-flf2v-14b-720p-Q4_K_M.gguf')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('first')
    ap.add_argument('last')
    ap.add_argument('out')
    ap.add_argument('action', choices=ACTIONS)
    ap.add_argument('--seed', type=int, default=5)
    ap.add_argument('--size', type=int, default=512)
    ap.add_argument('--frames', type=int, default=49)
    ap.add_argument('--steps', type=int, default=30)
    ap.add_argument('--guidance', type=float, default=5.0)
    ap.add_argument('--bg', default='121020')
    a = ap.parse_args()
    t0 = time.time()
    bg = tuple(int(a.bg[i:i + 2], 16) for i in (0, 2, 4))
    first, last = frame_in(a.first, a.size, bg), frame_in(a.last, a.size, bg)
    prompt = BASE + ACTIONS[a.action]

    te = UMT5EncoderModel.from_pretrained('Wan-AI/Wan2.2-TI2V-5B-Diffusers', subfolder='text_encoder',
                                          torch_dtype=torch.bfloat16)
    ie = CLIPVisionModel.from_pretrained(REPO, subfolder='image_encoder', torch_dtype=torch.float32)
    tr = WanTransformer3DModel.from_single_file(hf_hub_download(*GGUF), config=REPO, subfolder='transformer',
                                                quantization_config=GGUFQuantizationConfig(compute_dtype=torch.bfloat16),
                                                torch_dtype=torch.bfloat16)
    vae = AutoencoderKLWan.from_pretrained(REPO, subfolder='vae', torch_dtype=torch.float32)
    pipe = WanImageToVideoPipeline.from_pretrained(REPO, transformer=tr, vae=vae, text_encoder=te, image_encoder=ie,
                                                   torch_dtype=torch.bfloat16)
    with torch.no_grad():  # texto e imagem na CPU, uma vez
        pe, ne = pipe.encode_prompt(prompt, NEG, do_classifier_free_guidance=True, device=torch.device('cpu'))
        img_emb = pipe.encode_image([first, last], device=torch.device('cpu'))
    pipe.text_encoder = pipe.image_encoder = None
    # o pipeline recusa image + image_embeds juntos, mas precisa da imagem para os latentes: devolve o embedding pronto
    pipe.encode_image = lambda *_a, **_k: img_emb.to('cuda', torch.bfloat16)
    del te, ie
    tr.enable_group_offload(onload_device=torch.device('cuda'), offload_device=torch.device('cpu'),
                            offload_type='block_level', num_blocks_per_group=1, use_stream=True)
    pipe.vae.to('cuda')
    pipe.vae.enable_tiling()
    print(f'carregado em {time.time() - t0:.0f}s', flush=True)
    t1 = time.time()
    frames = pipe(image=first, last_image=last, prompt_embeds=pe.to('cuda', torch.bfloat16),
                  negative_prompt_embeds=ne.to('cuda', torch.bfloat16),
                  height=a.size, width=a.size, num_frames=a.frames, guidance_scale=a.guidance,
                  num_inference_steps=a.steps, generator=torch.Generator('cpu').manual_seed(a.seed)).frames[0]
    export_to_video(frames, a.out, fps=16)
    stem = a.out.rsplit('.', 1)[0]
    np.save(stem + '.npy', (np.asarray(frames) * 255).astype(np.uint8))
    meta = dict(vars(a), model='Wan2.1-FLF2V-14B-720P GGUF Q4_K_M', prompt=prompt, negative=NEG, native_fps=16,
                seconds=round(time.time() - t1), vram_peak_gb=round(torch.cuda.max_memory_allocated() / 2**30, 1))
    with open(stem + '.json', 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    print(f"gerado em {meta['seconds']}s; pico {meta['vram_peak_gb']} GB")


if __name__ == '__main__':
    main()
