"""Metadados de todos os vídeos de uma pasta de revisão (ffprobe): codec, pixel format, FPS, quadros, duração.

Uso: python probe_all.py <pasta_revisao> <saida.tsv>
"""
import json
import os
import subprocess
import sys


def probe(p):
    r = subprocess.run(['ffprobe', '-v', 'error', '-count_frames', '-select_streams', 'v:0', '-show_entries',
                        'stream=codec_name,pix_fmt,width,height,r_frame_rate,nb_read_frames:stream_tags=alpha_mode',
                        '-of', 'json', p], capture_output=True, text=True, check=True)
    s = json.loads(r.stdout)['streams'][0]
    num, den = map(int, s['r_frame_rate'].split('/'))
    n = int(s['nb_read_frames'])
    alpha = s.get('tags', {}).get('alpha_mode') == '1' or s.get('tags', {}).get('ALPHA_MODE') == '1'
    return [s['codec_name'], s['pix_fmt'] + (' +alfa' if alpha else ''), f"{s['width']}x{s['height']}",
            f'{num / den:g}', str(n), f'{n * den / num:.2f}']


def main():
    root, out = sys.argv[1], sys.argv[2]
    rows = []
    for d, _, fs in os.walk(root):
        for f in sorted(fs):
            if f.endswith(('.mp4', '.webm')):
                p = os.path.join(d, f)
                rows.append([os.path.relpath(p, root).replace('\\', '/')] + probe(p))
    rows.sort()
    with open(out, 'w', encoding='utf-8') as fh:
        fh.write('arquivo\tcodec\tpixel\ttamanho\tfps\tquadros\tsegundos\n')
        fh.writelines('\t'.join(r) + '\n' for r in rows)
    print(f'{len(rows)} vídeos')


if __name__ == '__main__':
    main()
