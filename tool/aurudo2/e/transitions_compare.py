"""Comparativo das transições do player (fase 9), montado dos próprios MP4 do bundle.

Reproduz a composição do player: camada de baixo (clipe anterior) inteira e a de cima (clipe
novo) com opacidade subindo durante o crossfade. Lado a lado: fade de 120 ms (fase 8), a política
da fase 9 e o corte seco. Sai em tempo real e em câmera lenta 4x.

  python tool/aurudo2/e/transitions_compare.py <pasta_saida>
"""
import subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
SRC = ROOT / 'lib/assets/mascot/aurudo2_pilot/360'
FPS = 60
BG = (248, 250, 252)


def frames(name):
    """Quadros RGBA (cor × máscara) do MP4 empilhado, reamostrados para 60 fps."""
    p = SRC / f'{name}.mp4'
    info = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries',
                           'stream=r_frame_rate', '-of', 'csv=p=0', str(p)],
                          capture_output=True, text=True, check=True).stdout.strip()
    num, den = map(int, info.split('/'))
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
                         capture_output=True, check=True).stdout
    arr = np.frombuffer(raw, np.uint8).reshape(-1, 720, 360, 3)
    rgba = [np.dstack([f[:360], f[360:, :, 0:1]]) for f in arr]
    src_fps = num / den
    n = int(len(rgba) / src_fps * FPS)
    return [rgba[min(len(rgba) - 1, int(i * src_fps / FPS))] for i in range(n)]


def over(dst, src, opacity=1.0):
    # a mesma matriz do player (AurudoStackedAlpha.maskToAlpha): 1,0417 × máscara − 5,31
    a = np.clip((src[..., 3:4].astype(np.float32) * 1.0417 - 5.31) / 255, 0, 1) * opacity
    return dst * (1 - a) + src[..., :3] * a


def scene(a, b, fade_ms, a_start=40, pre=30, post=75):
    """a até o corte, b depois; fade_ms de sobreposição (b por cima com opacidade crescente)."""
    fa, fb = frames(a), frames(b)
    fade = max(0, round(fade_ms / 1000 * FPS))
    out = []
    for i in range(pre + post):
        img = np.full((360, 360, 3), BG, np.float32)
        if i < pre:
            img = over(img, fa[(a_start + i) % len(fa)])
        else:
            j = i - pre
            if j < fade:
                img = over(img, fa[(a_start + i) % len(fa)])
                img = over(img, fb[j], (j + 1) / (fade + 1))
            else:
                img = over(img, fb[min(j, len(fb) - 1)])
        out.append(img.astype(np.uint8))
    return out


def label(img, text):
    im = Image.fromarray(img)
    d = ImageDraw.Draw(im)
    try:
        f = ImageFont.truetype('arial.ttf', 18)
    except OSError:
        f = ImageFont.load_default()
    d.rectangle([0, 0, 360, 28], fill=(255, 255, 255))
    d.text((8, 5), text, fill=(17, 24, 39), font=f)
    return np.asarray(im)


def write(path, cols, slow):
    h = len(cols[0])
    pipe = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{360 * len(cols)}x360',
                             '-r', str(FPS), '-i', '-', '-vf', f'setpts={slow}*PTS' if slow > 1 else 'null',
                             '-r', str(FPS), '-c:v', 'libx264', '-crf', '20', '-pix_fmt', 'yuv420p', str(path)],
                            stdin=subprocess.PIPE)
    for i in range(h):
        pipe.stdin.write(np.hstack([c[i] for c in cols]).tobytes())
    pipe.stdin.close()
    pipe.wait()


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    cases = [
        ('idle', 'greet', 'idle-para-greet (E1 para E2)', 40),
        ('idle', 'celebrate', 'idle-para-celebrate (E1 para E2)', 40),
        ('idle', 'farm_in', 'idle-para-farm_in (pose de braços)', 0),
        ('idle', 'correct', 'idle-para-correct (E1 para E1)', 100),
    ]
    for a, b, title, f9 in cases:
        cols = [
            [label(x, 'fase 8: fade 120 ms') for x in scene(a, b, 120)],
            [label(x, f'fase 9: {"corte" if f9 == 0 else f"{f9} ms"}') for x in scene(a, b, f9)],
            [label(x, 'corte seco') for x in scene(a, b, 0)],
        ]
        stem = f'transicao_{a}_{b}'
        write(out / f'{stem}.mp4', cols, 1)
        write(out / f'{stem}_lento4x.mp4', cols, 4)
        print(stem, title)


if __name__ == '__main__':
    main()
