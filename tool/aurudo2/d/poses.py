"""Biblioteca de poses do Aurudo: cada pose é um instante de uma animação (clipe, segundo).

Renderizar todas (ou algumas) num modelo:
  blender -b <modelo>.blend --python glow.py --python poses.py -- <pasta> [nome ...]
Para criar uma pose nova, adicione uma entrada aqui; para uma pose sem clipe, use ('pose', {...}) com
valores de controle do rig (veja REST e FACE_REST em aurudo_anim.py).
"""
import math
import os
import sys

POSES = {
    'repouso': ('idle', 0.0),
    'caminhada': ('entrance', 1.05),
    'aceno': ('entrance', 3.55),
    'comemoracao': ('celebrate', 0.95),
    'antecipacao_salto': ('celebrate_big', 0.45),
    'conquista_ar': ('celebrate_big', 1.05),
    'conquista_punhos': ('celebrate_big', 2.15),
    'acolhimento': ('comfort', 2.4),
    'farm': ('farm_loop', 0.4),
    'tres_quartos': ('pose', {'root.rz': math.radians(-32), 'head.rz': math.radians(10), 'happy': 1.0}),
}


def apply(rig, name):
    import aurudo_anim as A
    clip, arg = POSES[name]
    if clip == 'pose':
        pose = A.merge(A.life(0.0, 0.0, 6.0), arg)
        feet = A.stance_feet(rig, pose['root.rz'])
    else:
        pose, feet = A.CLIPS[clip][1](rig, arg)
    rig.set(pose, feet)


if __name__ == '__main__':
    import bpy
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import aurudo_anim as A
    argv = sys.argv[sys.argv.index('--') + 1:]
    out = os.path.abspath(argv[0])
    os.makedirs(out, exist_ok=True)
    rig = A.Rig()
    for name in argv[1:] or POSES:
        apply(rig, name)
        bpy.context.scene.render.filepath = os.path.join(out, f'{name}.png')
        bpy.ops.render.render(write_still=True)
