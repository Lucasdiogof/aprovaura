"""Rig articulado do Aurudo a partir da arte oficial (neutral acenando, canvas 1254).

Recorta a arte aprovada em partes (sem gerar arte nova): cabeça, tronco, logo, braços,
coxas e botas. Onde uma parte sai da frente de outra, a de trás recebe preenchimento
(inpaint ou cor do próprio material) para não abrir buraco quando a parte gira.
O rosto (olhos, boca) é apagado do visor: ele é redesenhado em SVG pelo motor.

Saída: ../rig/*.webp (cada parte recortada no seu retângulo) + ../rig/rig.json
(retângulos, pivôs, contorno do visor). Coordenadas sempre no canvas 1254.

Uso: python build_rig.py
"""
import json, os, sys
import cv2
import numpy as np

KIT = r'C:\Users\lucas\AndroidStudioProjects\aprovaura-brand\aurudo-animation-kit\neutral-wave'
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'rig')
PREVIEW = sys.argv[1] if len(sys.argv) > 1 else None
os.makedirs(OUT, exist_ok=True)
SCALE = 0.62  # resolução de saída: o Aurudo nunca aparece maior que ~600 px de altura

base = cv2.imread(os.path.join(KIT, '01_base_body.png'), cv2.IMREAD_UNCHANGED)
H, W = base.shape[:2]
alpha = base[:, :, 3]
lum = base[:, :, :3].astype(int).mean(2)


def poly(pts):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 255)
    return m > 0


def inpaint(img, unknown, radius=9, src=None):
    """Preenche `unknown` a partir dos vizinhos (de `src`, se dado); alfa 255 ali."""
    ref = img if src is None else src
    # pixels transparentes perto da área não servem de fonte (são pretos): entram na máscara
    near = cv2.dilate(unknown.astype(np.uint8), np.ones((81, 81), np.uint8)) > 0
    mask = unknown | (near & (ref[:, :, 3] == 0))
    rgb = cv2.inpaint(ref[:, :, :3].copy(), mask.astype(np.uint8) * 255, radius, cv2.INPAINT_TELEA)
    out = img.copy()
    out[unknown, :3] = rgb[unknown]
    out[unknown, 3] = 255
    return out


def over(top, bot):
    ta = top[:, :, 3:4] / 255.0
    ba = bot[:, :, 3:4] / 255.0
    oa = ta + ba * (1 - ta)
    oc = (top[:, :, :3] * ta + bot[:, :, :3] * ba * (1 - ta)) / np.maximum(oa, 1e-6)
    return np.dstack([oc, oa * 255]).round().clip(0, 255).astype(np.uint8)


def layer_of(mask, src=base):
    x = np.zeros_like(src)
    x[mask] = src[mask]
    return x


solid = alpha > 0
strong = alpha > 170


def biggest(m, keep=1):
    n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
    if n <= 1:
        return m
    order = 1 + np.argsort(-st[1:, cv2.CC_STAT_AREA])[:keep]
    return np.isin(lab, order)


def disk(c, r):
    m = np.zeros((H, W), np.uint8)
    cv2.circle(m, (int(c[0]), int(c[1])), int(r), 255, -1)
    return m > 0

# ---------------------------------------------------------------- recortes (canvas 1254)
HEAD_REGION = poly([(0, 0), (1254, 0), (1254, 560), (1000, 560), (962, 590), (900, 612), (800, 628),
                    (700, 634), (600, 632), (500, 625), (420, 612), (360, 600), (320, 604), (262, 616),
                    (200, 644), (0, 664)])
ARM_R = poly([(390, 705), (430, 683), (475, 678), (512, 693), (524, 730), (515, 770), (500, 800), (492, 840),
              (466, 872), (460, 900), (458, 940), (432, 960), (365, 980), (310, 974), (276, 925), (280, 866),
              (296, 840), (310, 816), (320, 790), (350, 748)])
GLOVE_CUT = poly([(240, 832), (300, 826), (480, 846), (560, 850), (560, 1000), (240, 1000)])
ARM_R_FILL = poly([(300, 690), (528, 678), (528, 905), (462, 914), (300, 888)])
STUB = poly([(832, 806), (834, 770), (832, 730), (830, 697), (845, 680), (862, 660), (880, 652), (905, 636),
             (925, 622), (944, 604), (1000, 600), (1000, 840), (870, 812)])  # raiz do braço que acena (kit)
STUB_FILL = poly([(830, 660), (866, 660), (878, 760), (870, 830), (832, 830)])
UNDER_HEAD = poly([(330, 560), (960, 560), (930, 650), (660, 660), (380, 650)])
LOGO = poly([(596, 700), (800, 700), (800, 860), (596, 860)])
BOOT_L = poly([(438, 955), (470, 975), (520, 995), (580, 1003), (622, 995), (626, 1000), (626, 1210),
               (290, 1210), (290, 1000), (420, 975)])
BOOT_R = poly([(626, 990), (660, 985), (700, 995), (760, 1001), (820, 986), (850, 970), (870, 958),
               (1010, 958), (1010, 1210), (626, 1210)])
TORSO_LIMIT = poly([(240, 560), (885, 560), (890, 935), (850, 935), (842, 914), (450, 914), (442, 935),
                    (240, 935)])

head_m = solid & HEAD_REGION
arm_m = solid & ARM_R & ~head_m
glove_m = arm_m & GLOVE_CUT
sleeve_m = arm_m & ~GLOVE_CUT
torso_m = biggest(strong & TORSO_LIMIT & ~head_m & ~arm_m & ~STUB)
RESID = poly([(850, 560), (1254, 560), (1254, 700), (850, 700)])  # resíduo do braço do aceno, removido do kit
torso_m &= ~RESID
legs_m = solid & ~head_m & ~arm_m & ~torso_m & ~STUB
boot_l_m = legs_m & BOOT_L
boot_r_m = legs_m & BOOT_R
xs = np.arange(W)[None, :].repeat(H, 0)
LEG_ZONE = poly([(440, 860), (860, 860), (860, 1020), (440, 1020)])
thigh_l_m = legs_m & ~boot_l_m & ~boot_r_m & (xs < 640) & LEG_ZONE
thigh_r_m = legs_m & ~boot_l_m & ~boot_r_m & (xs >= 640) & LEG_ZONE

# ---------------------------------------------------------------- cabeça: apaga o rosto do visor
head = layer_of(head_m)
face_boxes = [(462, 345, 672, 488), (732, 340, 910, 472), (640, 458, 760, 520)]
face_m = np.zeros((H, W), bool)
for x0, y0, x1, y1 in face_boxes:
    box = np.zeros((H, W), bool)
    box[y0:y1, x0:x1] = True
    face_m |= box & (lum > 42) & head_m
face_m = cv2.dilate(face_m.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
head = inpaint(head, face_m, 11)

# contorno do visor: a mancha escura que contém o centro do rosto
dark = ((cv2.cvtColor(head[:, :, :3], cv2.COLOR_BGR2GRAY) < 70) & head_m).astype(np.uint8)
dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
n, lab = cv2.connectedComponents(dark)
visor = (lab == lab[420, 680]).astype(np.uint8)
visor = cv2.morphologyEx(visor, cv2.MORPH_CLOSE, np.ones((31, 31), np.uint8))
cnts, _ = cv2.findContours(visor, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
cnt = max(cnts, key=cv2.contourArea)
cnt = cv2.approxPolyDP(cnt, 2.0, True)[:, 0, :]
visor_path = 'M' + ' L'.join(f'{x},{y}' for x, y in cnt) + ' Z'

# ---------------------------------------------------------------- tronco
torso = layer_of(torso_m)
logo_m = torso_m & LOGO
hsv = cv2.cvtColor(base[:, :, :3], cv2.COLOR_BGR2HSV)
logo_m &= hsv[:, :, 1] > 70
logo_m = biggest(logo_m, keep=2)  # só o 'A' (sem a sombra lilás junto da alça)
logo_m = cv2.dilate(logo_m.astype(np.uint8), np.ones((7, 7), np.uint8)) > 0
logo_m &= torso_m
logo = layer_of(logo_m)
sat_ = hsv[:, :, 1].astype(np.float32)
soft = np.clip((sat_ - 55) / 50, 0, 1)
soft = cv2.GaussianBlur(soft, (0, 0), 1.2) * logo_m
logo[:, :, 3] = (soft * 255).astype(np.uint8)
torso = inpaint(torso, logo_m, 7)
shoulder_cap = disk((478, 722), 52) & arm_m
torso = inpaint(torso, STUB_FILL & solid & ~torso_m, 15)
under_head = UNDER_HEAD & strong & ~RESID & ~torso_m & ~(torso[:, :, 3] > 0)
torso = inpaint(torso, under_head, 15, src=base)

# lado de perto sob o braço (aparece quando ele ergue o braço): mochila roxa, a alça que contorna o
# ombro como um aro e a barra do moletom, reconstruídas com as cores do próprio kit (sem borrão).
yy_, xx_ = np.mgrid[0:H, 0:W]
NZ = poly([(244, 640), (528, 640), (528, 912), (244, 912)]) & ~torso_m
PACK_N = poly([(300, 646), (262, 700), (255, 780), (262, 850), (292, 882), (350, 896), (455, 902), (528, 906), (528, 646)])
good = torso_m & (base[:, :, 3] > 200)
def row_ref(x0, x1, cond):
    out = np.zeros((H, 3), np.float32); have = np.zeros(H, bool)
    for y in range(600, 930):
        xs_ = [x for x in range(x0, x1) if cond[y, x]]
        if xs_:
            out[y] = np.median(base[y, xs_, :3].astype(np.float32), 0); have[y] = True
    hy = np.nonzero(have)[0]
    for y in range(600, 930):
        if not have[y]:
            out[y] = out[hy[np.argmin(np.abs(hy - y))]]
    return out
pack_c = row_ref(262, 330, good & (hsv[:, :, 1] > 90))
pack_c = cv2.GaussianBlur(pack_c[:, None, :], (1, 0), sigmaX=0.1, sigmaY=18)[:, 0, :]  # sem faixas horizontais
hood_c = row_ref(560, 600, good & (hsv[:, :, 1] < 60))
strap_m = good & (hsv[:, :, 1] > 120) & (hsv[:, :, 2] < 200) & poly([(500, 690), (545, 690), (545, 840), (500, 840)])
strap_c = np.median(base[strap_m][:, :3].astype(np.float32), 0)
fillN = np.zeros_like(base)
depth = np.clip(0.86 + 0.14 * (xx_ - 262) / 120, 0.86, 1.0)[:, :, None]  # um pouco mais escuro junto ao moletom? não: mais claro no meio
fillN[:, :, :3] = (pack_c[yy_.clip(0, H - 1)] * np.where(xx_[:, :, None] > 420, 1.0 - (xx_[:, :, None] - 420) / 900, depth)).clip(0, 255).astype(np.uint8)
# aro da alça em volta do ombro
ex_, ey_ = (xx_ - 462) / 92.0, (yy_ - 748) / 116.0
ring = np.abs(np.sqrt(ex_ ** 2 + ey_ ** 2) - 1) < 0.17
shade_r = np.clip(1.15 - 0.35 * (np.sqrt(ex_ ** 2 + ey_ ** 2) - 0.83) / 0.34, 0.75, 1.15)
fillN[ring, :3] = (strap_c[None, :] * shade_r[ring][:, None]).clip(0, 255).astype(np.uint8)
# barra do moletom (continua a barra para a esquerda, arredondando a ponta)
HEM = poly([(528, 846), (478, 846), (462, 866), (458, 890), (466, 906), (528, 906)])
fillN[HEM, :3] = hood_c[yy_.clip(0, H - 1)][HEM].clip(0, 255).astype(np.uint8)
selN = NZ & PACK_N
torso[selN, :3] = fillN[selN, :3]
torso[selN, 3] = 255
torso[NZ & ~PACK_N, 3] = 0
aN = torso[:, :, 3].astype(np.float32)
soft_edge = cv2.GaussianBlur(aN, (0, 0), 1.0)
edge_zone = cv2.dilate(PACK_N.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool) & ~cv2.erode(PACK_N.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool) & NZ
torso[edge_zone, 3] = soft_edge[edge_zone].astype(np.uint8)

# lateral da mochila do lado de longe: camada própria, atrás do braço de longe e na frente das botas.
# O kit corta ali a raiz do braço que acena; reconstruímos a lateral estendendo o roxo de baixo.
yy_, xx_ = np.mgrid[0:H, 0:W]
HOOD_EDGE = [(836, 630), (840, 720), (846, 800), (842, 860), (830, 914)]
PACK_SIL = [(846, 630), (864, 688), (876, 760), (880, 830), (874, 890), (852, 914)]
edge_x = lambda pts: np.interp(yy_, [q[1] for q in pts], [q[0] for q in pts])
xl_, xr_ = edge_x(HOOD_EDGE), edge_x(PACK_SIL)
band = (yy_ >= 636) & (yy_ <= 912) & (xx_ >= xl_ - 8) & (xx_ <= xr_ + 1)
pack_far = np.zeros_like(base)
ref = np.zeros((W, 3), np.float32)
for x in range(800, 890):
    rows = [y for y in range(820, 880) if base[y, x, 3] > 200 and hsv[y, x, 1] > 80]
    if rows:
        ref[x] = np.median(base[rows, x, :3].astype(np.float32), 0)
filled_x = [x for x in range(800, 890) if ref[x].any()]
for x in range(800, 890):
    if not ref[x].any():
        ref[x] = ref[min(filled_x, key=lambda f: abs(f - x))]
shade = 0.78 + 0.22 * np.clip((yy_ - 640) / 140, 0, 1)
synth = ref[np.clip(xx_, 0, W - 1)] * shade[:, :, None]
keep = np.clip((yy_ - 790) / 30, 0, 1) * ((base[:, :, 3] > 200) & (hsv[:, :, 1] > 80))
col = synth * (1 - keep[:, :, None]) + base[:, :, :3].astype(np.float32) * keep[:, :, None]
pack_far[band, :3] = col[band].clip(0, 255).astype(np.uint8)
pack_far[band, 3] = (np.clip(xr_ - xx_ + 1, 0, 1) * 255).astype(np.uint8)[band]
torso[(yy_ >= 630) & (xx_ > xl_) & (yy_ <= 914), 3] = 0

# ---------------------------------------------------------------- braço direito (pendurado) e luva
sleeve = layer_of(sleeve_m)
glove = layer_of(glove_m)
under = arm_m & GLOVE_CUT & ~poly([(240, 862), (300, 856), (480, 876), (560, 880), (560, 1000), (240, 1000)])
sleeve[under] = base[under]  # a manga guarda o começo da luva por baixo (junta sem fresta)


def half_width(layer, c, d):
    """Meia largura do membro na perpendicular ao eixo d, passando por c."""
    n = np.array([-d[1], d[0]])
    out = []
    for sgn in (1, -1):
        r = 0
        while r < 200:
            x, y = (np.array(c) + sgn * n * (r + 1)).round().astype(int)
            if not (0 <= x < W and 0 <= y < H) or layer[y, x, 3] < 60:
                break
            r += 1
        out.append(r)
    return out


def split_limb(layer, A, B, E, cap_a=False):
    """Divide o membro no cotovelo E (eixo A->B). As duas metades ganham o mesmo disco na junta,
    então, quando dobra, a dobra fica redonda e sem fresta. cap_a: tampa redonda no ombro."""
    A, B, E = (np.array(v, float) for v in (A, B, E))
    d = (B - A) / np.linalg.norm(B - A)
    hw = half_width(layer, E, d)
    r = (hw[0] + hw[1]) / 2 * 0.97
    Ec = E + np.array([-d[1], d[0]]) * (hw[0] - hw[1]) / 2  # centro real da seção
    yy, xx = np.mgrid[0:H, 0:W]
    side = (xx - Ec[0]) * d[0] + (yy - Ec[1]) * d[1]
    jd = disk(Ec, r)
    have = layer[:, :, 3] > 0
    filled = inpaint(layer, jd & ~have, 7, src=layer)
    up = np.zeros_like(layer)
    lo = np.zeros_like(layer)
    mu = (have & (side < 4)) | jd  # sobrepõe 4 px sob o antebraço: sem fresta de antialias
    ml = (have & (side >= 0)) | jd
    up[mu] = filled[mu]
    lo[ml] = filled[ml]
    if cap_a:
        ha = half_width(layer, A, d)
        ra = (ha[0] + ha[1]) / 2 * 0.95
        Ac = A + np.array([-d[1], d[0]]) * (ha[0] - ha[1]) / 2
        bare = up.copy()
        cap = disk(Ac, ra) & ~(up[:, :, 3] > 0)
        up = inpaint(up, cap, 7, src=up)
        yy2, xx2 = np.mgrid[0:H, 0:W]
        fe = np.clip((ra - np.hypot(xx2 - Ac[0], yy2 - Ac[1])) / 8, 0, 1)
        up[:, :, 3] = np.where(cap, (up[:, :, 3] * fe).astype(np.uint8), up[:, :, 3])
        return up, lo, [round(Ec[0], 1), round(Ec[1], 1)], round(r, 1), bare
    return up, lo, [round(Ec[0], 1), round(Ec[1], 1)], round(r, 1)


ARM_A, ARM_B = (470, 725), (385, 842)


def finger_layer(P0, P1, r, light=(-0.45, -0.62, 0.64)):
    """Dedo de luva (cápsula) com o mesmo sombreado branco-lilás das luvas oficiais."""
    P0, P1 = np.array(P0, float), np.array(P1, float)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    v = P1 - P0
    L2 = float(v @ v)
    t = np.clip(((xx - P0[0]) * v[0] + (yy - P0[1]) * v[1]) / L2, 0, 1)
    cx, cy = P0[0] + t * v[0], P0[1] + t * v[1]
    dx, dy = xx - cx, yy - cy
    dist = np.sqrt(dx * dx + dy * dy)
    a = np.clip(r - dist + 0.5, 0, 1)
    nz = np.sqrt(np.clip(1 - (dist / r) ** 2, 0, 1))
    Ld = np.array(light) / np.linalg.norm(light)
    dif = np.clip((dx / r) * Ld[0] + (dy / r) * Ld[1] + nz * Ld[2], 0, 1)
    white, shade, rim = np.array([252, 250, 255.]), np.array([196, 182, 240.]), np.array([128, 96, 226.])
    k = (0.25 + 0.75 * dif)[..., None]
    col = shade + (white - shade) * k
    rk = (np.clip((dist / r - 0.78) / 0.22, 0, 1) * (1 - dif))[..., None] * 0.75
    col = col + (rim - col) * rk
    spec = np.clip((dif - 0.93) / 0.07, 0, 1)[..., None] * 0.6
    col = col + (255 - col) * spec
    out = np.zeros((H, W, 4), np.uint8)
    out[..., :3] = col[..., ::-1].clip(0, 255).astype(np.uint8)  # RGB -> BGR
    out[..., 3] = (a * 255).astype(np.uint8)
    return out


ga = glove[:, :, 3] > 128
gy, gx = np.nonzero(ga)
GC = np.array([gx.mean(), gy.mean()])
AX = np.array([372 - 470, 880 - 725], float); AX /= np.linalg.norm(AX)
finger = finger_layer(GC + AX * 20 + np.array([-AX[1], AX[0]]) * -12, GC + AX * 108 + np.array([-AX[1], AX[0]]) * -12, 26)
glove_point = over(glove, finger)
FINGER_TIP = [round(float(v), 1) for v in (GC + AX * 134 + np.array([-AX[1], AX[0]]) * -12)]
FIST_C = [round(float(GC[0]), 1), round(float(GC[1]), 1)]
sleeve_up, sleeve_lo, ELBOW_R, R_ELBOW_R, sleeve_up_far = split_limb(sleeve, ARM_A, (372, 880), (424, 792), cap_a=True)

# ---------------------------------------------------------------- pernas
NAVY = (46, 22, 26, 255)  # BGR: sombra do short
def thigh_layer(m, ext):
    t = layer_of(m)
    fill = ext & ~m
    t[fill] = NAVY
    return t
thigh_l = thigh_layer(thigh_l_m, poly([(472, 872), (636, 872), (636, 912), (472, 912)]) | poly([(478, 985), (606, 985), (606, 1012), (478, 1012)]))
thigh_r = thigh_layer(thigh_r_m, poly([(650, 872), (826, 872), (826, 912), (650, 912)]) | poly([(672, 990), (830, 976), (830, 1010), (672, 1010)]))
boot_l = layer_of(boot_l_m)
boot_r = layer_of(boot_r_m)

# ---------------------------------------------------------------- braço esquerdo (kit oficial do aceno)
def kit(name):
    return cv2.imread(os.path.join(KIT, name), cv2.IMREAD_UNCHANGED)
wave_fore, wave_hand, wave_cuff, strap = kit('02_forearm.png'), kit('03_hand.png'), kit('04_cuff_front.png'), kit('05_strap_front.png')
strap[:, 790:800, 3] = (strap[:, 790:800, 3] * np.linspace(0, 1, 10)[None, :]).astype(np.uint8)  # borda cortada do kit: esfuma
wave_up, wave_lo, ELBOW_L, R_ELBOW_L = split_limb(wave_fore, (826, 748), (1012, 672), (915, 712))

# ---------------------------------------------------------------- exporta
parts = {}
def save(name, img, pivots):
    a = img[:, :, 3]
    ys, xs_ = np.nonzero(a)
    x0, y0, x1, y1 = int(xs_.min()), int(ys.min()), int(xs_.max()) + 1, int(ys.max()) + 1
    crop = img[y0:y1, x0:x1]
    w, h = x1 - x0, y1 - y0
    small = cv2.resize(crop, (max(1, round(w * SCALE)), max(1, round(h * SCALE))), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(OUT, name + '.webp'), small, [cv2.IMWRITE_WEBP_QUALITY, 92])
    parts[name] = {'src': name + '.webp', 'x': x0, 'y': y0, 'w': w, 'h': h, **pivots}
    return img

layers = [
    ('thigh_r', thigh_r, {'pivot': [740, 915]}),
    ('thigh_l', thigh_l, {'pivot': [545, 915]}),
    ('boot_r', boot_r, {'pivot': [760, 992]}),
    ('boot_l', boot_l, {'pivot': [522, 988]}),
    ('torso', torso, {'pivot': [640, 915]}),
    ('pack_far', pack_far, {'pivot': [640, 915]}),
    ('logo', logo, {'pivot': [698, 778]}),
    ('wave_fore', wave_fore, {'pivot': [826, 748]}),
    ('wave_hand', wave_hand, {'pivot': [1012, 672]}),
    ('wave_cuff', wave_cuff, {'pivot': [826, 748]}),
    ('strap', strap, {'pivot': [826, 748]}),
    ('sleeve_r', sleeve, {'pivot': [470, 725]}),
    ('sleeve_up', sleeve_up, {'pivot': [470, 725]}),
    ('sleeve_up_far', sleeve_up_far, {'pivot': [470, 725]}),
    ('sleeve_lo', sleeve_lo, {'pivot': ELBOW_R}),
    ('wave_up', wave_up, {'pivot': [826, 748]}),
    ('wave_lo', wave_lo, {'pivot': ELBOW_L}),
    ('glove_r', glove, {'pivot': [385, 842]}),
    ('glove_point', glove_point, {'pivot': [385, 842]}),
    ('head', head, {'pivot': [650, 640]}),
]
for name, img, pv in layers:
    save(name, img, pv)

rig = {
    'canvas': [W, H],
    'scale': SCALE,
    'ground': 1182,
    'center': 645,
    'visor': visor_path,
    'parts': parts,
    'joints': {
        'hip_l': [545, 915], 'hip_r': [740, 915], 'knee_l': [522, 988], 'knee_r': [760, 992],
        'waist': [640, 915], 'neck': [650, 640], 'shoulder_r': [470, 725], 'wrist_r': [385, 842],
        'shoulder_l': [826, 748], 'wrist_l': [1012, 672], 'shoulder_l_down': [815, 725], 'wrist_l_down': [900, 842],
        'elbow_r': ELBOW_R, 'elbow_l': ELBOW_L, 'finger_tip': FINGER_TIP, 'fist_c': FIST_C,
    },
    'ring': {'c': [625, 410], 'a': 484, 'b': 214, 'rot': -12.3},
    'star': [992, 234],
    'face': {
        'eye_l': [566, 425], 'eye_r': [818, 415], 'mouth': [701, 488],
    },
}
with open(os.path.join(OUT, 'rig.json'), 'w', encoding='utf-8') as f:
    json.dump(rig, f, indent=1)


# ---------------------------------------------------------------- conferência
def over(top, bot):
    ta = top[:, :, 3:4] / 255.0
    ba = bot[:, :, 3:4] / 255.0
    oa = ta + ba * (1 - ta)
    oc = (top[:, :, :3] * ta + bot[:, :, :3] * ba * (1 - ta)) / np.maximum(oa, 1e-6)
    return np.dstack([oc, oa * 255]).round().clip(0, 255).astype(np.uint8)


if PREVIEW:
    order = ['thigh_r', 'thigh_l', 'boot_r', 'boot_l', 'torso', 'logo', 'sleeve_r', 'glove_r', 'head', 'wave_fore', 'wave_hand', 'wave_cuff', 'strap']
    imgs = dict((n, i) for n, i, _ in layers)
    acc = np.zeros_like(base)
    for n in order:
        acc = over(imgs[n], acc)
    def flat(x):
        a = x[:, :, 3:4] / 255.0
        return (x[:, :, :3] * a + 225 * (1 - a)).astype(np.uint8)
    tiles = [flat(acc)]
    for n in ['head', 'torso', 'thigh_l', 'boot_l', 'sleeve_r', 'glove_r']:
        tiles.append(flat(imgs[n]))
    row = np.hstack([cv2.resize(t, (500, 500), interpolation=cv2.INTER_AREA) for t in tiles])
    cv2.imwrite(os.path.join(PREVIEW, 'rig_parts.png'), row)
    cv2.imwrite(os.path.join(PREVIEW, 'rig_reassembled.png'), flat(acc))
print('ok', len(parts), 'partes; visor', len(cnt), 'pontos')


# ================================================================ pose cards (kits oficiais inteiros)
KITS = r'C:\Users\lucas\AndroidStudioProjects\aprovaura-brand\aurudo-animation-kit'
CARDS = {
    'think': ('thinking-tap', [('particles', '01_particles.png', None), ('base', '02_base_body.png', None),
                               ('hand', '03_hand.png', [700, 670])]),
    'celebrate': ('celebrating', [('particles', '01_particles.png', None), ('base', '02_base_body.png', None),
                                  ('arm', '03_right_arm.png', [404, 582])]),
    'study': ('studying-tap', [('base', '01_base_body.png', None), ('hand', '02_hand.png', [512, 872]),
                               ('knee', '03_knee_front.png', None), ('lid', '04_lid_front.png', None)]),
    'farm': ('perfect-farm-aura', [('base', '01_base_body.png', None), ('orb', '04_aura_orb.png', [1027, 208]),
                                   ('arm', '02_left_arm.png', [850, 650]), ('helmet', '05_helmet_front.png', None)]),
    'frustrated': ('frustrated', [('sparks', '01_sparks.png', None), ('scribble', '02_scribble.png', [1061, 227]),
                                  ('base', '03_base_body.png', None)]),
}


def visor_box(img):
    a = img[:, :, 3] > 200
    g = cv2.cvtColor(img[:, :, :3], cv2.COLOR_BGR2GRAY)
    dark = (a & (g < 60)).astype(np.uint8)
    dark[img.shape[0] // 2:] = 0
    dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(dark)
    i = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    x, y, w, h = stats[i, :4]
    return int(x), int(y), int(w), int(h)


nx, ny, nw, nh = visor_box(base)
cards = {}
for cname, (folder, layers_) in CARDS.items():
    entries = []
    full = None
    for lname, fname, pivot in layers_:
        img = cv2.imread(os.path.join(KITS, folder, fname), cv2.IMREAD_UNCHANGED)
        if lname == 'base':
            full = img
        a = img[:, :, 3]
        ys, xs_ = np.nonzero(a)
        x0, y0, x1, y1 = int(xs_.min()), int(ys.min()), int(xs_.max()) + 1, int(ys.max()) + 1
        crop = img[y0:y1, x0:x1]
        w, h = x1 - x0, y1 - y0
        small = cv2.resize(crop, (round(w * SCALE), round(h * SCALE)), interpolation=cv2.INTER_AREA)
        fn = f'card_{cname}_{lname}.webp'
        cv2.imwrite(os.path.join(OUT, fn), small, [cv2.IMWRITE_WEBP_QUALITY, 92])
        e = {'name': lname, 'src': fn, 'x': x0, 'y': y0, 'w': w, 'h': h}
        if pivot:
            e['pivot'] = pivot
        entries.append(e)
    vx, vy, vw, vh = visor_box(full)
    k = nw / vw
    fa = full[:, :, 3] > 128
    ys, xs_ = np.nonzero(fa)
    bottom = int(ys.max())
    feet = fa[bottom - 120:bottom + 1]
    fx = np.nonzero(feet.any(0))[0]
    cx = (int(fx.min()) + int(fx.max())) / 2
    # cartão -> canvas do rig: escala k em torno do (cx, bottom), levando-o a (center, ground)
    cards[cname] = {'layers': entries, 'k': round(k, 4), 'anchor': [cx, bottom], 'visor': [vx, vy, vw, vh]}

rig['cards'] = cards
with open(os.path.join(OUT, 'rig.json'), 'w', encoding='utf-8') as f:
    json.dump(rig, f, indent=1)
with open(os.path.join(OUT, 'rig-data.js'), 'w', encoding='utf-8') as f:
    f.write('window.AURUDO_RIG = ' + json.dumps(rig) + ';\n')
print('cards', {k: (v['k'], v['anchor']) for k, v in cards.items()}, 'visor neutro', (nx, ny, nw, nh))
