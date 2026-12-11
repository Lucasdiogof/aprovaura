"""Aurudo D4: quatro direções de arte estilizadas sobre a D2 (mesmo rig, mesmas juntas, mesmo rosto procedural).

Cada estilo muda materiais, luz, proporções (cabeça, luvas, botas), tamanho dos olhos e peças; nada de malha de IA.
Uso: blender -b --python aurudo_model_d4.py -- <A|B|C|D> <saida.blend> <logo.png>
"""
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'd'))
import aurudo_model as M  # noqa: E402
import aurudo_model_d2 as M2  # noqa: E402

# cor, rugosidade, verniz (coat), rugosidade do verniz, subsuperfície, emissão
STYLES = {
    'A': dict(  # Soft Cartoon: fosco, pastel, luz difusa, reflexo mínimo
        mats={
            'white': ((0.95, 0.94, 1.0, 1), 0.62, 0.0, 0.3, 0.30, 0.0),
            'purple': ((0.56, 0.32, 1.0, 1), 0.60, 0.0, 0.3, 0.10, 0.04),
            'violet_dark': ((0.34, 0.20, 0.80, 1), 0.60, 0.0, 0.3, 0.0, 0.0),
            'navy': ((0.13, 0.12, 0.30, 1), 0.70, 0.0, 0.3, 0.0, 0.0),
            'sole': ((0.38, 0.48, 1.0, 1), 0.55, 0.0, 0.3, 0.0, 0.10),
            'pack': ((0.50, 0.30, 0.98, 1), 0.62, 0.0, 0.3, 0.05, 0.0),
        },
        visor_coat=0.35, visor_coat_rough=0.22, visor_rim=0.35, eye_glow=5.5, ring=1.3, star=3.5, glow=0.5, face_unit=0.37,
        head=1.10, arms=1.18, hands=1.25, boots=1.18, torso=1.04, ring_drop=0.12, frame=0.095, ears=0.9, sole_z=1.0,
        drop=('hem', 'collar', 'strap.-1', 'strap.1', 'backpack_lid', 'earcap.-1', 'earcap.1'),
        light=dict(key=(70, 10), fill=(95, 10), rim_l=(260, 6), rim_r=(240, 6), world=((0.90, 0.87, 1.0), 1.10)),
    ),
    'B': dict(  # Toy Premium: plástico acetinado, cores vibrantes, formas definidas, luz de estúdio de produto
        mats={
            'white': ((0.96, 0.95, 1.0, 1), 0.34, 0.45, 0.28, 0.08, 0.0),
            'purple': ((0.42, 0.05, 1.0, 1), 0.30, 0.50, 0.25, 0.0, 0.10),
            'violet_dark': ((0.17, 0.03, 0.60, 1), 0.32, 0.40, 0.25, 0.0, 0.05),
            'navy': ((0.02, 0.02, 0.09, 1), 0.40, 0.30, 0.3, 0.0, 0.0),
            'sole': ((0.04, 0.22, 1.0, 1), 0.28, 0.50, 0.2, 0.0, 0.22),
            'pack': ((0.32, 0.04, 0.95, 1), 0.32, 0.45, 0.25, 0.0, 0.06),
        },
        visor_coat=0.75, visor_coat_rough=0.07, visor_rim=0.75, eye_glow=8.0, ring=2.1, star=6.0, glow=0.75, face_unit=0.40,
        head=1.0, arms=1.15, hands=1.22, boots=1.12, torso=1.08, ring_drop=0.08, frame=0.08, ears=1.1, sole_z=1.9,
        drop=(),
        light=dict(key=(430, 1.6), fill=(16, 4), rim_l=(1300, 1.2), rim_r=(1150, 1.2), world=((0.70, 0.66, 1.0), 0.08)),
    ),
    'C': dict(  # Cartoon Expressivo: cabeça e olhos maiores, luvas grandes, corpo compacto
        mats={
            'white': ((0.95, 0.94, 1.0, 1), 0.45, 0.22, 0.3, 0.18, 0.0),
            'purple': ((0.50, 0.20, 1.0, 1), 0.42, 0.25, 0.3, 0.05, 0.06),
            'violet_dark': ((0.26, 0.10, 0.72, 1), 0.45, 0.2, 0.3, 0.0, 0.03),
            'navy': ((0.06, 0.05, 0.18, 1), 0.55, 0.1, 0.3, 0.0, 0.0),
            'sole': ((0.20, 0.32, 1.0, 1), 0.40, 0.25, 0.25, 0.0, 0.15),
            'pack': ((0.42, 0.18, 0.98, 1), 0.45, 0.2, 0.3, 0.0, 0.04),
        },
        visor_coat=0.5, visor_coat_rough=0.14, visor_rim=0.55, eye_glow=7.0, ring=1.7, star=5.0, glow=0.65, face_unit=0.28,
        head=1.30, arms=1.25, hands=1.55, boots=1.32, torso=0.86, ring_drop=0.10, frame=0.085, ears=1.15, sole_z=1.2,
        drop=('hem', 'strap.-1', 'strap.1'),
        light=dict(key=(170, 5), fill=(65, 6), rim_l=(700, 3), rim_r=(620, 3), world=((0.82, 0.78, 1.0), 0.50)),
    ),
    'D': dict(  # Original Refinado: cores e peças da ilustração, acabamento limpo, brilho contido
        mats={
            'white': ((0.94, 0.93, 1.0, 1), 0.36, 0.45, 0.20, 0.14, 0.0),
            'purple': ((0.40, 0.10, 1.0, 1), 0.32, 0.45, 0.20, 0.0, 0.10),
            'violet_dark': ((0.16, 0.04, 0.55, 1), 0.36, 0.4, 0.2, 0.0, 0.06),
            'navy': ((0.015, 0.015, 0.06, 1), 0.48, 0.2, 0.3, 0.0, 0.0),
            'sole': ((0.10, 0.18, 1.0, 1), 0.26, 0.5, 0.2, 0.0, 0.25),
            'pack': ((0.30, 0.07, 0.85, 1), 0.38, 0.4, 0.25, 0.0, 0.05),
        },
        visor_coat=0.6, visor_coat_rough=0.09, visor_rim=0.85, eye_glow=8.0, ring=2.0, star=6.0, glow=0.8, face_unit=0.38,
        head=1.06, arms=1.20, hands=1.15, boots=1.12, ring_drop=0.08, frame=0.07, ears=1.18, sole_z=1.8, ring_thick=1.5,
        drop=(),
        light=dict(key=(150, 4), fill=(55, 5), rim_l=(1150, 3), rim_r=(1000, 3), world=((0.72, 0.64, 1.0), 0.28)),
    ),
}


def restyle_mat(m, color, rough, coat, coat_rough, sss, emit):
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = color
    b.inputs['Roughness'].default_value = rough
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = coat_rough
    b.inputs['Subsurface Weight'].default_value = sss
    b.inputs['Subsurface Radius'].default_value = (0.6, 0.5, 1.0)
    b.inputs['Subsurface Scale'].default_value = 0.03
    b.inputs['Emission Color'].default_value = color
    b.inputs['Emission Strength'].default_value = emit
    b.inputs['Specular IOR Level'].default_value = 0.5 if rough < 0.5 else 0.3


def build(style, logo_png):
    st = STYLES[style]
    face = M.face_material

    def face_sized():
        M.FACE_UNIT = st['face_unit']  # unidade menor = olhos e boca maiores no mesmo visor
        return face()

    M.face_material = face_sized
    try:
        joints = M2.build(logo_png)
    finally:
        M.face_material = face
    mats = bpy.data.materials
    for name, spec in st['mats'].items():
        restyle_mat(mats[name], *spec)

    visor = mats['visor'].node_tree.nodes
    visor['Principled BSDF'].inputs['Coat Roughness'].default_value = st['visor_coat_rough']
    visor['Principled BSDF'].inputs['Roughness'].default_value = max(0.06, st['visor_coat_rough'])
    visor['Principled BSDF'].inputs['Coat Weight'].default_value = st['visor_coat']
    visor['glow'].outputs[0].default_value = st['eye_glow']
    rim = next(x for x in visor if x.type == 'EMISSION')
    rim.inputs['Color'].default_value = tuple(c * st['visor_rim'] for c in (0.30, 0.38, 1.0)) + (1,)
    next(x for x in mats['ring'].node_tree.nodes if x.type == 'EMISSION').inputs['Strength'].default_value = st['ring']
    mats['star'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = st['star']

    O = bpy.data.objects
    O['head'].scale = (st['head'],) * 3
    for s in 'LR':
        O[f'shoulder.{s}'].scale = (st['arms'],) * 3  # braço mais longo: o gesto sai da silhueta do capacete
        O[f'wrist.{s}'].scale = (st['hands'] / st['arms'],) * 3
        O[f'ankle.{s}'].scale = (st['boots'],) * 3
    if 'torso' in st:
        for nm in ('torso', 'hem', 'hood', 'collar', 'backpack', 'backpack_lid', 'logo', 'strap.-1', 'strap.1'):
            if nm in O:
                O[nm].scale = tuple(v * st['torso'] for v in O[nm].scale)
    for o in O:  # dedos mais gordos e sobrepostos: a mão lê como luva macia, não como bolinhas
        if o.name.startswith(('fingerm', 'thumbm')):
            o.scale = (o.scale[0] * 1.32, o.scale[1] * 1.18, o.scale[2] * 1.05)
        elif o.name.startswith('palm'):
            o.scale = tuple(v * 1.08 for v in o.scale)
    O['frame'].data.bevel_depth = st['frame']
    for k in (-1, 1):
        O[f'ear.{k}'].scale = tuple(v * st['ears'] for v in O[f'ear.{k}'].scale)
    for s in 'LR':
        sl = O[f'sole.{s}']
        sl.scale.z *= st['sole_z']
    if 'ring_thick' in st:  # anel mais grosso sem aumentar o diâmetro
        r = O['ring_mesh']
        for v in r.data.vertices:
            v.co.y *= 1.0  # o anel é achatado em y pela escala; a grossura vem do raio menor
        bpy.context.view_layer.objects.active = r
        sol = r.modifiers.new('grossura', 'DISPLACE')
        sol.strength = 0.018 * st['ring_thick']
    O['ring_mesh'].location.z -= st['ring_drop']  # anel passa abaixo da linha dos olhos
    for nm in st['drop']:
        O[nm].hide_render = True
        O[nm].hide_viewport = True

    L = bpy.data.lights
    for nm, (energy, size) in st['light'].items():
        if nm == 'world':
            continue
        L[nm].energy = energy
        L[nm].shape = 'DISK'  # reflexo redondo no visor, sem retângulos
        L[nm].size = size
    (wc, ws) = st['light']['world']
    bg = bpy.context.scene.world.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = wc + (1,)
    bg.inputs['Strength'].default_value = ws
    bpy.context.scene['aurudo_glow'] = st['glow']
    return joints


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:]
    build(argv[0], os.path.abspath(argv[2]))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(argv[1]))
