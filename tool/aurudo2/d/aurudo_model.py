"""Aurudo D: modelo 3D articulado, construído por script no Blender.

Cada articulação é um Empty com rotação zero na pose de repouso; as peças são rígidas e
filhas da junta. O rosto é procedural (shader no visor) e animável por valores de nó.
Uso: blender -b --python aurudo_model.py -- <saida.blend>
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

# Unidade: altura total ~2.0; frente do personagem = -Y; chão em z=0.
P = {
    'head_c': (0, 0, 1.47),
    'helmet': (0.64, 0.56, 0.50),  # semi-eixos x, y, z
    'visor': (1.04, 0.62, 0.74),
    'visor_c': (0, -0.29, 1.44),
    'neck': (0, 0, 1.02),
    'chest': (0, 0, 0.86),
    'hips': (0, 0, 0.55),
    'torso': (0.39, 0.29, 0.28),
    'shoulder_x': 0.37,
    'shoulder_z': 0.95,
    'upper_len': 0.20,
    'fore_len': 0.18,
    'hip_x': 0.21,
    'thigh_len': 0.16,
    'shin_len': 0.24,
}

WHITE = (0.93, 0.93, 0.98, 1)
PURPLE = (0.34, 0.12, 0.92, 1)
NAVY = (0.02, 0.02, 0.07, 1)
SOLE = (0.16, 0.10, 0.85, 1)
PACK = (0.22, 0.07, 0.62, 1)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat_plastic(name, color, rough=0.28, coat=0.6, emit=None, emit_strength=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = color
    b.inputs['Roughness'].default_value = rough
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = 0.12
    if emit:
        b.inputs['Emission Color'].default_value = emit
        b.inputs['Emission Strength'].default_value = emit_strength
    return m


def shade(obj, mat, subsurf=2, smooth=True):
    obj.data.materials.append(mat)
    if subsurf:
        mod = obj.modifiers.new('sub', 'SUBSURF')
        mod.levels = subsurf
        mod.render_levels = subsurf
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj


def ellipsoid(name, center, radii, mat, rot=(0, 0, 0), segs=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, location=center, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = radii
    return shade(o, mat, subsurf=1)


def rbox(name, center, size, radius, mat, rot=(0, 0, 0)):
    """Caixa arredondada: cubo com bevel e subdivisão."""
    bpy.ops.mesh.primitive_cube_add(location=center, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bv = o.modifiers.new('bevel', 'BEVEL')
    bv.width = radius
    bv.segments = 6
    bv.limit_method = 'NONE'
    return shade(o, mat, subsurf=1)


def torus(name, center, major, minor, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(location=center, rotation=rot, major_radius=major, minor_radius=minor,
                                     major_segments=64, minor_segments=16)
    o = bpy.context.active_object
    o.name = name
    return shade(o, mat, subsurf=0)


def joint(name, loc, parent=None):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.06
    e.empty_display_type = 'SPHERE'
    bpy.context.scene.collection.objects.link(e)
    e.location = loc
    e.rotation_mode = 'XYZ'
    if parent:
        bpy.context.view_layer.update()
        e.parent = parent
        e.matrix_parent_inverse = parent.matrix_world.inverted()
    bpy.context.view_layer.update()
    return e


def attach(obj, j):
    bpy.context.view_layer.update()
    obj.parent = j
    obj.matrix_parent_inverse = j.matrix_world.inverted()


# ---------- rosto procedural ----------

class NodeMath:
    def __init__(self, tree):
        self.t = tree
        self.n = tree.nodes
        self.l = tree.links

    def _sock(self, v):
        if isinstance(v, (int, float)):
            node = self.n.new('ShaderNodeValue')
            node.outputs[0].default_value = float(v)
            return node.outputs[0]
        return v

    def op(self, op, a, b=None, c=None):
        node = self.n.new('ShaderNodeMath')
        node.operation = op
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            s = self._sock(v)
            self.l.new(s, node.inputs[i])
        return node.outputs[0]

    def value(self, name, v):
        node = self.n.new('ShaderNodeValue')
        node.name = name
        node.label = name
        node.outputs[0].default_value = v
        return node.outputs[0]

    def add(self, a, b): return self.op('ADD', a, b)
    def sub(self, a, b): return self.op('SUBTRACT', a, b)
    def mul(self, a, b): return self.op('MULTIPLY', a, b)
    def div(self, a, b): return self.op('DIVIDE', a, b)
    def mix(self, a, b, t): return self.add(a, self.mul(self.sub(b, a), t))

    def length(self, x, y):
        return self.op('SQRT', self.add(self.mul(x, x), self.mul(y, y)))

    def soft(self, d, edge, w=0.03):
        # 1 dentro (d < edge), 0 fora, borda suave
        return self.op('SUBTRACT', 1.0, self.smooth(self.sub(edge, w), self.add(edge, w), d))

    def smooth(self, e0, e1, x):
        node = self.n.new('ShaderNodeMapRange')
        node.interpolation_type = 'SMOOTHSTEP'
        self.l.new(self._sock(x), node.inputs['Value'])
        self.l.new(self._sock(e0), node.inputs['From Min'])
        self.l.new(self._sock(e1), node.inputs['From Max'])
        return node.outputs['Result']


FACE_UNIT = 0.45

FACE_PARAMS = {
    'eye_open': 1.0,  # 0 fechado (piscada)
    'happy': 1.0,  # 0 olho oval, 1 olho em arco ^^
    'look_x': 0.0,
    'look_y': 0.0,
    'lid': 0.0,  # pálpebra superior baixando (compreensivo/sonolento)
    'lid_tilt': 0.0,  # >0: cantos internos sobem (preocupado/empático)
    'smile': 0.6,  # largura do sorriso
    'mouth_open': 0.0,
    'glow': 9.0,
}


def face_material():
    m = bpy.data.materials.new('visor')
    m.use_nodes = True
    t = m.node_tree
    n = t.nodes
    bsdf = n['Principled BSDF']
    bsdf.inputs['Base Color'].default_value = (0.002, 0.002, 0.008, 1)
    bsdf.inputs['Roughness'].default_value = 0.06
    bsdf.inputs['Coat Weight'].default_value = 1.0
    bsdf.inputs['Coat Roughness'].default_value = 0.03
    bsdf.inputs['Coat Tint'].default_value = (0.55, 0.45, 1.0, 1)
    bsdf.inputs['Specular IOR Level'].default_value = 0.3
    nm = NodeMath(t)
    p = {k: nm.value(k, v) for k, v in FACE_PARAMS.items()}
    tc = n.new('ShaderNodeTexCoord')
    sep = n.new('ShaderNodeSeparateXYZ')
    t.links.new(tc.outputs['Object'], sep.inputs[0])
    # Coordenadas do visor normalizadas (unidade = FACE_UNIT); frente = −Y.
    X = nm.div(sep.outputs[0], FACE_UNIT)
    Y = sep.outputs[1]
    Z = nm.div(sep.outputs[2], FACE_UNIT)
    front = nm.smooth(0.12, 0.22, nm.mul(Y, -1.0))

    def eye(side):
        cx = nm.add(side * 0.58, nm.mul(p['look_x'], 0.22))
        cz = nm.add(0.10, nm.mul(p['look_y'], 0.16))
        px = nm.sub(X, cx)
        pz = nm.sub(Z, cz)
        rz = nm.add(0.02, nm.mul(0.27, p['eye_open']))
        oval = nm.soft(nm.length(nm.div(px, 0.20), nm.div(pz, rz)), 1.0, 0.07)
        # pálpebra: linha inclinada que corta o topo do olho
        lid_line = nm.add(nm.mul(nm.sub(1.0, nm.mul(p['lid'], 1.6)), 0.28),
                          nm.mul(nm.mul(p['lid_tilt'], -side), nm.mul(px, 1.2)))
        oval = nm.mul(oval, nm.soft(nm.sub(pz, lid_line), 0.0, 0.03))
        # arco feliz (∩): anel centrado abaixo, só a metade de cima
        az = nm.add(pz, 0.08)
        r = nm.length(nm.div(px, 0.24), nm.div(az, 0.22))
        band = nm.soft(nm.op('ABSOLUTE', nm.sub(r, 1.0)), 0.17, 0.06)
        arc = nm.mul(band, nm.smooth(-0.04, 0.04, az))
        return nm.mix(oval, arc, p['happy'])

    eyes = nm.op('MAXIMUM', eye(-1), eye(1))
    # boca: arco ∪ pequeno; aberta vira elipse
    mz = nm.sub(Z, -0.36)
    sw = nm.add(0.03, nm.mul(0.13, p['smile']))
    mr = nm.length(nm.div(X, sw), nm.div(nm.sub(mz, 0.08), 0.10))
    m_arc = nm.mul(nm.soft(nm.op('ABSOLUTE', nm.sub(mr, 1.0)), 0.26, 0.08),
                   nm.smooth(-0.01, 0.03, nm.mul(mz, -1.0)))
    mo = nm.length(nm.div(X, nm.add(0.06, nm.mul(0.06, p['smile']))),
                   nm.div(nm.add(mz, 0.02), nm.add(0.01, nm.mul(0.11, p['mouth_open']))))
    mouth = nm.op('MAXIMUM', m_arc, nm.mul(nm.soft(mo, 1.0, 0.1), nm.smooth(0.0, 0.2, p['mouth_open'])))
    mask = nm.mul(nm.op('MAXIMUM', eyes, mouth), front)
    em = nm.mul(mask, p['glow'])
    t.links.new(em, bsdf.inputs['Emission Strength'])
    bsdf.inputs['Emission Color'].default_value = (0.78, 0.62, 1.0, 1)
    return m


def ring_material():
    m = bpy.data.materials.new('ring')
    m.use_nodes = True
    t = m.node_tree
    n = t.nodes
    n.remove(n['Principled BSDF'])
    out = n['Material Output']
    tc = n.new('ShaderNodeTexCoord')
    sep = n.new('ShaderNodeSeparateXYZ')
    t.links.new(tc.outputs['Object'], sep.inputs[0])
    grad = n.new('ShaderNodeValToRGB')
    grad.color_ramp.elements[0].color = (0.48, 0.20, 1.0, 1)
    grad.color_ramp.elements[1].color = (0.15, 0.75, 1.0, 1)
    mr = n.new('ShaderNodeMapRange')
    mr.inputs['From Min'].default_value = -0.7
    mr.inputs['From Max'].default_value = 0.7
    t.links.new(sep.outputs[0], mr.inputs['Value'])
    t.links.new(mr.outputs['Result'], grad.inputs['Fac'])
    em = n.new('ShaderNodeEmission')
    em.inputs['Strength'].default_value = 1.8
    t.links.new(grad.outputs['Color'], em.inputs['Color'])
    tr = n.new('ShaderNodeBsdfTransparent')
    mix = n.new('ShaderNodeMixShader')
    mix.inputs['Fac'].default_value = 0.92
    t.links.new(tr.outputs[0], mix.inputs[1])
    t.links.new(em.outputs[0], mix.inputs[2])
    t.links.new(mix.outputs[0], out.inputs['Surface'])
    return m


def logo_material(img_path):
    m = bpy.data.materials.new('logo')
    m.use_nodes = True
    t = m.node_tree
    n = t.nodes
    b = n['Principled BSDF']
    tex = n.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(img_path)
    tex.extension = 'CLIP'
    t.links.new(tex.outputs['Color'], b.inputs['Base Color'])
    t.links.new(tex.outputs['Alpha'], b.inputs['Alpha'])
    t.links.new(tex.outputs['Color'], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 0.35
    b.inputs['Roughness'].default_value = 0.4
    m.surface_render_method = 'BLENDED' if hasattr(m, 'surface_render_method') else None
    return m


def build(logo_png):
    reset()
    sc = bpy.context.scene
    white = mat_plastic('white', WHITE)
    purple = mat_plastic('purple', PURPLE, rough=0.3, emit=PURPLE, emit_strength=0.15)
    navy = mat_plastic('navy', NAVY, rough=0.55, coat=0.1)
    sole = mat_plastic('sole', SOLE, rough=0.25, emit=SOLE, emit_strength=0.25)
    pack = mat_plastic('pack', PACK, rough=0.45, coat=0.3)
    visor = face_material()
    ringm = ring_material()

    root = joint('root', (0, 0, 0))
    hips = joint('hips', P['hips'], root)
    chest = joint('chest', P['chest'], hips)
    neck = joint('neck', P['neck'], chest)
    head = joint('head', P['head_c'], neck)

    # cabeça
    h = ellipsoid('helmet', P['head_c'], P['helmet'], white)
    attach(h, head)
    vc = P['visor_c']
    v = rbox('visor', vc, P['visor'], 0.24, visor)
    cast = v.modifiers.new('cast', 'CAST')
    cast.factor = 0.35
    v.modifiers.move(len(v.modifiers) - 1, 1)
    attach(v, head)
    hc = P['head_c']
    for s in (-1, 1):
        e = ellipsoid(f'earcup.{s}', (s * 0.62, 0.04, hc[2] - 0.02), (0.08, 0.18, 0.18), purple, rot=(0, 0, 0))
        attach(e, head)
        ear = ellipsoid(f'ear.{s}', (s * 0.37, 0.10, hc[2] + 0.38), (0.10, 0.07, 0.13), purple,
                        rot=(0.15, s * -0.45, 0))
        attach(ear, head)
    ring_pivot = joint('ring', hc, head)
    ring = torus('ring_mesh', (hc[0], hc[1], hc[2] - 0.06), 1.0, 0.04, ringm, rot=(math.radians(16), math.radians(-11), 0))
    ring.scale = (1.0, 0.42, 1.0)
    attach(ring, ring_pivot)
    star = joint('star', (0.80, -0.10, hc[2] + 0.42), ring_pivot)
    bpy.ops.mesh.primitive_circle_add(vertices=8, radius=0.10, fill_type='NGON', location=star.location,
                                      rotation=(math.pi / 2, 0, 0))
    so = bpy.context.active_object
    so.name = 'star_mesh'
    for i, vtx in enumerate(so.data.vertices):
        if i % 2:
            vtx.co *= 0.28
    so.data.materials.append(mat_plastic('star', (0.5, 0.75, 1, 1), emit=(0.55, 0.8, 1, 1), emit_strength=6))
    attach(so, star)

    # tronco (moletom)
    tor = ellipsoid('torso', (0, 0, 0.74), P['torso'], white)
    attach(tor, chest)
    hem = torus('hem', (0, 0, 0.53), 0.30, 0.06, white)
    hem.scale = (1.05, 0.78, 1)
    attach(hem, chest)
    hood = torus('hood', (0, 0.03, 1.0), 0.23, 0.075, white, rot=(0.3, 0, 0))
    hood.scale = (1.0, 0.9, 1.0)
    attach(hood, chest)
    bp = rbox('backpack', (0, 0.30, 0.78), (0.52, 0.22, 0.42), 0.09, pack)
    attach(bp, chest)
    for s_ in (-1, 1):
        st = torus(f'strap.{s_}', (s_ * 0.24, 0.02, 0.86), 0.17, 0.035, pack, rot=(0, math.pi / 2, 0))
        st.scale = (1.0, 1.1, 1.0)
        attach(st, chest)
    bpy.ops.mesh.primitive_plane_add(size=0.28, location=(0, -P['torso'][1] - 0.03, 0.76), rotation=(math.pi / 2, 0, 0))
    lg = bpy.context.active_object
    lg.name = 'logo'
    lg.data.materials.append(logo_material(logo_png))
    sw = lg.modifiers.new('wrap', 'SHRINKWRAP')
    sw.target = tor
    sw.offset = 0.004
    sw.wrap_method = 'NEAREST_SURFACEPOINT'
    lgsub = lg.modifiers.new('sub', 'SUBSURF')
    lgsub.subdivision_type = 'SIMPLE'
    lgsub.levels = lgsub.render_levels = 4
    lg.modifiers.move(1, 0)
    attach(lg, chest)

    # quadril / short
    sh = rbox('shorts', (0, 0, 0.46), (0.64, 0.42, 0.22), 0.09, navy)
    attach(sh, hips)

    joints = {'root': root, 'hips': hips, 'chest': chest, 'neck': neck, 'head': head, 'ring': ring_pivot,
              'star': star}

    # braços: ombro -> cotovelo -> punho; peças apontam para baixo na pose de repouso
    for s, side in ((-1, 'L'), (1, 'R')):
        sx = s * P['shoulder_x']
        sz = P['shoulder_z']
        shoulder = joint(f'shoulder.{side}', (sx, 0, sz), chest)
        up = ellipsoid(f'upper.{side}', (sx + s * 0.02, 0, sz - 0.10), (0.105, 0.105, 0.16), white)
        attach(up, shoulder)
        ez = sz - P['upper_len']
        elbow = joint(f'elbow.{side}', (sx + s * 0.03, 0, ez), shoulder)
        fo = ellipsoid(f'fore.{side}', (sx + s * 0.03, 0, ez - 0.08), (0.10, 0.10, 0.14), white)
        attach(fo, elbow)
        wz = ez - P['fore_len']
        wrist = joint(f'wrist.{side}', (sx + s * 0.03, 0, wz), elbow)
        cuff = torus(f'cuff.{side}', (sx + s * 0.03, 0, wz + 0.02), 0.07, 0.022, white)
        attach(cuff, elbow)
        palm = ellipsoid(f'palm.{side}', (sx + s * 0.03, 0, wz - 0.07), (0.11, 0.09, 0.10), white)
        attach(palm, wrist)
        joints.update({f'shoulder.{side}': shoulder, f'elbow.{side}': elbow, f'wrist.{side}': wrist})
        # dedos: 3 dedos + polegar, cada um com junta de base para fechar a mão
        for k, fx in enumerate((-0.05, 0.0, 0.05)):
            fb = joint(f'finger{k}.{side}', (sx + s * 0.03 + fx, -0.01, wz - 0.13), wrist)
            fm = ellipsoid(f'fingerm{k}.{side}', (sx + s * 0.03 + fx, -0.01, wz - 0.175), (0.034, 0.036, 0.06), white)
            attach(fm, fb)
            joints[f'finger{k}.{side}'] = fb
        tb = joint(f'thumb.{side}', (sx + s * 0.03 - s * 0.07, -0.03, wz - 0.06), wrist)
        tm = ellipsoid(f'thumbm.{side}', (sx + s * 0.03 - s * 0.10, -0.04, wz - 0.09), (0.03, 0.03, 0.05), white,
                       rot=(0, s * -0.6, 0))
        attach(tm, tb)
        joints[f'thumb.{side}'] = tb

        # pernas: quadril -> joelho -> tornozelo
        hx = s * P['hip_x']
        hipj = joint(f'hip.{side}', (hx, 0, 0.42), hips)
        th = ellipsoid(f'thigh.{side}', (hx, 0, 0.35), (0.15, 0.15, 0.12), navy)
        attach(th, hipj)
        kz = 0.42 - P['thigh_len']
        knee = joint(f'knee.{side}', (hx, 0, kz), hipj)
        shin = ellipsoid(f'shin.{side}', (hx, 0, kz - 0.05), (0.15, 0.15, 0.11), white)
        attach(shin, knee)
        az = 0.06
        ankle = joint(f'ankle.{side}', (hx, 0, az + 0.06), knee)
        boot = rbox(f'boot.{side}', (hx + s * 0.03, -0.07, az + 0.09), (0.40, 0.52, 0.25), 0.12, white)
        attach(boot, ankle)
        so_ = rbox(f'sole.{side}', (hx + s * 0.03, -0.07, 0.035), (0.42, 0.54, 0.07), 0.03, sole)
        attach(so_, ankle)
        joints.update({f'hip.{side}': hipj, f'knee.{side}': knee, f'ankle.{side}': ankle})

    setup_scene(sc)
    return joints


def setup_scene(sc):
    eng = 'BLENDER_EEVEE'
    sc.render.engine = eng
    sc.render.film_transparent = True
    sc.render.resolution_x = 720
    sc.render.resolution_y = 720
    sc.render.fps = 60
    try:
        sc.view_settings.view_transform = 'Standard'
        sc.view_settings.look = 'None'
    except TypeError:
        pass
    sc.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (0.72, 0.66, 0.98, 1)
    bg.inputs['Strength'].default_value = 0.45

    def area(name, loc, color, energy, size):
        d = bpy.data.lights.new(name, 'AREA')
        d.energy = energy
        d.color = color
        d.size = size
        o = bpy.data.objects.new(name, d)
        sc.collection.objects.link(o)
        o.location = loc
        direction = Vector((0, 0, 1.0)) - Vector(loc)
        o.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
        return o

    area('key', (-2.5, -4.0, 4.0), (1, 0.98, 1), 260, 4)
    area('fill', (3.0, -3.0, 1.5), (0.85, 0.85, 1), 90, 4)
    area('rim_l', (-3.0, 2.5, 2.5), (0.6, 0.3, 1), 260, 2)
    area('rim_r', (3.0, 2.5, 2.5), (0.3, 0.7, 1), 220, 2)
    cam_d = bpy.data.cameras.new('cam')
    cam_d.lens = 85
    cam = bpy.data.objects.new('cam', cam_d)
    sc.collection.objects.link(cam)
    cam.location = (0, -8.8, 2.25)
    cam.rotation_euler = (math.radians(90 - math.degrees(math.atan2(2.25 - 1.08, 8.8))), 0, 0)
    sc.camera = cam


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = os.path.abspath(argv[0] if argv else 'aurudo_d.blend')
    logo = os.path.abspath(argv[1] if len(argv) > 1 else 'logo.png')
    build(logo)
    bpy.ops.wm.save_as_mainfile(filepath=out)
