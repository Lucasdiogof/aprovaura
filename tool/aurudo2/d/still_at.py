"""Assa um clipe e renderiza quadros escolhidos (folha de contato)."""
import os, sys, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aurudo_anim as A
argv = sys.argv[sys.argv.index('--') + 1:]
clip, out, frames = argv[0], argv[1], [int(x) for x in argv[2].split(',')]
A.bake(clip)
sc = bpy.context.scene
sc.render.resolution_percentage = 50
for f in frames:
    sc.frame_set(f)
    sc.render.filepath = os.path.join(out, f'{clip}_{f:04d}.png')
    bpy.ops.render.render(write_still=True)
