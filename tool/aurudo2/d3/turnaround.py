"""Renderiza o personagem na pose de repouso em várias vistas (PNG RGBA).

Uso: blender -b <modelo>.blend [--python ../d/glow.py] --python turnaround.py -- <pasta> [vista=graus ...]
Padrão: frente=0, 3-4=-30, lado=-90, costas=180 (giro da raiz; a câmera é a do modelo).
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'd'))
import aurudo_anim as A  # noqa: E402

argv = sys.argv[sys.argv.index('--') + 1:]
out = os.path.abspath(argv[0])
views = [a.split('=') for a in argv[1:]] or [('frente', 0), ('3-4', -30), ('lado', -90), ('costas', 180)]
os.makedirs(out, exist_ok=True)
rig = A.Rig()
sc = bpy.context.scene
for name, deg in views:
    pose = A.merge(A.life(0.0, 0.0, 6.0), {'root.rz': math.radians(float(deg))})
    rig.set(pose, A.stance_feet(rig, pose['root.rz']))
    sc.render.filepath = os.path.join(out, f'{name}.png')
    bpy.ops.render.render(write_still=True)
