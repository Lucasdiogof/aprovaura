"""Render de uma pose estática para comparar com a referência."""
import sys, bpy
argv = sys.argv[sys.argv.index('--') + 1:]
bpy.context.scene.render.filepath = argv[0]
bpy.ops.render.render(write_still=True)
