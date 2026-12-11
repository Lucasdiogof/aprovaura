"""Empacota os renders do Aurudo D e mede formatos reais de produção.

Entrada: tool/aurudo2/_frames/d_<clipe>/frame_*.png (RGBA 720x720, 60 fps, com glow).
Saídas:
  lib/assets/mascot/aurudo2_d/<clipe>.webp   (laboratório; não versionado)
  docs/aurudo-2/videos/d-<clipe>-60fps.mp4   (prévia claro | escuro)
  tool/aurudo2/_frames/_formats/              (amostras de formato) + tabela de tamanhos no stdout
Uso: python -I tool/aurudo2/d/pack_d.py [--no-preview] [--formats]
"""
import glob
import json
import os
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(TOOL))
FRAMES = os.path.join(TOOL, '_frames')
# --model d2|d3: lê _frames/aurudo_<m>_<clipe>, grava em aurudo2_<m>/ e vídeos <m>-*
MODEL = sys.argv[sys.argv.index('--model') + 1] if '--model' in sys.argv else 'd'
SRC, TAG = ('d_', 'd') if MODEL == 'd' else (f'aurudo_{MODEL}_', MODEL)
OUT = os.path.join(ROOT, 'lib', 'assets', 'mascot', f'aurudo2_{MODEL}')
PREV = os.path.join(ROOT, 'docs', 'aurudo-2', 'videos')
FMT = os.path.join(FRAMES, '_formats')
FPS = 60
SIZE = 360
LIGHT, DARK = (246, 243, 252, 255), (20, 16, 34, 255)
CLIPS = ['idle', 'entrance', 'celebrate', 'celebrate_big', 'comfort', 'farm_in', 'farm_loop', 'farm_out']


def frame_files(clip):
    files = sorted(glob.glob(os.path.join(FRAMES, f'{SRC}{clip}', 'frame_*.png')))
    if not files:
        sys.exit(f'sem quadros para {clip}: rode tool/aurudo2/d/render_all.sh')
    return files


def load(clip):
    return [Image.open(f).convert('RGBA').resize((SIZE, SIZE), Image.LANCZOS) for f in frame_files(clip)]


def save_webp(name, frames):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, f'{name}.webp')
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=1000 / FPS,
                   loop=0, quality=75, method=4, minimize_size=True)
    return os.path.getsize(path)


def ffmpeg(*args):
    subprocess.run(['ffmpeg', '-v', 'quiet', '-y', *args], check=True)


def seq(name, frames):
    d = os.path.join(FRAMES, '_seq', name)
    os.makedirs(d, exist_ok=True)
    for i, f in enumerate(frames):
        f.save(os.path.join(d, f'{i:05d}.png'))
    return os.path.join(d, '%05d.png')


def preview(name, frames, out_name=None):
    d = os.path.join(FRAMES, '_prev_d', name)
    os.makedirs(d, exist_ok=True)
    for i, f in enumerate(frames):
        c = Image.new('RGBA', (SIZE * 2, SIZE), LIGHT)
        c.paste(Image.new('RGBA', (SIZE, SIZE), DARK), (SIZE, 0))
        c.alpha_composite(f, (0, 0))
        c.alpha_composite(f, (SIZE, 0))
        c.convert('RGB').save(os.path.join(d, f'{i:05d}.png'))
    os.makedirs(PREV, exist_ok=True)
    ffmpeg('-framerate', str(FPS), '-i', os.path.join(d, '%05d.png'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p',
           '-crf', '16', os.path.join(PREV, out_name or f'{TAG}-{name}-60fps.mp4'))


def formats(name, frames, pattern):
    """Codifica o mesmo clipe em cada formato candidato e devolve os tamanhos (bytes)."""
    os.makedirs(FMT, exist_ok=True)
    base = os.path.join(FMT, name)
    sizes = {}
    ffmpeg('-framerate', str(FPS), '-i', pattern, '-c:v', 'libvpx-vp9', '-pix_fmt', 'yuva420p', '-b:v', '0',
           '-crf', '34', '-row-mt', '1', '-deadline', 'good', '-auto-alt-ref', '0', f'{base}.vp9a.webm')
    sizes['VP9 com alfa (webm)'] = os.path.getsize(f'{base}.vp9a.webm')
    try:  # o libx265 do ffmpeg do Windows pode não ter a camada de alfa (só o encoder da Apple garante)
        ffmpeg('-framerate', str(FPS), '-i', pattern, '-c:v', 'libx265', '-pix_fmt', 'yuva420p', '-crf', '28',
               '-tag:v', 'hvc1', '-x265-params', 'log-level=error', f'{base}.hevca.mp4')
        sizes['HEVC com alfa (mp4)'] = os.path.getsize(f'{base}.hevca.mp4')
    except subprocess.CalledProcessError:
        sizes['HEVC com alfa (mp4)'] = 0
    # alfa empilhado: cor em cima, máscara embaixo, H.264 comum (toca em qualquer decodificador)
    ffmpeg('-framerate', str(FPS), '-i', pattern, '-filter_complex',
           '[0:v]format=rgba,split[a][b];[a]geq=r=\'r(X,Y)*alpha(X,Y)/255\':g=\'g(X,Y)*alpha(X,Y)/255\':'
           'b=\'b(X,Y)*alpha(X,Y)/255\'[c];[b]alphaextract[m];[c][m]vstack,format=yuv420p',
           '-c:v', 'libx264', '-crf', '24', '-preset', 'slow', f'{base}.stacked.mp4')
    sizes['H.264 alfa empilhado (mp4)'] = os.path.getsize(f'{base}.stacked.mp4')
    sizes['WebP animado q75'] = os.path.getsize(os.path.join(OUT, f'{name}.webp'))
    # WebP a 30 fps (metade dos quadros), referência de economia
    half = frames[::2]
    p30 = f'{base}.30fps.webp'
    half[0].save(p30, save_all=True, append_images=half[1:], duration=1000 / 30, loop=0, quality=75, method=4)
    sizes['WebP animado q75 30 fps'] = os.path.getsize(p30)
    # sprite sheet: todos os quadros numa grade, WebP com perdas
    cols = 16
    rows = (len(frames) + cols - 1) // cols
    cell = SIZE // 2
    sheet = Image.new('RGBA', (cols * cell, rows * cell))
    for i, f in enumerate(frames):
        sheet.paste(f.resize((cell, cell), Image.LANCZOS), ((i % cols) * cell, (i // cols) * cell))
    sp = f'{base}.sheet180.webp'
    sheet.save(sp, quality=80, method=4)
    sizes['Sprite sheet WebP (180 px)'] = os.path.getsize(sp)
    return sizes


def sequence(clips):
    """Encadeia como o player: o clipe novo entra por cima do anterior em 6 quadros (100 ms)."""
    order = ['entrance', 'idle', 'celebrate', 'idle', 'comfort', 'idle', 'celebrate_big', 'farm_in',
             'farm_loop', 'farm_loop', 'farm_out', 'idle']
    out = []
    for name in order:
        fr = clips[name]
        if out:
            prev = out[-1]
            for i in range(6):
                out.append(Image.blend(prev, fr[i], (i + 1) / 7))
            fr = fr[6:]
        out.extend(fr)
    preview('sequencia', out, f'{TAG}-sequencia-sem-cortes-60fps.mp4')
    return len(out)


def rest_rect():
    """Contorno (frações) do primeiro quadro do idle: o player enquadra essa pose."""
    im = Image.open(frame_files('idle')[0]).convert('RGBA')
    l, t, r, b = im.split()[3].point(lambda a: 255 if a > 40 else 0).getbbox()
    w, h = im.size
    return [round(l / w, 3), round(t / h, 3), round(r / w, 3), round(b / h, 3)]


def main():
    table = {}
    total = 0
    clips = {}
    for c in CLIPS:
        frames = clips[c] = load(c)
        n = save_webp(c, frames)
        total += n
        print(f'{c}: {len(frames)} quadros, WebP {n / 1024:.0f} KB', flush=True)
        if '--no-preview' not in sys.argv:
            preview(c, frames)
        if '--formats' in sys.argv:
            table[c] = formats(c, frames, seq(c, frames))
    print(f'total WebP: {total / 1024 / 1024:.1f} MB')
    if '--no-preview' not in sys.argv:
        print('sequência:', sequence(clips), 'quadros')
    print('rest', rest_rect())
    if table:
        with open(os.path.join(FMT, 'sizes.json'), 'w', encoding='utf-8') as f:
            json.dump(table, f, ensure_ascii=False, indent=1)
        keys = list(next(iter(table.values())).keys())
        for k in keys:
            print(f'{k}: {sum(t[k] for t in table.values()) / 1024 / 1024:.2f} MB')


if __name__ == '__main__':
    main()
