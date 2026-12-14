"""Tira de quadros em alta resolução: python tools/lab.py walk 0.9 1.95 10 [scale] -> caminho do PNG."""
import json, os, subprocess, sys, glob
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
s, a, b, n = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), int(sys.argv[4])
sc = float(sys.argv[5]) if len(sys.argv) > 5 else 0.36
dbg = sys.argv[6] if len(sys.argv) > 6 else ''
lab = os.path.join(ROOT, 'lab')
subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'sync.py'), lab], check=True, capture_output=True)
open(os.path.join(lab, 'lab-config.js'), 'w').write('window.LAB = ' + json.dumps({'s': s, 'from': a, 'to': b, 'n': n, 'scale': sc, 'dbg': dbg}) + ';\n')
out = os.path.join(lab, 'out', s)
subprocess.run('npx hyperframes snapshot --at 0.5 --no-end --zoom-scale 1 -o "%s"' % out, cwd=lab, shell=True, check=True, capture_output=True)
print(sorted(glob.glob(os.path.join(out, '*.png')))[0])
