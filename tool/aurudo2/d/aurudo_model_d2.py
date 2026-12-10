"""Aurudo D2: mesmo rig e mesmas juntas da D, com modelo e materiais fiéis à ilustração.

Só a geometria, os materiais e a luz mudam; `aurudo_anim.py` roda sem alteração.
Uso: blender -b --python aurudo_model_d2.py -- <saida.blend> <logo.png>
"""

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aurudo_model as M  # noqa: E402
from aurudo_model import P, attach, ellipsoid, joint, rbox, shade, torus  # noqa: E402

WHITE = (0.94, 0.93, 1.0, 1)
PURPLE = (0.40, 0.10, 1.0, 1)
VIOLET_DARK = (0.16, 0.04, 0.55, 1)
NAVY = (0.015, 0.015, 0.06, 1)
SOLE = (0.10, 0.18, 1.0, 1)
HC = (0, 0, 1.52)  # centro visual do capacete (a junta da cabeça continua em P['head_c'])


def mat(name, color, rough=0.3, coat=0.7, emit=0.0, sss=0.0):
    m = M.mat_plastic(name, color, rough=rough, coat=coat, emit=color if emit else None, emit_strength=emit)
    b = m.node_tree.nodes['Principled BSDF']
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (0.6, 0.5, 1.0)
        b.inputs['Subsurface Scale'].default_value = 0.03
    return m


def superellipse_curve(name, center, rx, rz, depth, power=2.6, n=96):
    """Tubo arredondado em volta da abertura do visor (moldura do capacete)."""
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = depth
    cu.bevel_resolution = 8
    sp = cu.splines.new('POLY')
    sp.points.add(n - 1)
    for i in range(n):
        a = 2 * math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        x = rx * math.copysign(abs(c) ** (2 / power), c)
        z = rz * math.copysign(abs(s) ** (2 / power), s)
        sp.points[i].co = (x, 0, z, 1)
    sp.use_cyclic_u = True
    o = bpy.data.objects.new(name, cu)
    bpy.context.scene.collection.objects.link(o)
    o.location = center
    return o


def prism_cutter(center, rx, rz, depth, power=2.6, n=96):
    """Prisma de seção superelíptica (profundidade em Y) para abrir o capacete."""
    import bmesh
    bm = bmesh.new()
    rings = []
    for y in (-depth / 2, depth / 2):
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n
            c, s_ = math.cos(a), math.sin(a)
            ring.append(bm.verts.new((rx * math.copysign(abs(c) ** (2 / power), c), y,
                                      rz * math.copysign(abs(s_) ** (2 / power), s_))))
        rings.append(ring)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new('cutter')
    bm.to_mesh(me)
    o = bpy.data.objects.new('cutter', me)
    bpy.context.scene.collection.objects.link(o)
    o.location = center
    return o


def visor_rim_emission(m):
    """Brilho azul-violeta nas bordas do vidro (fresnel), como na ilustração."""
    t = m.node_tree
    n = t.nodes
    out = n['Material Output']
    bsdf = n['Principled BSDF']
    lw = n.new('ShaderNodeLayerWeight')
    lw.inputs['Blend'].default_value = 0.35
    pw = n.new('ShaderNodeMath')
    pw.operation = 'POWER'
    pw.inputs[1].default_value = 2.2
    t.links.new(lw.outputs['Facing'], pw.inputs[0])
    sc = n.new('ShaderNodeMath')
    sc.operation = 'MULTIPLY'
    sc.inputs[1].default_value = 1.6
    t.links.new(pw.outputs[0], sc.inputs[0])
    em = n.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (0.30, 0.38, 1.0, 1)
    t.links.new(sc.outputs[0], em.inputs['Strength'])
    add = n.new('ShaderNodeAddShader')
    t.links.new(bsdf.outputs[0], add.inputs[0])
    t.links.new(em.outputs[0], add.inputs[1])
    t.links.new(add.outputs[0], out.inputs['Surface'])


def ring_material():
    m = M.ring_material()
    n = m.node_tree.nodes
    ramp = next(x for x in n if x.type == 'VALTORGB').color_ramp
    ramp.elements[0].color = (0.80, 0.22, 1.0, 1)
    ramp.elements[1].color = (0.18, 0.80, 1.0, 1)
    mid = ramp.elements.new(0.5)
    mid.color = (0.36, 0.36, 1.0, 1)
    next(x for x in n if x.type == 'EMISSION').inputs['Strength'].default_value = 2.6
    next(x for x in n if x.type == 'MIX_SHADER').inputs['Fac'].default_value = 0.97
    return m


def capsule(name, a, b, r, mat_):
    """Cápsula entre os pontos a e b (braços sem emenda)."""
    import mathutils
    va, vb = mathutils.Vector(a), mathutils.Vector(b)
    mid = (va + vb) / 2
    length = (vb - va).length
    o = ellipsoid(name, tuple(mid), (r, r, length / 2 + r * 0.9), mat_)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = (vb - va).to_track_quat('Z', 'Y')
    return o


def build(logo_png):
    M.reset()
    sc = bpy.context.scene
    white = mat('white', WHITE, rough=0.32, coat=0.8, sss=0.12)
    purple = mat('purple', PURPLE, rough=0.28, coat=0.8, emit=0.18)
    vdark = mat('violet_dark', VIOLET_DARK, rough=0.35, coat=0.6, emit=0.1)
    navy = mat('navy', NAVY, rough=0.5, coat=0.2)
    sole = mat('sole', SOLE, rough=0.22, coat=0.9, emit=0.35)
    pack = mat('pack', (0.30, 0.07, 0.85, 1), rough=0.38, coat=0.5, emit=0.08)
    M.FACE_UNIT = 0.40
    visor = M.face_material()
    visor.node_tree.nodes['glow'].outputs[0].default_value = 9.0
    visor_rim_emission(visor)
    ringm = ring_material()

    root = joint('root', (0, 0, 0))
    hips = joint('hips', P['hips'], root)
    chest = joint('chest', P['chest'], hips)
    neck = joint('neck', P['neck'], chest)
    head = joint('head', P['head_c'], neck)

    # ---- cabeça: casca redonda com abertura, moldura grossa e visor rebaixado ----
    vz = HC[2] - 0.05
    vrx, vrz = 0.55, 0.40
    helmet = ellipsoid('helmet', HC, (0.74, 0.64, 0.60), white, segs=64)
    cut = prism_cutter((0, -0.62, vz), vrx, vrz, 0.7)
    bo = helmet.modifiers.new('cut', 'BOOLEAN')
    bo.object = cut
    bo.operation = 'DIFFERENCE'
    helmet.modifiers.move(len(helmet.modifiers) - 1, 0)
    cut.hide_render = True
    cut.hide_viewport = True
    attach(helmet, head)
    attach(cut, head)
    frame = superellipse_curve('frame', (0, -0.50, vz), vrx + 0.02, vrz + 0.02, 0.065)
    frame.data.materials.append(white)
    frame.rotation_euler = (math.radians(-6), 0, 0)
    attach(frame, head)
    v = rbox('visor', (0, -0.30, vz), (1.14, 0.70, 0.86), 0.34, visor)
    cast = v.modifiers.new('cast', 'CAST')
    cast.factor = 0.62
    v.modifiers.move(len(v.modifiers) - 1, 1)
    attach(v, head)
    # orelhas de gato e fones
    for s in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=0.23, radius2=0.08, depth=0.26,
                                        location=(s * 0.46, 0.12, HC[2] + 0.44),
                                        rotation=(math.radians(-18), s * math.radians(34), 0))
        ear = bpy.context.active_object
        ear.name = f'ear.{s}'
        ear.scale = (1.0, 0.6, 1.0)
        shade(ear, purple, subsurf=2)
        attach(ear, head)
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.22, depth=0.14,
                                            location=(s * 0.73, 0.04, HC[2] - 0.04), rotation=(0, math.pi / 2, 0))
        cup = bpy.context.active_object
        cup.name = f'earcup.{s}'
        bv = cup.modifiers.new('bevel', 'BEVEL')
        bv.width = 0.05
        bv.segments = 6
        shade(cup, purple, subsurf=1)
        attach(cup, head)
        inner = ellipsoid(f'earcap.{s}', (s * 0.81, 0.04, HC[2] - 0.04), (0.04, 0.12, 0.12), vdark)
        attach(inner, head)
    ring_pivot = joint('ring', P['head_c'], head)
    ring = torus('ring_mesh', (HC[0], HC[1], HC[2] - 0.08), 1.08, 0.048, ringm,
                 rot=(math.radians(14), math.radians(-12), 0))
    ring.scale = (1.0, 0.42, 1.0)
    attach(ring, ring_pivot)
    star = joint('star', (0.86, -0.10, HC[2] + 0.48), ring_pivot)
    bpy.ops.mesh.primitive_circle_add(vertices=8, radius=0.13, fill_type='NGON', location=star.location,
                                      rotation=(math.pi / 2, 0, 0))
    so = bpy.context.active_object
    so.name = 'star_mesh'
    for i, vtx in enumerate(so.data.vertices):
        if i % 2:
            vtx.co *= 0.26
    so.data.materials.append(M.mat_plastic('star', (0.55, 0.7, 1, 1), emit=(0.55, 0.62, 1, 1), emit_strength=7))
    attach(so, star)

    # ---- tronco: moletom com capuz, gola de traje e mochila ----
    tor = ellipsoid('torso', (0, 0, 0.74), (0.44, 0.33, 0.31), white)
    attach(tor, chest)
    hem = torus('hem', (0, 0, 0.52), 0.33, 0.065, white)
    hem.scale = (1.05, 0.80, 1)
    attach(hem, chest)
    collar = torus('collar', (0, 0, 0.99), 0.20, 0.055, vdark)
    collar.scale = (1.0, 0.92, 1.0)
    attach(collar, chest)
    hood = torus('hood', (0, 0.05, 1.0), 0.27, 0.095, white, rot=(0.35, 0, 0))
    hood.scale = (1.05, 0.92, 1.0)
    attach(hood, chest)
    bp = rbox('backpack', (0, 0.32, 0.80), (0.92, 0.30, 0.56), 0.15, pack)
    attach(bp, chest)
    lid = rbox('backpack_lid', (0, 0.42, 0.98), (0.56, 0.20, 0.16), 0.07, vdark)
    attach(lid, chest)
    for s_ in (-1, 1):
        st = torus(f'strap.{s_}', (s_ * 0.26, 0.02, 0.86), 0.19, 0.04, pack, rot=(0, math.pi / 2, 0))
        st.scale = (1.0, 1.15, 1.0)
        attach(st, chest)
    bpy.ops.mesh.primitive_plane_add(size=0.32, location=(0, -0.36, 0.75), rotation=(math.pi / 2, 0, 0))
    lg = bpy.context.active_object
    lg.name = 'logo'
    lg.data.materials.append(M.logo_material(logo_png))
    sw = lg.modifiers.new('wrap', 'SHRINKWRAP')
    sw.target = tor
    sw.offset = 0.004
    sw.wrap_method = 'NEAREST_SURFACEPOINT'
    lgsub = lg.modifiers.new('sub', 'SUBSURF')
    lgsub.subdivision_type = 'SIMPLE'
    lgsub.levels = lgsub.render_levels = 4
    lg.modifiers.move(1, 0)
    attach(lg, chest)

    sh = rbox('shorts', (0, 0, 0.45), (0.70, 0.46, 0.24), 0.11, navy)
    attach(sh, hips)

    joints = {'root': root, 'hips': hips, 'chest': chest, 'neck': neck, 'head': head, 'ring': ring_pivot,
              'star': star}

    for s, side in ((-1, 'L'), (1, 'R')):
        sx = s * P['shoulder_x']
        sz = P['shoulder_z']
        shoulder = joint(f'shoulder.{side}', (sx, 0, sz), chest)
        ez = sz - P['upper_len']
        ex = sx + s * 0.03
        sb = ellipsoid(f'shoulderball.{side}', (sx + s * 0.02, 0, sz - 0.02), (0.155, 0.155, 0.155), white)
        attach(sb, shoulder)
        up = capsule(f'upper.{side}', (sx + s * 0.02, 0, sz - 0.04), (ex, 0, ez), 0.145, white)
        attach(up, shoulder)
        elbow = joint(f'elbow.{side}', (ex, 0, ez), shoulder)
        wz = ez - P['fore_len']
        eb = ellipsoid(f'elbowball.{side}', (ex, 0, ez), (0.14, 0.14, 0.14), white)
        attach(eb, elbow)
        fo = capsule(f'fore.{side}', (ex, 0, ez), (ex, 0, wz + 0.03), 0.138, white)
        attach(fo, elbow)
        wrist = joint(f'wrist.{side}', (ex, 0, wz), elbow)
        cuff = torus(f'cuff.{side}', (ex, 0, wz + 0.03), 0.105, 0.026, vdark)
        attach(cuff, elbow)
        palm = ellipsoid(f'palm.{side}', (ex, -0.005, wz - 0.075), (0.135, 0.115, 0.12), white)
        attach(palm, wrist)
        joints.update({f'shoulder.{side}': shoulder, f'elbow.{side}': elbow, f'wrist.{side}': wrist})
        for k, fx in enumerate((-0.058, 0.0, 0.058)):
            fb = joint(f'finger{k}.{side}', (ex + fx, -0.015, wz - 0.14), wrist)
            fm = ellipsoid(f'fingerm{k}.{side}', (ex + fx, -0.015, wz - 0.175), (0.048, 0.05, 0.062), white)
            attach(fm, fb)
            joints[f'finger{k}.{side}'] = fb
        tb = joint(f'thumb.{side}', (ex - s * 0.08, -0.04, wz - 0.06), wrist)
        tm = ellipsoid(f'thumbm.{side}', (ex - s * 0.115, -0.05, wz - 0.09), (0.045, 0.045, 0.06), white,
                       rot=(0, s * -0.6, 0))
        attach(tm, tb)
        joints[f'thumb.{side}'] = tb

        hx = s * P['hip_x']
        hipj = joint(f'hip.{side}', (hx, 0, 0.42), hips)
        th = ellipsoid(f'thigh.{side}', (hx, 0, 0.35), (0.16, 0.16, 0.12), navy)
        attach(th, hipj)
        kz = 0.42 - P['thigh_len']
        knee = joint(f'knee.{side}', (hx, 0, kz), hipj)
        shin = ellipsoid(f'shin.{side}', (hx, 0, kz - 0.04), (0.165, 0.165, 0.12), white)
        attach(shin, knee)
        az = 0.06
        ankle = joint(f'ankle.{side}', (hx, 0, az + 0.06), knee)
        boot = ellipsoid(f'boot.{side}', (hx + s * 0.03, -0.07, az + 0.11), (0.23, 0.31, 0.15), white)
        attach(boot, ankle)
        toe = ellipsoid(f'toe.{side}', (hx + s * 0.03, -0.24, az + 0.08), (0.19, 0.16, 0.11), white)
        attach(toe, ankle)
        so_ = ellipsoid(f'sole.{side}', (hx + s * 0.03, -0.09, 0.045), (0.245, 0.34, 0.05), sole)
        attach(so_, ankle)
        joints.update({f'hip.{side}': hipj, f'knee.{side}': knee, f'ankle.{side}': ankle})

    M.setup_scene(sc)
    lights(sc)
    return joints


def lights(sc):
    """Luz de estúdio de personagem: key suave e rims coloridos fortes (roxo à esquerda, azul à direita)."""
    L = bpy.data.lights
    L['key'].energy = 150
    L['fill'].energy = 45
    L['rim_l'].energy = 2200
    bpy.data.objects['rim_l'].location = (-3.4, 1.6, 2.2)
    bpy.data.objects['rim_r'].location = (3.4, 1.6, 2.2)
    L['rim_l'].color = (0.62, 0.25, 1.0)
    L['rim_r'].energy = 1900
    from mathutils import Vector
    for nm in ('rim_l', 'rim_r'):
        o = bpy.data.objects[nm]
        o.rotation_euler = (Vector((0, 0, 1.0)) - o.location).to_track_quat('-Z', 'Y').to_euler()
    L['rim_r'].color = (0.22, 0.55, 1.0)
    for attr, val in (('use_raytracing', True), ('use_shadows', True)):
        if hasattr(sc.eevee, attr):
            setattr(sc.eevee, attr, val)
    bg = sc.world.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (0.70, 0.62, 1.0, 1)
    bg.inputs['Strength'].default_value = 0.22


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = os.path.abspath(argv[0] if argv else 'aurudo_d2.blend')
    logo = os.path.abspath(argv[1] if len(argv) > 1 else 'logo.png')
    build(logo)
    bpy.ops.wm.save_as_mainfile(filepath=out)
