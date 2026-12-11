"""E2 — image-to-video local com Wan 2.2 TI2V-5B (Apache-2.0) a partir da ilustração original.

Cabe em 12 GB de VRAM: transformer guardado em fp8 e calculado em bf16, offload por modelo,
VAE com tiling e codificador de texto (UMT5-XXL) na CPU. Câmera fixa, fundo liso, sem cenário.
Saída nativa: 24 fps (o modelo gera a 24 fps; qualquer 60 fps posterior é interpolação).

Uso (venv em C:/Users/lucas/tools/i2v):
  python e2_wan_i2v.py <imagem_rgba> <saida.mp4> <acao> [--seed 7] [--steps 40] [--size 768] [--frames 121]
Ações: idle, aceno, comemora (prompts abaixo).
"""
import argparse
import time

import numpy as np
import torch
from diffusers import AutoencoderKLWan, WanImageToVideoPipeline
from diffusers.utils import export_to_video
from PIL import Image

MODEL = 'Wan-AI/Wan2.2-TI2V-5B-Diffusers'
BG = (244, 242, 250)  # fundo claro do app (#F4F2FA); --bg escuro facilita o alfa (traje branco contrasta)
BASE = ('a cute stylized 3D cartoon astronaut mascot with a round white helmet, dark glossy visor with glowing '
        'purple smiling eyes, white hoodie with a purple and cyan A logo, purple backpack and a glowing orbital ring '
        'around the helmet. Plain flat studio background, static locked-off camera, full body always in '
        'frame, same character design, smooth natural character animation, Pixar-like acting. ')
ACTIONS = {
    'idle': 'The mascot stands in place breathing softly, gently sways its weight, tilts its head and blinks, '
            'the raised hand relaxes slightly. Calm, alive, subtle motion.',
    'aceno': 'The mascot happily waves hello with its raised hand, the wrist swings side to side three times, '
             'the head tilts toward the hand and the body leans a little, then it settles back to the starting pose.',
    'comemora': 'The mascot celebrates: a small anticipation crouch, then it pumps its fist up in the air with joy, '
                'a little hop and lands softly, then settles back to the starting pose.',
}
NEG = ('camera movement, zoom, pan, cut, scene change, background objects, text, watermark, extra fingers, extra arms, '
       'extra limbs, deformed hands, melting, morphing, flicker, changing colors, changing logo, blurry, low quality, '
       'static image, frozen, realistic, metallic, photo')


def frame_in(path, size, bg=BG):
    im = Image.open(path).convert('RGBA')
    im.thumbnail((int(size * 0.86), int(size * 0.86)), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), tuple(bg) + (255,))
    canvas.alpha_composite(im, ((size - im.width) // 2, size - im.height - int(size * 0.05)))
    return canvas.convert('RGB')


def pin_last_frame(pipe, last_img):
    """Experimental: o 5B só fixa o 1º latente; aqui o último latente também vira condição (quadro-chave final).
    O modelo não foi treinado para isso: o resultado precisa de revisão visual."""
    orig = pipe.prepare_latents

    def prep(image, *args, **kw):
        latents, cond, mask = orig(image, *args, **kw)
        last = pipe.video_processor.preprocess(last_img, height=image.shape[-2], width=image.shape[-1])
        last = last.to(device=cond.device, dtype=pipe.vae.dtype).unsqueeze(2)
        mean = torch.tensor(pipe.vae.config.latents_mean).view(1, -1, 1, 1, 1).to(cond.device, cond.dtype)
        istd = 1.0 / torch.tensor(pipe.vae.config.latents_std).view(1, -1, 1, 1, 1).to(cond.device, cond.dtype)
        zl = (pipe.vae.encode(last).latent_dist.mode().to(cond.dtype) - mean) * istd
        full = torch.zeros_like(latents)
        full[:, :, :1], full[:, :, -1:] = cond, zl
        mask = mask.clone()
        mask[:, :, -1] = 0
        return latents, full, mask

    pipe.prepare_latents = prep


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('image')
    ap.add_argument('out')
    ap.add_argument('action', choices=ACTIONS)
    ap.add_argument('--seed', type=int, default=7)
    ap.add_argument('--steps', type=int, default=40)
    ap.add_argument('--size', type=int, default=768)
    ap.add_argument('--frames', type=int, default=121)
    ap.add_argument('--guidance', type=float, default=5.0)
    ap.add_argument('--bg', default='F4F2FA', help='cor de fundo hex')
    ap.add_argument('--last', help='imagem do quadro final (loop: a mesma da entrada)')
    a = ap.parse_args()
    assert a.size % 32 == 0 and (a.frames - 1) % 4 == 0

    t0 = time.time()
    vae = AutoencoderKLWan.from_pretrained(MODEL, subfolder='vae', torch_dtype=torch.float32)
    pipe = WanImageToVideoPipeline.from_pretrained(MODEL, vae=vae, torch_dtype=torch.bfloat16)
    prompt = BASE + ACTIONS[a.action]
    with torch.no_grad():  # UMT5-XXL na CPU: não disputa os 12 GB com o transformer
        pe, ne = pipe.encode_prompt(prompt, NEG, do_classifier_free_guidance=True, device=torch.device('cpu'))
    pipe.text_encoder = None
    pipe.transformer.enable_layerwise_casting(storage_dtype=torch.float8_e4m3fn, compute_dtype=torch.bfloat16)
    pipe.enable_model_cpu_offload()
    pipe.vae.enable_tiling()
    bg = tuple(int(a.bg[i:i + 2], 16) for i in (0, 2, 4))
    img = frame_in(a.image, a.size, bg)
    img.save(a.out.rsplit('.', 1)[0] + '-entrada.png')
    if a.last:
        pin_last_frame(pipe, frame_in(a.last, a.size, bg))
    print(f'carregado em {time.time() - t0:.0f}s; gerando {a.frames} quadros {a.size}x{a.size}', flush=True)
    t1 = time.time()
    pe, ne = (e.to('cuda', torch.bfloat16) for e in (pe, ne))
    frames = pipe(image=img, prompt_embeds=pe, negative_prompt_embeds=ne,
                  height=a.size, width=a.size, num_frames=a.frames, guidance_scale=a.guidance,
                  num_inference_steps=a.steps, generator=torch.Generator('cpu').manual_seed(a.seed)).frames[0]
    export_to_video(frames, a.out, fps=24)
    np.save(a.out.rsplit('.', 1)[0] + '.npy', (np.asarray(frames) * 255).astype(np.uint8))
    print(f'gerado em {time.time() - t1:.0f}s; pico de VRAM {torch.cuda.max_memory_allocated() / 2**30:.1f} GB')


if __name__ == '__main__':
    main()
