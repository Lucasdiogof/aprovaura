"""Animação do Aurudo D por poses-chave + camadas procedurais, gravada quadro a quadro.

Uso: blender -b aurudo_d.blend --python aurudo_anim.py -- <clipe> <pasta_saida> [--no-render]
Convenções (juntas alinhadas ao mundo no repouso; frente = −Y; s = −1 lado esquerdo da tela):
  +rx inclina para a frente / cabeça para baixo; +rz gira a frente para +X; +ry tomba o topo para +X.
  ombro: −rx levanta o braço à frente; abdução = −s·ry. cotovelo: −rx dobra o antebraço à frente.
  dedos: −rx fecha. Pernas por IK (alvos dos pés no mundo).
"""

import math
import os
import random
import sys

import bpy
from mathutils import Euler, Matrix, Vector

FPS = 60
D = math.radians
THIGH, SHIN = 0.16, 0.14


# ---------------- curvas ----------------

def _ease(kind, u):
    u = min(max(u, 0.0), 1.0)
    if kind == 'l':
        return u
    if kind == 'i':
        return u * u * u
    if kind == 'o':
        return 1 - (1 - u) ** 3
    if kind == 'b':  # passa do ponto e volta (overshoot)
        c = 1.9
        return 1 + (c + 1) * (u - 1) ** 3 + c * (u - 1) ** 2
    if kind == 's':  # chega suave mas sai rápido (snap)
        return 1 - (1 - u) ** 5
    return u * u * u * (u * (u * 6 - 15) + 10)  # 'io' smootherstep


def track(keys, t):
    """keys: [(t, v), (t, v, ease)...]; ease vale para o trecho que CHEGA na chave."""
    if t <= keys[0][0]:
        return keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            e = b[2] if len(b) > 2 else 'io'
            u = (t - a[0]) / (b[0] - a[0]) if b[0] > a[0] else 1
            return a[1] + (b[1] - a[1]) * _ease(e, u)
    return keys[-1][1]


def bump(t, t0, t1, peak=1.0, ease='io'):
    """0 → peak → 0 entre t0 e t1."""
    if t <= t0 or t >= t1:
        return 0.0
    m = (t0 + t1) / 2
    return peak * (_ease(ease, (t - t0) / (m - t0)) if t < m else _ease(ease, (t1 - t) / (t1 - m)))


def blink(t, times, dur=0.16):
    """eye_open com piscadas: fecha rápido, abre um pouco mais devagar."""
    v = 1.0
    for b in times:
        if b <= t <= b + dur:
            u = (t - b) / dur
            v = min(v, 1 - (_ease('o', u / 0.4) if u < 0.4 else 1 - _ease('io', (u - 0.4) / 0.6)))
    return v


def eye_swap(t, switches, base=0.0):
    """Troca a forma do olho (oval <-> ^^) escondida numa piscada, como no desenho animado.

    switches: [(tempo, valor)]. Devolve (happy, fator de abertura do olho)."""
    h = base
    dip = 1.0
    for tk, v in switches:
        if t >= tk:
            h = v
        dip = min(dip, 1 - bump(t, tk - 0.08, tk + 0.10, 1.0, 'o'))
    return h, dip


class Spring:
    """Mola criticamente amortecida para movimento secundário."""

    def __init__(self, freq=3.0, damp=0.55, v0=0.0):
        self.w = 2 * math.pi * freq
        self.z = damp
        self.x = v0
        self.v = 0.0

    def step(self, target, dt):
        a = self.w * self.w * (target - self.x) - 2 * self.z * self.w * self.v
        self.v += a * dt
        self.x += self.v * dt
        return self.x


# ---------------- pose de repouso e camadas de vida ----------------

REST = {
    'root.rz': D(-15),
    'shoulder.L.ry': D(9), 'shoulder.R.ry': D(-9),
    'shoulder.L.rx': D(-4), 'shoulder.R.rx': D(-4),
    'elbow.L.rx': D(-14), 'elbow.R.rx': D(-14),
    'curl.L': 0.25, 'curl.R': 0.25,
    'hips.z': -0.008,
    'smile': 0.55,
}
FACE_KEYS = ('eye_open', 'happy', 'look_x', 'look_y', 'lid', 'lid_tilt', 'smile', 'mouth_open', 'glow')
FACE_REST = {'eye_open': 1.0, 'happy': 0.0, 'look_x': 0.0, 'look_y': 0.0, 'lid': 0.0, 'lid_tilt': 0.0,
             'smile': 0.55, 'mouth_open': 0.0, 'glow': 6.0}


def life(t, w=1.0, period=6.0, phase=0.0):
    """Respiração e oscilações lentas: tudo periódico em `period` para fechar loops."""
    k = 2 * math.pi / period
    br = math.sin(k * 2 * t + phase)  # 2 respirações por período
    return {
        'chest.rx': w * D(-1.1) * br,
        'chest.sz': 1 + w * 0.010 * br,
        'neck.rx': w * D(0.8) * math.sin(k * 2 * t + phase - 0.9),
        'shoulder.L.ry': w * D(1.2) * br, 'shoulder.R.ry': w * -D(1.2) * br,
        'ring.z': w * 0.012 * math.sin(k * 3 * t + phase),
        'ring.ry': w * D(2.0) * math.sin(k * t + phase + 1.0),
    }


# ---------------- aplicação na cena ----------------

class Rig:
    def __init__(self):
        self.o = {o.name: o for o in bpy.data.objects}
        self.face = bpy.data.materials['visor'].node_tree.nodes
        self.rest_loc = {n: Vector(o.location) for n, o in self.o.items() if o.type == 'EMPTY'}
        self.hip_x = {s: self.o[f'hip.{s}'].matrix_world.translation.x for s in 'LR'}

    def set(self, pose, feet):
        o = self.o
        for name in ('root', 'hips', 'chest', 'neck', 'head', 'ring', 'star'):
            j = o[name]
            j.rotation_euler = (pose.get(f'{name}.rx', 0), pose.get(f'{name}.ry', 0), pose.get(f'{name}.rz', 0))
            base = self.rest_loc[name]
            j.location = (base.x + pose.get(f'{name}.x', 0), base.y + pose.get(f'{name}.y', 0),
                          base.z + pose.get(f'{name}.z', 0))
        sq = pose.get('squash', 1.0)  # achatamento na aterrissagem / esticada no salto
        bz = pose.get('chest.sz', 1)
        o['chest'].scale = ((1 + (1 - bz) * 0.5) / math.sqrt(sq), 1 / math.sqrt(sq), bz * sq)
        for s in 'LR':
            for jn in ('shoulder', 'elbow', 'wrist'):
                j = o[f'{jn}.{s}']
                j.rotation_euler = (pose.get(f'{jn}.{s}.rx', 0), pose.get(f'{jn}.{s}.ry', 0),
                                    pose.get(f'{jn}.{s}.rz', 0))
            c = pose.get(f'curl.{s}', 0.25)
            for k in range(3):
                o[f'finger{k}.{s}'].rotation_euler = (-D(95) * c, 0, 0)
            sgn = -1 if s == 'L' else 1
            o[f'thumb.{s}'].rotation_euler = (-D(30) * c, sgn * D(35) * c, 0)
        bpy.context.view_layer.update()
        for s in 'LR':
            self._leg(s, feet[s])
        for k in FACE_KEYS:
            self.face[k].outputs[0].default_value = pose.get(k, FACE_REST[k])

    def _leg(self, s, foot):
        """IK de 2 ossos: foot = (posição mundial do tornozelo, yaw do pé)."""
        target, yaw = foot
        o = self.o
        hip, knee, ankle = o[f'hip.{s}'], o[f'knee.{s}'], o[f'ankle.{s}']
        hip.rotation_euler = (0, 0, 0)
        knee.rotation_euler = (0, 0, 0)
        bpy.context.view_layer.update()
        mw = hip.matrix_world
        d = mw.to_3x3().inverted() @ (Vector(target) - mw.translation)
        L = min(d.length, THIGH + SHIN - 1e-4)
        phi = math.atan2(d.x, -d.z)
        dy = d.y * math.cos(0) if True else d.y
        dz = -math.hypot(d.x, d.z)
        alpha = math.atan2(-dy, -dz)
        cb = (THIGH ** 2 + L ** 2 - SHIN ** 2) / (2 * THIGH * L)
        beta = math.acos(max(-1, min(1, cb)))
        cg = (THIGH ** 2 + SHIN ** 2 - L ** 2) / (2 * THIGH * SHIN)
        kappa = math.pi - math.acos(max(-1, min(1, cg)))
        hip.rotation_euler = Euler((-(alpha + beta), phi, 0), 'XYZ')
        knee.rotation_euler = (kappa, 0, 0)
        bpy.context.view_layer.update()
        want = Euler((0, 0, yaw), 'XYZ').to_matrix()
        local = knee.matrix_world.to_3x3().normalized().inverted() @ want
        ankle.rotation_euler = local.to_euler('XYZ')

    def key(self, frame):
        for n, j in self.o.items():
            if j.type == 'EMPTY':
                j.keyframe_insert('rotation_euler', frame=frame)
                j.keyframe_insert('location', frame=frame)
                j.keyframe_insert('scale', frame=frame)
        for k in FACE_KEYS:
            self.face[k].outputs[0].keyframe_insert('default_value', frame=frame)


def merge(*layers):
    """Soma camadas: chaves de rotação/posição somam; escalas e rosto: último vence."""
    out = dict(REST)
    for layer in layers:
        for k, v in layer.items():
            if k.endswith('.sz') or k in FACE_KEYS or k.startswith('curl') or k == 'squash':
                out[k] = v
            else:
                out[k] = out.get(k, 0) + v
    return out


def stance_feet(rig, yaw, root_xy=(0, 0), spread=1.0, lift=None):
    """Pés plantados sob os quadris, girados com o corpo."""
    lift = lift or {}
    feet = {}
    for s in 'LR':
        sx = rig.hip_x[s] * spread
        c, si = math.cos(yaw), math.sin(yaw)
        x = root_xy[0] + sx * c
        y = root_xy[1] + sx * si
        feet[s] = ((x, y, 0.12 + lift.get(s, 0.0)), yaw)
    return feet


# ---------------- clipes ----------------

def clip_idle(rig, t):
    """Idle V2 (6 s, loop): respiração, transferência de peso, olhar e piscadas, sem pular."""
    P = 6.0
    k = 2 * math.pi / P
    shift = math.sin(k * t)  # peso: direita → esquerda → direita
    look_x = track([(0, 0), (1.9, 0), (2.08, 0.55, 's'), (2.9, 0.55), (3.05, 0.08, 's'), (4.6, 0.08),
                    (4.72, -0.12, 's'), (5.4, -0.12), (5.6, 0, 'io'), (6, 0)], t)
    look_y = track([(0, 0), (2.08, 0.12, 's'), (2.9, 0.12), (3.05, 0, 's'), (6, 0)], t)
    head_turn = track([(0, 0), (2.0, 0), (2.4, D(9), 'io'), (2.95, D(9)), (3.4, 0, 'io'), (6, 0)], t)
    tilt = track([(0, 0), (3.6, 0), (4.1, D(-4), 'io'), (5.2, D(-4)), (5.8, 0, 'io'), (6, 0)], t)
    pose = merge(life(t, 1.0, P), {
        'hips.x': 0.022 * shift,
        'hips.ry': D(1.6) * shift,
        'hips.rz': D(1.2) * shift,
        'chest.ry': -D(2.2) * shift,
        'head.ry': D(1.2) * shift + tilt,
        'head.rz': head_turn,
        'neck.rz': head_turn * 0.4,
        'shoulder.L.ry': D(1.5) * math.sin(k * t - 0.6),
        'shoulder.R.ry': D(1.5) * math.sin(k * t - 0.6),
        'shoulder.L.rx': D(1.2) * math.sin(k * 2 * t - 1.2),
        'shoulder.R.rx': D(1.2) * math.sin(k * 2 * t - 0.4),
        'look_x': look_x, 'look_y': look_y,
        'eye_open': blink(t, (1.25, 3.35, 3.62, 5.1)),
        'smile': 0.55 + 0.12 * bump(t, 2.9, 4.4),
    })
    return pose, stance_feet(rig, REST['root.rz'])


def clip_celebrate(rig, t, big=False):
    """Comemoração: antecipação (agacha), impulso, salto com braços, aterrissagem, recuperação."""
    if big:
        T = dict(crouch=0.30, push=0.42, apex=0.70, land=0.98, settle=1.35, end=3.2)
        H, deep = 0.55, 0.11
    else:
        T = dict(crouch=0.18, push=0.27, apex=0.43, land=0.58, settle=0.85, end=2.0)
        H, deep = 0.16, 0.06
    c, p, a, l, st, e = T['crouch'], T['push'], T['apex'], T['land'], T['settle'], T['end']
    # altura do corpo (z da raiz): agacha, sobe em parábola, amortece
    if t < p:
        z = -deep * _ease('io', t / c) if t < c else -deep * (1 - _ease('i', (t - c) / (p - c)))
    elif t < l:
        u = (t - p) / (l - p)
        z = H * 4 * u * (1 - u)
    else:
        z = track([(l, 0), (l + 0.09, -deep * 0.9, 'o'), (st, 0.01, 'io'), (st + 0.25, 0, 'io'), (e, 0)], t)
    squash = track([(0, 1), (c, 0.94), (p, 1.0, 'i'), (p + 0.06, 1.06, 'o'), (a, 1.0), (l, 1.02),
                    (l + 0.06, 0.92, 'o'), (st, 1.01, 'io'), (st + 0.3, 1.0), (e, 1.0)], t)
    # depois de aterrissar: dois pulinhos curtos com os punhos acompanhando
    hops = [(st + 0.02, st + 0.34), (st + 0.40, st + 0.72)] if big else [(st + 0.02, st + 0.30)]
    hop_h = 0.07 if big else 0.04
    hz = sum(bump(t, h0, h1, hop_h, 'o') for h0, h1 in hops)
    if t >= l:
        z += hz
    beat = sum(bump(t, h0 - 0.06, h1 - 0.04, 1.0) for h0, h1 in hops)
    relax = e - 0.6
    up = track([(0, 0), (c, -0.25, 'io'), (p, 0.95, 'o'), (a, 1.0), (relax, 1.0), (e, 0, 'io')], t)
    lean = track([(0, 0), (c, D(10), 'io'), (p, D(-6), 'o'), (a, D(-8)), (l + 0.08, D(6), 'o'),
                  (st + 0.2, 0, 'io'), (e, 0)], t)
    arms = {}
    if big:
        for s, sg in (('L', -1), ('R', 1)):
            arms.update({f'shoulder.{s}.rx': -D(12) * up, f'shoulder.{s}.ry': -sg * (D(118) * up + D(10) * beat),
                         f'elbow.{s}.ry': -sg * (D(58) * up - D(25) * beat), f'curl.{s}': 0.25 + 0.65 * up})
    else:
        arms.update({'shoulder.R.rx': -D(15) * up, 'shoulder.R.ry': -D(122) * up - D(8) * beat,
                     'elbow.R.ry': -D(62) * up + D(30) * beat, 'curl.R': 0.25 + 0.75 * min(1, up * 1.2),
                     'shoulder.L.rx': -D(30) * up, 'shoulder.L.ry': D(14) * up, 'elbow.L.rx': -D(70) * up,
                     'curl.L': 0.25 + 0.6 * up})
    tuck = bump(t, p, l, 1.0) if big else bump(t, p, l, 0.5)
    happy, dip = eye_swap(t, [(c * 0.5, 1.0), (e - 0.3, 0.0)])
    spin = 0.0
    if big:
        spin = track([(0, 0), (p, 0), (l, D(360), 'io'), (e, D(360))], t)
    pose = merge(life(t, 0.4, e), {
        'root.z': z, 'squash': squash * (1 - 0.04 * beat),
        'root.rz': spin,
        'chest.rx': lean, 'neck.rx': -lean * 0.6 - D(6) * up, 'head.rx': -D(4) * up + D(3) * beat,
        'head.ry': D(5) * bump(t, st, e - 0.3) if not big else 0,
        'happy': happy, 'eye_open': dip, 'smile': 0.55 + 0.45 * happy,
        'mouth_open': 0.8 * bump(t, c, relax, 1.0),
        'ring.z': 0.05 * bump(t, p, l + 0.2), 'ring.rz': spin * 0.5 + D(40) * up,
        **arms,
    })
    lift = {s: 0.0 for s in 'LR'}
    feet = stance_feet(rig, REST['root.rz'] + spin, lift=lift)
    # pés acompanham o corpo no ar e dobram (tuck)
    for s in 'LR':
        (x, y, fz), yaw = feet[s]
        air = max(0.0, z) if p <= t <= l else 0.0
        feet[s] = ((x, y + 0.04 * tuck, fz + air + 0.07 * tuck), yaw)
    return pose, feet


def clip_comfort(rig, t):
    """Acolhimento: inclina a cabeça, olhar compreensivo, mão estendida, volta confiante."""
    e = 3.8
    ext = track([(0, 0), (0.55, 0), (1.05, 1, 'o'), (2.15, 1), (2.6, 0, 'io'), (e, 0)], t)
    tilt = track([(0, 0), (0.35, D(11), 'io'), (2.0, D(9)), (2.5, D(-3), 'io'), (3.1, 0, 'io'), (e, 0)], t)
    lean = track([(0, 0), (0.6, D(7), 'io'), (2.1, D(6)), (2.55, D(-3), 'io'), (3.2, 0, 'io'), (e, 0)], t)
    nod = D(7) * bump(t, 1.3, 1.75) + D(5) * bump(t, 1.75, 2.15)
    conf = track([(0, 0), (2.2, 0), (2.6, 1, 'o'), (e - 0.4, 1), (e, 0, 'io')], t)
    fist = bump(t, 2.45, 3.4)
    pose = merge(life(t, 0.8, e), {
        'chest.rx': lean, 'head.ry': tilt, 'head.rx': nod - D(3) * fist, 'neck.rz': D(-4) * ext,
        'shoulder.R.rx': -D(58) * ext - D(40) * fist, 'shoulder.R.ry': D(8) * ext,
        'elbow.R.rx': -D(22) * ext - D(75) * fist, 'wrist.R.rx': D(-20) * ext,
        'curl.R': 0.25 - 0.2 * ext + 0.7 * fist,
        'shoulder.L.rx': D(-6) * ext,
        'lid': 0.32 * (1 - conf) * track([(0, 0), (0.4, 1), (e, 1)], t),
        'lid_tilt': 0.55 * (1 - conf) * track([(0, 0), (0.4, 1), (e, 1)], t),
        'look_y': 0.05 * (1 - conf),
        'happy': eye_swap(t, [(2.55, 1.0), (e - 0.3, 0.0)])[0],
        'smile': 0.45 + 0.1 * ext + 0.4 * conf,
        'eye_open': min(blink(t, (1.55,)), eye_swap(t, [(2.55, 1.0), (e - 0.3, 0.0)])[1]),
        'hips.z': -0.012 * bump(t, 2.45, 3.0),
    })
    return pose, stance_feet(rig, REST['root.rz'])


def clip_farm(rig, t, part):
    """Farmar aura: tronco ereto, cotovelos colados, antebraços à frente, palmas para cima, alternando."""
    cyc = 1.6
    if part == 'in':
        e, w = 0.8, track([(0, 0), (0.8, 1, 'io')], t)
        ph = 0.0
    elif part == 'loop':
        e, w = cyc * 2, 1.0
        ph = t / cyc
    else:
        e, w = 0.8, track([(0, 1), (0.8, 0, 'io')], t)
        ph = 0.0
    osc = math.sin(2 * math.pi * ph)
    if part != 'loop':
        osc = 0.0
    pose = {
        'chest.rx': D(-2) * w, 'neck.rx': D(-3) * w,
        'hips.z': (-0.01 + 0.006 * abs(math.sin(2 * math.pi * ph))) * w,
        'head.ry': D(2.5) * osc * w, 'chest.rz': D(2) * osc * w,
        'lid': 0.28 * w, 'smile': 0.55 + 0.3 * w, 'happy': 0.0,
        'look_y': -0.04 * w,
    }
    for s, sg in (('L', 1), ('R', -1)):
        v = osc * sg  # uma mão sobe enquanto a outra desce
        pose.update({
            f'shoulder.{s}.rx': (-D(20) - D(24) * v) * w,
            f'shoulder.{s}.ry': -(REST[f'shoulder.{s}.ry'] - (D(4) if s == 'L' else -D(4))) * w,
            f'elbow.{s}.rx': (-D(78) - D(30) * v) * w,
            f'wrist.{s}.rx': (D(10) + D(40) * v) * w,
            f'curl.{s}': 0.25 - 0.1 * w,
        })
    lw = 0.6 if part == 'loop' else 0.15
    return merge(life(t, lw, e if part != 'loop' else cyc), pose), stance_feet(rig, REST['root.rz'])


def walk_feet(rig, t, x0, x1, t0, t1, yaw, steps, lead=-0.05, lift=0.08):
    """Pés de uma caminhada em x: passos alternados; o pé pousa onde a raiz estará no fim do passo."""
    span = t1 - t0
    h = span / steps

    def root_x(tt):
        u = min(max((tt - t0) / span, 0), 1)
        return x0 + (x1 - x0) * _ease('o', u)

    feet = {}
    c, si = math.cos(yaw), math.sin(yaw)
    for idx, s in enumerate('RL'):
        prev = root_x(t0)
        x, z = prev, 0.0
        for k in range(idx, steps, 2):
            ts, te = t0 + k * h, t0 + (k + 1) * h
            plant = root_x(te) + (lead if k < steps - 2 else 0.0)
            if t < ts:
                x = prev
                break
            if t < te:
                m = (t - ts) / h
                x = prev + (plant - prev) * _ease('io', m)
                z = lift * math.sin(math.pi * m)
                break
            prev = plant
            x = plant
        off = rig.hip_x[s] * 0.95
        feet[s] = ((x + off * c, off * si, 0.12 + z), yaw)
    return feet


def clip_entrance(rig, t):
    """Entrada V2: entra caminhando pela lateral, desacelera, vira de frente olhando primeiro, acena."""
    x0, x1, t0, t1, steps = 2.6, 0.0, 0.05, 1.95, 6
    walk_yaw = D(-62)
    u = min(max((t - t0) / (t1 - t0), 0), 1)
    xr = x0 + (x1 - x0) * _ease('o', u) if t < t1 else x1
    # yaw: corpo de lado na caminhada, a cabeça vira para o usuário antes do corpo
    yaw = track([(0, walk_yaw), (1.75, walk_yaw), (2.35, REST['root.rz'], 'io'), (6, REST['root.rz'])], t)
    head_yaw = track([(0, D(25)), (1.2, D(25)), (1.6, D(48), 'io'), (2.35, 0, 'io'), (6, 0)], t)
    step_phase = u * steps
    bob = abs(math.sin(math.pi * step_phase)) if t < t1 else 0
    walking = 1.0 if t < t1 else 0.0
    sway = math.sin(math.pi * step_phase) * walking
    settle = bump(t, 1.95, 2.6, 1.0)
    wave = track([(0, 0), (2.45, 0), (2.62, -0.15, 'io'), (2.95, 1, 'o'), (4.3, 1), (4.8, 0, 'io'), (6, 0)], t)
    wv = math.sin((t - 2.95) * 2 * math.pi * 2.3) * track([(2.85, 0), (3.05, 1), (4.3, 1), (4.5, 0)], t)
    swing = math.sin(math.pi * step_phase) * walking * D(22)
    pose = merge(life(t, 0.7, 5.4), {
        'root.x': xr, 'root.rz': yaw - REST['root.rz'],
        'hips.z': (0.012 * bob - 0.014) * walking - 0.025 * settle, 'hips.ry': D(3) * sway,
        'chest.rx': D(6) * walking * track([(0, 1), (1.6, 1), (1.95, 0)], t) - D(3) * settle,
        'chest.rz': -D(4) * sway,
        'neck.rz': head_yaw * 0.35, 'head.rz': head_yaw * 0.65,
        'head.ry': D(6) * bump(t, 2.3, 3.2) + D(3) * wv * wave,
        # aceno abaixo da aba do capacete e à frente dele: braço na horizontal, antebraço em pé, mão fora da silhueta
        'shoulder.L.rx': swing, 'shoulder.R.rx': -swing * (1 - wave) - D(34) * wave,
        'shoulder.R.ry': -D(90) * wave, 'shoulder.R.rz': D(10) * wave,
        'elbow.R.rx': -D(22) * wave, 'elbow.R.ry': -D(58) * wave + D(28) * wv * wave,
        'wrist.R.ry': D(12) * wv * wave, 'wrist.R.rx': D(15) * wave, 'curl.R': 0.25 - 0.22 * wave, 'chest.ry': D(3) * wave,
        'elbow.L.rx': -D(25) * walking,
        'happy': eye_swap(t, [(2.62, 1.0), (4.75, 0.0)])[0],
        'smile': 0.55 + 0.35 * wave, 'mouth_open': 0.6 * bump(t, 2.7, 4.4),
        'eye_open': min(blink(t, (0.9,)), eye_swap(t, [(2.62, 1.0), (4.75, 0.0)])[1]),
        'ring.rz': D(-10) * sway,
    })
    if t < t1:
        feet = walk_feet(rig, t, x0, x1, t0, t1, yaw, steps)
    else:
        feet = stance_feet(rig, yaw, root_xy=(x1, 0))
        # passo de ajuste ao girar: pé de trás vem para a linha
        if t < 2.4:
            wf = walk_feet(rig, t1 - 1e-3, x0, x1, t0, t1, walk_yaw, steps)
            m = _ease('io', (t - t1) / (2.4 - t1))
            for s in 'LR':
                a, b = Vector(wf[s][0]), Vector(feet[s][0])
                pnt = a.lerp(b, m)
                pnt.z += 0.06 * math.sin(math.pi * m) if s == 'L' else 0
                feet[s] = (tuple(pnt), wf[s][1] + (feet[s][1] - wf[s][1]) * m)
    return pose, feet


CLIPS = {
    'idle': (6.0, clip_idle),
    'entrance': (5.4, clip_entrance),
    'celebrate': (2.0, lambda r, t: clip_celebrate(r, t, big=False)),
    'celebrate_big': (3.2, lambda r, t: clip_celebrate(r, t, big=True)),
    'comfort': (3.8, clip_comfort),
    'farm_in': (0.8, lambda r, t: clip_farm(r, t, 'in')),
    'farm_loop': (3.2, lambda r, t: clip_farm(r, t, 'loop')),
    'farm_out': (0.8, lambda r, t: clip_farm(r, t, 'out')),
}


def bake(name):
    dur, fn = CLIPS[name]
    rig = Rig()
    sc = bpy.context.scene
    n = int(round(dur * FPS))
    sc.frame_start, sc.frame_end = 0, n - 1 if name.endswith('loop') or name == 'idle' else n
    ring = Spring(2.2, 0.35)
    prev_head = None
    for f in range(sc.frame_start, sc.frame_end + 1):
        t = f / FPS
        pose, feet = fn(rig, t)
        # anel: atraso secundário em relação ao giro e à altura da cabeça
        hz = pose.get('root.z', 0) + pose.get('hips.z', 0)
        if prev_head is None:
            prev_head = hz
            ring.x = 0
        lag = ring.step(-(hz - prev_head) * 6, 1 / FPS)
        prev_head = hz
        pose['ring.z'] = pose.get('ring.z', 0) + max(-0.08, min(0.08, lag * 0.02))
        rig.set(pose, feet)
        rig.key(f)
    for ob in bpy.data.objects:
        ad = ob.animation_data
        if ad and ad.action:
            for fc in getattr(ad.action, 'fcurves', []):
                for kp in fc.keyframe_points:
                    kp.interpolation = 'LINEAR'


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:]
    clip, out = argv[0], os.path.abspath(argv[1])
    bake(clip)
    if '--no-render' not in argv:
        sc = bpy.context.scene
        if '--preview' in argv:
            sc.render.resolution_percentage = 50
        sc.render.filepath = os.path.join(out, 'frame_')
        sc.render.image_settings.file_format = 'PNG'
        bpy.ops.render.render(animation=True)
    if '--save' in argv:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, f'{clip}.blend'))
