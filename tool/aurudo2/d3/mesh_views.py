"""Renderiza uma malha (glb/obj) em 4 vistas (frente, 3/4, lado, costas) numa folha só.

Uso: blender -b --python mesh_views.py -- <malha> <saida.png> [--clay]  (FRONT_RZ=graus gira a malha)
Gera <saida>_<k>_<vista>.png; junte com sheet.py.
--clay ignora as cores de vértice e usa material de argila (para avaliar só a forma).
"""
import math
import os
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index('--') + 1:]
src, out = argv[0], argv[1]
clay = '--clay' in argv
bpy.ops.wm.read_factory_settings(use_empty=True)
if src.endswith('.obj'):
    bpy.ops.wm.obj_import(filepath=src)
else:
    bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
for o in meshes:
    for p in o.data.polygons:
        p.use_smooth = True
# corrige eixos da malha gerada: FIX="z:-90,y:90" (graus, aplicados em ordem, no mundo)
from mathutils import Matrix  # noqa: E402
for step in filter(None, os.environ.get('FIX', '').split(',')):
    ax, deg = step.split(':')
    R = Matrix.Rotation(math.radians(float(deg)), 4, ax.upper())
    for o in meshes:
        o.matrix_world = R @ o.matrix_world
bpy.context.view_layer.update()
# enquadra: centro e altura da caixa
pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
center = (lo + hi) / 2
size = max(hi - lo)
pivot = bpy.data.objects.new('pivot', None)
bpy.context.scene.collection.objects.link(pivot)
pivot.location = center
for o in meshes:
    o.parent = pivot
    o.matrix_parent_inverse = pivot.matrix_world.inverted()
m = bpy.data.materials.new('m')
m.use_nodes = True
b = m.node_tree.nodes['Principled BSDF']
b.inputs['Roughness'].default_value = 0.45
if clay:
    b.inputs['Base Color'].default_value = (0.8, 0.78, 0.85, 1)
else:
    attr = m.node_tree.nodes.new('ShaderNodeVertexColor')
    m.node_tree.links.new(attr.outputs['Color'], b.inputs['Base Color'])
for o in meshes:
    o.data.materials.clear()
    o.data.materials.append(m)

sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x = sc.render.resolution_y = 512
sc.render.film_transparent = False
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w')
sc.world = w
w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.93, 0.92, 0.97, 1)
w.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.8
for name, loc, e in (('key', (-3, -4, 4), 900), ('rim', (3, 3, 3), 500)):
    d = bpy.data.lights.new(name, 'AREA')
    d.energy = e * size * size / 4
    d.size = 3
    lo_ = bpy.data.objects.new(name, d)
    sc.collection.objects.link(lo_)
    lo_.location = center + Vector(loc) * size / 2
    lo_.rotation_euler = (center - lo_.location).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
cam.data.type = 'ORTHO'
cam.data.ortho_scale = size * 1.15
sc.collection.objects.link(cam)
sc.camera = cam
cam.location = center + Vector((0, -size * 3, 0))
cam.rotation_euler = (math.pi / 2, 0, 0)

base_rz = float(os.environ.get('FRONT_RZ', '0'))
for k, (label, deg) in enumerate((('frente', 0), ('3-4', -35), ('lado', -90), ('costas', 180))):
    pivot.rotation_euler = (0, 0, math.radians(base_rz + deg))
    sc.render.filepath = f'{out[:-4]}_{k}_{label}.png'
    bpy.ops.render.render(write_still=True)
