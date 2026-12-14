"""Copia o motor (aurudo.js + rig/) para um projeto HyperFrames: <projeto>/assets/aurudo-engine/.

Uso: python tools/sync.py ../video-enem ../aurudo-engine/demo
"""
import os, shutil, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for proj in sys.argv[1:]:
    dst = os.path.join(os.path.abspath(proj), 'assets', 'aurudo-engine')
    os.makedirs(os.path.join(dst, 'rig'), exist_ok=True)
    shutil.copy2(os.path.join(ROOT, 'aurudo.js'), dst)
    for f in os.listdir(os.path.join(ROOT, 'rig')):
        if f.endswith(('.webp', '.js', '.json')):
            shutil.copy2(os.path.join(ROOT, 'rig', f), os.path.join(dst, 'rig', f))
    print('ok ->', dst)
