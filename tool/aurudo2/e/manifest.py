"""Manifestos dos assets do Aurudo 2.0, um por set:

  aurudo2_pilot/manifest.json  produção: idle, correct, comfort, celebrate (360/480) + still
  aurudo2_lab/manifest.json    laboratório: os demais clipes, versionados mas fora do pubspec

  python tool/aurudo2/e/manifest.py write   # depois de pack_pilot.sh
  python tool/aurudo2/e/manifest.py check   # confere tamanho e sha256 de cada arquivo (sai 1 se divergir)

A biblioteca WebP (webp/) fica fora dos dois.
"""
import hashlib, json, subprocess, sys
from pathlib import Path

MASCOT = Path(__file__).resolve().parents[3] / 'lib/assets/mascot'
SETS = {
    'aurudo2_pilot': ['idle', 'correct', 'comfort', 'celebrate'],
    'aurudo2_lab': ['idle_e2', 'greet', 'farm_in', 'farm_loop', 'farm_out',
                    'entrance_side', 'entrance_bottom'],
}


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


def build(name):
    root, files = MASCOT / name, {}
    for px in (360, 480):
        for c in SETS[name]:
            p = root / str(px) / f'{c}.mp4'
            files[f'{px}/{c}.mp4'] = {'bytes': p.stat().st_size, 'sha256': sha(p), **probe(p)}
    total = {str(px): sum(v['bytes'] for k, v in files.items() if k.startswith(f'{px}/'))
             for px in (360, 480)}
    if name == 'aurudo2_pilot':
        s = root / 'still.webp'
        files['still.webp'] = {'bytes': s.stat().st_size, 'sha256': sha(s)}
        total['still'] = files['still.webp']['bytes']
    return {'set': name, 'no_app': name == 'aurudo2_pilot', 'clips': SETS[name],
            'layout': 'stacked-alpha: cor em cima, máscara (cinza) embaixo',
            'bytes_total': {**total, 'tudo': sum(v['bytes'] for v in files.values())},
            'files': files}


def check(name):
    root = MASCOT / name
    want = json.loads((root / 'manifest.json').read_text(encoding='utf-8'))['files']
    bad = []
    for rel, meta in want.items():
        p = root / rel
        if not p.exists():
            bad.append(f'{name} ausente: {rel}')
        elif p.stat().st_size != meta['bytes'] or sha(p) != meta['sha256']:
            bad.append(f'{name} diferente: {rel}')
    extra = [str(p.relative_to(root)).replace('\\', '/') for d in ('360', '480')
             for p in (root / d).glob('*') if str(p.relative_to(root)).replace('\\', '/') not in want]
    bad += [f'{name} fora do manifesto: {e}' for e in extra]
    return bad, len(want)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'check'
    if cmd == 'write':
        for name in SETS:
            (MASCOT / name / 'manifest.json').write_text(
                json.dumps(build(name), indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('manifestos escritos:', ', '.join(SETS))
        return
    bad, n = [], 0
    for name in SETS:
        b, k = check(name)
        bad += b
        n += k
    print('\n'.join(bad) or f'ok: {n} arquivos conferidos')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
