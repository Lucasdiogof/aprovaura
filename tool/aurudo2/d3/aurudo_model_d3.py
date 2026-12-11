"""Aurudo D3: híbrido. Volumes rígidos (capacete, tronco com mochila, botas) vêm de uma malha image-to-3D
(Hunyuan3D-2) e são presos às juntas do rig da D/D2; braços, mãos, pernas, rosto, anel e estrela continuam
procedurais e animáveis. As cores da malha vêm da ilustração original, projetada de frente.

Uso: blender -b --python aurudo_model_d3.py -- <saida.blend> <logo.png> <malha.glb> <arte.png>
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'd'))
import aurudo_model as M  # noqa: E402
import aurudo_model_d2 as M2  # noqa: E402

HELMET_TOP = M2.HC[2] + 0.60  # topo do capacete da D2 (altura alvo)

# peças da D2 substituídas pela malha
REPLACED = ('helmet', 'frame', 'ear.', 'earcup.', 'earcap.', 'torso', 'hem', 'hood', 'backpack', 'strap.',
            'logo', 'boot.', 'toe.', 'sole.', 'collar')


def import_mesh(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    obs = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.active_object
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    dec = o.modifiers.new('dec', 'DECIMATE')
    dec.ratio = min(1.0, 220000 / max(1, len(o.data.polygons)))
    bpy.ops.object.modifier_apply(modifier='dec')
    return o


def fit(o):
    """Escala e posiciona: sola em z=0, topo do capacete (região central) na altura da D2, centro em x/y."""
    vs = [v.co.copy() for v in o.data.vertices]
    zmin = min(v.z for v in vs)
    zmax = max(v.z for v in vs)
    w = max(v.x for v in vs) - min(v.x for v in vs)
    head = [v for v in vs if v.z > zmax - 0.45 * (zmax - zmin)]
    cx = sorted(v.x for v in head)[len(head) // 2]
    top = max(v.z for v in head if abs(v.x - cx) < 0.12 * w)
    s = HELMET_TOP / (top - zmin)
    ys = sorted(v.y for v in head if abs(v.x - cx) < 0.25 * w)
    cy = ys[len(ys) // 2]
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - cx) * s, (v.co.y - cy) * s, (v.co.z - zmin) * s))
    o.data.update()


def project_art(o, art_path):
    """UV de projeção frontal alinhada à silhueta: a ilustração vira a textura de cor."""
    from bpy_extras.image_utils import load_image
    img = load_image(art_path)
    px = list(img.pixels)
    W, H = img.size
    xs, ys = [], []
    for j in range(0, H, 2):
        for i in range(0, W, 2):
            if px[4 * (j * W + i) + 3] > 0.5:
                xs.append(i)
                ys.append(j)
    u0, u1, v0, v1 = min(xs) / W, max(xs) / W, min(ys) / H, max(ys) / H
    vs = o.data.vertices
    x0, x1 = min(v.co.x for v in vs), max(v.co.x for v in vs)
    z0, z1 = min(v.co.z for v in vs), max(v.co.z for v in vs)
    uv = o.data.uv_layers.new(name='art')
    for loop in o.data.loops:
        c = vs[loop.vertex_index].co
        uv.data[loop.index].uv = (u0 + (c.x - x0) / (x1 - x0) * (u1 - u0), v0 + (c.z - z0) / (z1 - z0) * (v1 - v0))
    m = bpy.data.materials.new('art')
    m.use_nodes = True
    n = m.node_tree.nodes
    b = n['Principled BSDF']
    tex = n.new('ShaderNodeTexImage')
    tex.image = img
    tex.extension = 'EXTEND'
    # onde a arte é transparente ou a face não olha para a frente, cai no branco-lilás do traje
    geo = n.new('ShaderNodeTexCoord')  # normal no espaço do objeto: acompanha o giro do rig
    sep = n.new('ShaderNodeSeparateXYZ')
    m.node_tree.links.new(geo.outputs['Normal'], sep.inputs[0])
    facing = n.new('ShaderNodeMapRange')
    facing.inputs['From Min'].default_value = 0.05
    facing.inputs['From Max'].default_value = -0.45
    m.node_tree.links.new(sep.outputs['Y'], facing.inputs['Value'])
    fac = n.new('ShaderNodeMath')
    fac.operation = 'MULTIPLY'
    m.node_tree.links.new(facing.outputs['Result'], fac.inputs[0])
    m.node_tree.links.new(tex.outputs['Alpha'], fac.inputs[1])
    mix = n.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.inputs[6].default_value = M2.WHITE
    m.node_tree.links.new(fac.outputs[0], mix.inputs['Factor'])
    m.node_tree.links.new(tex.outputs['Color'], mix.inputs[7])
    m.node_tree.links.new(mix.outputs[2], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.3
    b.inputs['Coat Weight'].default_value = 0.7
    b.inputs['Coat Roughness'].default_value = 0.1
    m.node_tree.links.new(mix.outputs[2], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 0.12
    o.data.materials.append(m)


def split(o, joints):
    """Recorta a malha em peças rígidas por região e prende cada uma à junta correspondente."""
    hc = Vector(M2.HC)

    def region(c):
        if c.z > 1.02:
            d = ((c.x / 0.80) ** 2 + ((c.y - hc.y) / 0.72) ** 2 + ((c.z - hc.z) / 0.70) ** 2)
            return 'head' if d < 1.0 else None
        if 0.42 < c.z <= 1.02 and abs(c.x) < 0.40 and c.y < 0.62:
            return 'chest'
        if c.z < 0.24 and abs(c.x) < 0.55:
            return 'ankle.L' if c.x < 0 else 'ankle.R'
        return None

    parts = {}
    for key in ('head', 'chest', 'ankle.L', 'ankle.R'):
        p = o.copy()
        p.data = o.data.copy()
        p.name = f'd3_{key}'
        bpy.context.scene.collection.objects.link(p)
        bm = bmesh.new()
        bm.from_mesh(p.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if region(f.calc_center_median()) != key], context='FACES')
        bm.to_mesh(p.data)
        bm.free()
        if key == 'chest':  # mochila (atrás) em roxo
            p.data.materials.append(bpy.data.materials['pack'])
        for f in p.data.polygons:
            f.use_smooth = True
            if key == 'chest' and f.center.y > 0.30:
                f.material_index = 1
        M.attach(p, joints[key])
        parts[key] = p
    bpy.data.objects.remove(o)
    return parts


def build(logo, mesh_path, art):
    joints = M2.build(logo)
    for ob in list(bpy.data.objects):
        if ob.name.startswith(REPLACED) and ob.type == 'MESH' or ob.type == 'CURVE' and ob.name == 'frame':
            ob.hide_render = True
            ob.hide_viewport = True
    o = import_mesh(mesh_path)
    fit(o)
    project_art(o, art)
    split(o, joints)
    # visor procedural para frente, dentro da abertura do capacete da malha
    v = bpy.data.objects['visor']
    v.location.y += 0.16
    return joints


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:]
    out, logo, mesh_path, art = (os.path.abspath(a) for a in argv[:4])
    build(logo, mesh_path, art)
    bpy.ops.file.pack_all()  # textura da arte dentro do .blend
    bpy.ops.wm.save_as_mainfile(filepath=out)
