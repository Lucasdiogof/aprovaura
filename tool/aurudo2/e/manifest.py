"""Manifesto dos assets do Aurudo 2.0 (lib/assets/mascot/aurudo2_pilot/manifest.json).

  python tool/aurudo2/e/manifest.py write   # depois de pack_pilot.sh
  python tool/aurudo2/e/manifest.py check   # confere tamanho e sha256 de cada arquivo (sai 1 se divergir)

Lista só o que vai no bundle (MP4 360/480 e still); a biblioteca WebP fica fora.
"""
import hashlib, json, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3] / 'lib/assets/mascot/aurudo2_pilot'
CLIPS = ['idle', 'idle_e2', 'greet', 'correct', 'comfort', 'celebrate',
         'farm_in', 'farm_loop', 'farm_out', 'entrance_side', 'entrance_bottom']


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def probe(p):
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-count_packets',
         '-show_entries', 'stream=width,height,r_frame_rate,nb_read_packets,codec_name,profile',
         '-of', 'json', str(p)], capture_output=True, text=True, check=True)
    s = json.loads(out.stdout)['streams'][0]
    num, den = map(int, s['r_frame_rate'].split('/'))
    frames = int(s['nb_read_packets'])
    return {'codec': f"{s['codec_name']} {s['profile']}", 'width': s['width'], 'height': s['height'],
            'fps': num / den, 'frames': frames, 'seconds': round(frames * den / num, 3)}


def build():
    files = {}
    for px in (360, 480):
        for c in CLIPS:
            p = ROOT / str(px) / f'{c}.mp4'
            files[f'{px}/{c}.mp4'] = {'bytes': p.stat().st_size, 'sha256': sha(p), **probe(p)}
    s = ROOT / 'still.webp'
    files['still.webp'] = {'bytes': s.stat().st_size, 'sha256': sha(s)}
    total = {str(px): sum(v['bytes'] for k, v in files.items() if k.startswith(f'{px}/'))
             for px in (360, 480)}
    return {'set': 'aurudo2_pilot', 'layout': 'stacked-alpha: cor em cima, máscara (cinza) embaixo',
            'bytes_total': {**total, 'still': files['still.webp']['bytes']}, 'files': files}


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'check'
    path = ROOT / 'manifest.json'
    if cmd == 'write':
        path.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('manifest.json escrito')
        return
    want = json.loads(path.read_text(encoding='utf-8'))['files']
    bad = []
    for rel, meta in want.items():
        p = ROOT / rel
        if not p.exists():
            bad.append(f'ausente: {rel}')
        elif p.stat().st_size != meta['bytes'] or sha(p) != meta['sha256']:
            bad.append(f'diferente: {rel}')
    extra = [str(p.relative_to(ROOT)).replace('\\', '/') for d in ('360', '480')
             for p in (ROOT / d).glob('*') if str(p.relative_to(ROOT)).replace('\\', '/') not in want]
    bad += [f'fora do manifesto: {e}' for e in extra]
    print('\n'.join(bad) or f'ok: {len(want)} arquivos conferidos')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
