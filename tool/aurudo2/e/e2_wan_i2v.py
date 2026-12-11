"""E2 — image-to-video local com Wan 2.2 TI2V-5B (Apache-2.0) a partir da ilustração original.

Cabe em 12 GB de VRAM: transformer guardado em fp8 e calculado em bf16, offload por modelo,
VAE com tiling e codificador de texto (UMT5-XXL) na CPU. Câmera fixa, fundo liso, sem cenário.
Saída nativa: 24 fps (o modelo gera a 24 fps; qualquer 60 fps posterior é interpolação).

Uso (venv em C:/Users/lucas/tools/i2v):
  python e2_wan_i2v.py <imagem_rgba> <saida.mp4> <acao> [--seed 7] [--steps 40] [--size 768] [--frames 121]
Ações: idle, aceno, comemora (prompts abaixo).
"""
import argparse
import json
import os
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
    # fase 6: edição de pose (abaixar o braço) para criar a pose neutra oficial
    'neutro_a': 'The mascot slowly lowers its raised hand down to its side. Both arms hang relaxed and natural along '
                'the body, hands relaxed, standing upright and calm, head slightly tilted, smiling, then it holds still.',
    'neutro_b': 'The mascot lowers its raised hand and relaxes into a casual confident stance, both arms down and relaxed '
                'slightly away from the body, weight shifted onto one leg, head tilted a little, smiling, then holds still.',
    'neutro_c': 'The mascot puts its raised hand down and stands relaxed and friendly, both arms lowered with soft '
                'relaxed hands near the hips, feet naturally apart, head gently tilted, happy smile, then holds still.',
    # fase 6: ações partindo e terminando na pose neutra (âncoras = pose neutra)
    'idle_n': 'The mascot stands relaxed with arms down, breathing very softly, a tiny natural weight shift, a gentle head '
              'tilt and a blink. Very subtle calm motion, arms stay down, same pose at the end.',
    'aceno_n': 'The mascot raises one hand from its side and waves hello happily, the wrist swings side to side, the head '
               'and torso lean into the wave, then it lowers the hand back down and returns to the relaxed starting pose.',
    'comemora_n': 'The mascot celebrates a correct answer: it bends its knees in anticipation, jumps up joyfully and '
                  'pumps one fist high in the air, lands softly with a little squash, recovers and returns to the relaxed '
                  'starting pose with arms down.',
    'acolhe_n': 'The mascot gently tilts its head with an understanding, kind expression, raises one hand in a small '
                'encouraging thumbs-up gesture toward the viewer, nods softly, then returns to a confident relaxed pose.',
    'farm_n': 'Upright torso, elbows bent at the sides, forearms pointing forward with palms facing up; the mascot '
              'alternately raises one hand while lowering the other, in a calm steady rhythm like weighing two things, '
              'confident smile, arms stay close to the body, then returns to the relaxed pose.',
    # fase 6, 2ª rodada: descrições mais literais (a 1ª rodada de farm virou "apresentar" e a comemoração não ergueu o punho)
    'farm_n2': 'Both elbows bent and tucked against the sides of the body, both forearms pointing straight forward toward '
               'the viewer with open palms facing up. The left palm rises while the right palm lowers, then the right '
               'rises while the left lowers, alternating up and down four times in a smooth steady rhythm, like '
               'juggling invisible energy. Arms stay close to the body, torso upright, confident smile, then both arms '
               'relax down to the starting pose.',
    'comemora_n2': 'The mascot crouches slightly, then jumps up with joy and punches one closed fist straight up above '
                   'its head in victory while the other arm stays low, lands softly with bent knees, and settles back to '
                   'the relaxed starting pose with both arms down.',
    'farm_entra': 'Keeping the same smile, the mascot slowly bends both elbows and brings both forearms forward '
                  'toward the viewer, close to the body, opening both hands with palms facing up, and holds that '
                  'pose calmly. Static camera, the character moves, not the camera.',
    'entrada_lado': 'The mascot walks into the frame from the right side with small bouncy steps, its body facing the '
                    'viewer three-quarters, arms swinging gently, then stops in the center with a tiny settle and '
                    'stands in the relaxed pose. Static camera, the character moves, not the camera.',
    'entrada_baixo': 'The mascot pops up from the bottom edge of the frame with a joyful little jump, rises fully into '
                     'view, lands softly with a small squash and stands in the relaxed pose in the center. Static '
                     'camera, the character moves, not the camera.',
    'entrada_n': 'The mascot hops into the frame from the right side, lands softly with a little squash, turns to face '
                 'the viewer and ends standing in the relaxed pose in the center.',
}
NEG = ('camera movement, zoom, pan, cut, scene change, background objects, text, watermark, extra fingers, extra arms, '
       'extra limbs, deformed hands, melting, morphing, flicker, changing colors, changing logo, blurry, low quality, '
       'static image, frozen, realistic, metallic, photo')


def frame_in(path, size, bg=BG, dx=0, dy=0):
    if path == 'vazio':  # entrada: o 1º quadro é só o fundo
        return Image.new('RGB', (size, size), tuple(bg))
    im = Image.open(path).convert('RGBA')
    im.thumbnail((int(size * 0.86), int(size * 0.86)), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), tuple(bg) + (255,))
    # dx/dy: personagem parcialmente fora do quadro (entrada ancorada: o 1º quadro já é o Aurudo original)
    canvas.alpha_composite(im, ((size - im.width) // 2 + int(dx), size - im.height - int(size * 0.05) + int(dy)))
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


def load_pipe():
    vae = AutoencoderKLWan.from_pretrained(MODEL, subfolder='vae', torch_dtype=torch.float32)
    pipe = WanImageToVideoPipeline.from_pretrained(MODEL, vae=vae, torch_dtype=torch.bfloat16)
    te = pipe.text_encoder
    pipe.text_encoder = None
    pipe.transformer.enable_layerwise_casting(storage_dtype=torch.float8_e4m3fn, compute_dtype=torch.bfloat16)
    pipe.enable_model_cpu_offload()
    pipe.vae.enable_tiling()
    return pipe, te


def run(pipe, te, job, cache):
    """Uma geração; grava <out>.mp4, .npy, -entrada.png e .json com todos os parâmetros."""
    j = dict(size=640, frames=81, steps=30, guidance=5.0, bg='121020', seed=7, last=None, extra='')
    j.update(job)
    assert j['size'] % 32 == 0 and (j['frames'] - 1) % 4 == 0
    prompt = BASE + ACTIONS[j['action']] + (' ' + j['extra'] if j['extra'] else '')
    neg = NEG + (', ' + j['neg_extra'] if j.get('neg_extra') else '')
    if (prompt, neg) not in cache:  # UMT5-XXL na CPU: não disputa os 12 GB com o transformer
        pipe.text_encoder = te
        with torch.no_grad():
            pe, ne = pipe.encode_prompt(prompt, neg, do_classifier_free_guidance=True, device=torch.device('cpu'))
        pipe.text_encoder = None
        cache[(prompt, neg)] = tuple(e.to('cuda', torch.bfloat16) for e in (pe, ne))
    pe, ne = cache[(prompt, neg)]
    bg = tuple(int(j['bg'][i:i + 2], 16) for i in (0, 2, 4))
    stem = j['out'].rsplit('.', 1)[0]
    img = frame_in(j['image'], j['size'], bg, j.get('dx', 0) * j['size'], j.get('dy', 0) * j['size'])
    img.save(stem + '-entrada.png')
    orig = pipe.prepare_latents
    if j['last']:
        pin_last_frame(pipe, frame_in(j['last'], j['size'], bg))
    t1 = time.time()
    torch.cuda.reset_peak_memory_stats()
    frames = pipe(image=img, prompt_embeds=pe, negative_prompt_embeds=ne, height=j['size'], width=j['size'],
                  num_frames=j['frames'], guidance_scale=j['guidance'], num_inference_steps=j['steps'],
                  generator=torch.Generator('cpu').manual_seed(j['seed'])).frames[0]
    pipe.prepare_latents = orig
    export_to_video(frames, j['out'], fps=24)
    np.save(stem + '.npy', (np.asarray(frames) * 255).astype(np.uint8))
    j.update(model=MODEL, prompt=prompt, negative=neg, native_fps=24, seconds=round(time.time() - t1),
             vram_peak_gb=round(torch.cuda.max_memory_allocated() / 2**30, 1))
    with open(stem + '.json', 'w', encoding='utf-8') as f:
        json.dump(j, f, ensure_ascii=False, indent=1)
    print(f"{j['out']}: {j['seconds']}s, pico {j['vram_peak_gb']} GB", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--jobs', help='JSON com lista de gerações (carrega o modelo uma vez)')
    ap.add_argument('image', nargs='?')
    ap.add_argument('out', nargs='?')
    ap.add_argument('action', nargs='?', choices=ACTIONS)
    ap.add_argument('--seed', type=int, default=7)
    ap.add_argument('--steps', type=int, default=30)
    ap.add_argument('--size', type=int, default=640)
    ap.add_argument('--frames', type=int, default=81)
    ap.add_argument('--guidance', type=float, default=5.0)
    ap.add_argument('--bg', default='121020', help='cor de fundo hex')
    ap.add_argument('--last', help='imagem do quadro final (loop: a mesma da entrada)')
    a = ap.parse_args()
    if a.jobs:
        with open(a.jobs, encoding='utf-8') as f:
            jobs = json.load(f)
    else:
        jobs = [dict(image=a.image, out=a.out, action=a.action, seed=a.seed, steps=a.steps, size=a.size,
                     frames=a.frames, guidance=a.guidance, bg=a.bg, last=a.last)]
    pipe, te = load_pipe()
    cache = {}
    for job in jobs:
        if os.path.exists(job['out']):  # retomável: pula o que já foi gerado
            continue
        run(pipe, te, job, cache)


if __name__ == '__main__':
    main()
