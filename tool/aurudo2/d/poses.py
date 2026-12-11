"""Biblioteca de poses do Aurudo: cada pose é um instante de uma animação (clipe, segundo).

Renderizar todas (ou algumas) num modelo:
  blender -b <modelo>.blend --python glow.py --python poses.py -- <pasta> [nome ...]
Para criar uma pose nova, adicione uma entrada aqui; para uma pose sem clipe, use ('pose', {...}) com
valores de controle do rig (veja REST e FACE_REST em aurudo_anim.py).
"""
import math
import os
import sys

R = math.radians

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
    # D4: poses de avaliação de direção de arte (nada de braços retos)
    'repouso_natural': ('pose', {
        'hips.x': 0.02, 'hips.ry': R(1.6), 'hips.rz': R(1.2), 'chest.ry': -R(2.5), 'head.ry': -R(5), 'head.rz': R(6),
        'neck.rz': R(2), 'shoulder.L.rx': -R(10), 'elbow.L.rx': -R(26), 'shoulder.R.rx': R(3), 'elbow.R.rx': -R(20),
        'shoulder.R.ry': -R(5), 'curl.L': 0.35, 'curl.R': 0.3, 'smile': 0.7, 'look_x': 0.08}),
    'tres_quartos_d4': ('pose', {
        'root.rz': -R(28), 'head.rz': R(16), 'neck.rz': R(5), 'head.ry': -R(4), 'chest.ry': -R(2),
        'shoulder.L.rx': -R(14), 'elbow.L.rx': -R(30), 'elbow.R.rx': -R(16), 'curl.L': 0.4,
        'smile': 0.75, 'look_x': 0.28, 'look_y': 0.04}),
    'sorrindo': ('pose', {
        'happy': 1.0, 'smile': 1.0, 'mouth_open': 0.55, 'head.ry': -R(9), 'neck.ry': -R(3), 'chest.rx': R(-3),
        'shoulder.L.rx': -R(32), 'shoulder.R.rx': -R(32), 'elbow.L.rx': -R(62), 'elbow.R.rx': -R(62),
        'shoulder.L.ry': R(4), 'shoulder.R.ry': -R(4), 'curl.L': 0.55, 'curl.R': 0.55, 'hips.z': -0.006}),
}
SET_D4 = ['repouso_natural', 'tres_quartos_d4', 'sorrindo', 'aceno', 'comemorando', 'farm']
# punho erguido ao lado do capacete (fora da silhueta) e outro punho à frente, como na ilustração
POSES['comemorando'] = ('pose', {
    'happy': 1.0, 'smile': 1.0, 'mouth_open': 0.75, 'chest.rx': -R(5), 'head.ry': R(6), 'head.rx': -R(4),
    'shoulder.R.rx': -R(40), 'shoulder.R.ry': -R(95), 'shoulder.R.rz': R(15), 'elbow.R.ry': -R(60),
    'wrist.R.rx': R(10), 'curl.R': 0.95,
    'shoulder.L.rx': -R(45), 'shoulder.L.ry': R(12), 'elbow.L.rx': -R(85), 'curl.L': 0.9,
    'hips.z': 0.01, 'ring.rz': R(25)})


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
    sc = bpy.context.scene
    if os.environ.get('AURUDO_RES'):  # avaliação: resolução e lente maiores, mesma câmera para todos
        sc.render.resolution_x = sc.render.resolution_y = int(os.environ['AURUDO_RES'])
        sc.camera.data.lens = float(os.environ.get('AURUDO_LENS', sc.camera.data.lens))
    names = argv[1:] or list(POSES)
    if names == ['d4']:
        names = SET_D4
    for name in names:
        apply(rig, name)
        bpy.context.scene.render.filepath = os.path.join(out, f'{name}.png')
        bpy.ops.render.render(write_still=True)
