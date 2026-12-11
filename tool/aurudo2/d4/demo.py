"""Demonstração curta de um clipe num trecho: blender -b <m>.blend --python ../d/glow.py --python demo.py -- <clipe> <ini> <fim> <pasta>"""
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'd'))
import aurudo_anim as A  # noqa: E402

clip, f0, f1, out = sys.argv[sys.argv.index('--') + 1:][:4]
A.bake(clip)
sc = bpy.context.scene
sc.frame_start, sc.frame_end = int(f0), int(f1)
sc.camera.data.lens = 100
sc.render.filepath = os.path.join(os.path.abspath(out), 'frame_')
bpy.ops.render.render(animation=True)
