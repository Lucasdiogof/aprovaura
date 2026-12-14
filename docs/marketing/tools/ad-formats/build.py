"""Gera as versões de veiculação de um anúncio vertical aprovado (index.html, 1080x1920).

Formatos:
  reels    1080x1920  9:16 com o conteúdo na área segura do Reels/Stories (14% em cima, 35% embaixo, 6% nas laterais)
  feed     1080x1350  4:5 para o feed do Meta
  youtube  1920x1080  16:9 para o YouTube (in-stream / Demand Gen)

O projeto original não é alterado: cada formato vira um projeto HyperFrames em <projeto>/formatos/<formato>/
(assets copiados), com index.html próprio. Render: hyperframes render <projeto>/formatos/<formato>.

uso: python tools/ad-formats/build.py video-enem [video-concursos ...]
"""
import json, os, re, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))

FORMATS = {
    'reels': {
        'W': 1080, 'H': 1920, 'pill': 0.86, 'logo': (80, 290, 330),
        'css': """
      .scene { padding:395px 80px 0 !important; }
      .h { font-size:84px !important; }
      #s1h { margin-top:40px !important; font-size:88px !important; }
      #s2h, #s3h, #s4h, #s5h { margin-top:0 !important; }
      #s3h { font-size:76px !important; } #s4h { font-size:70px !important; }
      .chips { left:80px !important; right:80px !important; top:600px !important; }
      #s3p { left:540px !important; top:700px !important; width:400px !important; }
      #s4a { left:60px !important; top:650px !important; width:390px !important; }
      #s4b { left:600px !important; top:690px !important; width:390px !important; }
      #s4g { left:80px !important; top:1110px !important; }
      .steps { left:80px !important; right:80px !important; top:500px !important; gap:18px !important; }
      .step { font-size:38px !important; } .num { width:64px !important; height:64px !important; font-size:34px !important; }
      .plabel { left:80px !important; right:80px !important; top:772px !important; font-size:32px !important; }
      .plans { left:80px !important; right:80px !important; top:850px !important; }
      .plan { padding:26px 24px 20px !important; } .plan b { font-size:30px !important; } .plan span { font-size:58px !important; margin:4px 0 2px !important; } .plan i { font-size:30px !important; }
      .cta { left:80px !important; right:80px !important; bottom:auto !important; top:1070px !important; padding:30px !important; font-size:48px !important; }
      .plat { left:80px !important; right:80px !important; bottom:auto !important; top:1196px !important; font-size:30px !important; }
""",
        'lay': {
            's1': {'from': 1250, 'to': 800, 'y': 1560, 'scale': 0.46},
            's2': {'x': 830, 'y': 1610, 'scale': 0.36},
            's3': {'x': 250, 'y': 1560, 'scale': 0.34, 'facing': 1}, 'phone': {'x': 740, 'y': 1100},
            's4': {'x': 820, 'y': 1600, 'scale': 0.3, 'facing': -1, 'look': {'x': 330, 'y': 900}}, 'badge': {'x': 300, 'y': 1150},
            'orbs': [[300, 640], [720, 640], [280, 840], [660, 960], [420, 1100], [260, 1060]],
            'plusDx': 110, 'plusMaxX': 800, 'plusLift': 1, 'confetti': [820, 1360], 'confettiScale': 1,
        },
    },
    'feed': {
        'W': 1080, 'H': 1350, 'pill': 0.8, 'logo': (80, 56, 320),
        'css': """
      .scene { padding:170px 80px 0 !important; }
      .h { font-size:78px !important; }
      #s1h { margin-top:40px !important; font-size:84px !important; }
      #s2h, #s3h, #s4h, #s5h { margin-top:0 !important; }
      #s3h { font-size:68px !important; } #s4h { font-size:62px !important; }
      .chips { left:80px !important; right:80px !important; top:360px !important; }
      #s3p { left:580px !important; top:420px !important; width:360px !important; }
      #s4a { left:60px !important; top:390px !important; width:350px !important; }
      #s4b { left:560px !important; top:420px !important; width:350px !important; }
      #s4g { left:70px !important; top:1000px !important; }
      .steps { left:80px !important; right:80px !important; top:290px !important; gap:24px !important; }
      .step { font-size:36px !important; } .num { width:60px !important; height:60px !important; font-size:32px !important; }
      .plabel { left:80px !important; right:80px !important; top:580px !important; font-size:30px !important; }
      .plans { left:80px !important; right:80px !important; top:630px !important; }
      .plan { padding:30px 24px 24px !important; } .plan b { font-size:30px !important; } .plan span { font-size:60px !important; } .plan i { font-size:28px !important; }
      .cta { left:80px !important; right:80px !important; bottom:auto !important; top:880px !important; padding:32px !important; font-size:48px !important; }
      .plat { left:80px !important; right:80px !important; bottom:auto !important; top:1010px !important; font-size:30px !important; }
""",
        'lay': {
            's1': {'from': 1250, 'to': 820, 'y': 1310, 'scale': 0.4},
            's2': {'x': 880, 'y': 1320, 'scale': 0.3},
            's3': {'x': 230, 'y': 1320, 'scale': 0.3, 'facing': 1}, 'phone': {'x': 760, 'y': 800},
            's4': {'x': 850, 'y': 1335, 'scale': 0.25, 'facing': -1, 'look': {'x': 330, 'y': 700}}, 'badge': {'x': 280, 'y': 1035},
            'orbs': [[280, 400], [700, 400], [260, 560], [640, 680], [400, 820], [240, 900]],
            'plusDx': 110, 'plusMaxX': 800, 'plusLift': 0.8, 'confetti': [850, 1140], 'confettiScale': 0.8,
        },
    },
    'youtube': {
        'W': 1920, 'H': 1080, 'pill': 0.86, 'logo': (120, 60, 360),
        'css': """
      .scene { padding:190px 120px 0 !important; }
      .h { font-size:84px !important; max-width:1060px; }
      #s1h { margin-top:150px !important; font-size:96px !important; max-width:1080px; }
      #s2h, #s3h, #s4h, #s5h { margin-top:0 !important; }
      #s2h { max-width:1400px; }
      #s3h { font-size:78px !important; max-width:1000px; } #s4h { font-size:72px !important; max-width:1000px; }
      .chips { left:120px !important; right:820px !important; top:400px !important; }
      #s3p { left:1300px !important; top:130px !important; width:440px !important; }
      #s4a { left:1080px !important; top:150px !important; width:380px !important; }
      #s4b { left:1500px !important; top:200px !important; width:380px !important; }
      #s4g { left:120px !important; top:560px !important; }
      .steps { left:120px !important; right:980px !important; top:340px !important; gap:34px !important; }
      .step { font-size:40px !important; } .num { width:70px !important; height:70px !important; font-size:36px !important; }
      .plabel { left:1060px !important; right:120px !important; top:190px !important; font-size:32px !important; }
      .plans { left:1060px !important; right:120px !important; top:270px !important; }
      .plan { padding:36px 24px 28px !important; } .plan span { font-size:64px !important; }
      .cta { left:1060px !important; right:120px !important; bottom:auto !important; top:610px !important; padding:36px !important; font-size:50px !important; }
      .plat { left:1060px !important; right:120px !important; bottom:auto !important; top:760px !important; font-size:32px !important; }
""",
        'lay': {
            's1': {'from': 2150, 'to': 1480, 'y': 1010, 'scale': 0.55},
            's2': {'x': 1450, 'y': 1020, 'scale': 0.52},
            's3': {'x': 900, 'y': 1040, 'scale': 0.4, 'facing': 1}, 'phone': {'x': 1450, 'y': 520},
            's4': {'x': 820, 'y': 1050, 'scale': 0.36, 'facing': -1, 'look': {'x': 400, 'y': 600}}, 'badge': {'x': 330, 'y': 600},
            'orbs': [[300, 460], [800, 460], [280, 620], [700, 720], [450, 820], [900, 560]],
            'plusDx': 110, 'plusMaxX': 1700, 'plusLift': 0.9, 'confetti': [820, 650], 'confettiScale': 0.85,
        },
    },
}


def scale_px(m, k):
    return f"{m.group(1)}{round(float(m.group(2)) * k)}px"


def build(proj, name, F):
    W, H = F['W'], F['H']
    src = open(os.path.join(proj, 'index.html'), encoding='utf-8').read()
    s = src.replace('content="width=1080, height=1920"', f'content="width={W}, height={H}"')
    s = s.replace('html, body { width:1080px; height:1920px;', f'html, body {{ width:{W}px; height:{H}px;')
    s = s.replace('#root { position:relative; width:1080px; height:1920px;', f'#root {{ position:relative; width:{W}px; height:{H}px;')
    s = s.replace('data-width="1080" data-height="1920"', f'data-width="{W}" data-height="{H}"')
    # pílulas: mesma proporção do anúncio original, reduzidas para o formato
    pm = re.search(r'\.pill \{ padding:(\d+)px (\d+)px;[^}]*font-size:(\d+)px', src)
    k = F['pill']
    pill = f"      .pill {{ padding:{round(int(pm.group(1)) * k)}px {round(int(pm.group(2)) * k)}px !important; font-size:{round(int(pm.group(3)) * k)}px !important; }}\n" \
           f"      .chips {{ gap:{round(18 * k)}px !important; }}\n"
    s = s.replace('    </style>', F['css'] + pill + '    </style>', 1)
    out = os.path.join(proj, 'formatos', name)
    shutil.copytree(os.path.join(proj, 'assets'), os.path.join(out, 'assets'), dirs_exist_ok=True)
    os.makedirs(os.path.join(out, 'compositions'), exist_ok=True)
    for f in ['hyperframes.json', 'package.json']:
        shutil.copy(os.path.join(proj, f), out)
    pid = f"{os.path.basename(os.path.abspath(proj))}-{name}"
    json.dump({'id': pid, 'name': pid}, open(os.path.join(out, 'meta.json'), 'w'))
    open(os.path.join(out, 'index.html'), 'w', encoding='utf-8').write(s)

    comp = os.path.join(proj, 'compositions')
    dst = os.path.join(out, 'compositions')
    # fundo: posições proporcionais ao novo quadro
    bg = open(os.path.join(comp, 'bg.html'), encoding='utf-8').read()
    bg = re.sub(r'(left:)(-?\d+)px', lambda m: scale_px(m, W / 1080), bg)
    bg = re.sub(r'(top:)(-?\d+)px', lambda m: scale_px(m, H / 1920), bg)
    bg = bg.replace('data-width="1080" data-height="1920"', f'data-width="{W}" data-height="{H}"')
    open(os.path.join(dst, 'bg.html'), 'w', encoding='utf-8').write(bg)
    # faixa de transição: largura/altura e percurso pelo tamanho do quadro
    wp = open(os.path.join(comp, 'wipe.html'), encoding='utf-8').read()
    for a, b in [('width:1800px; height:2320px;', f'width:{W + 720}px; height:{H + 400}px;'),
                 ('-2300', f'-{W + 1220}'),
                 ('x: 1400,', f'x: {W + 320},'), ('x: 1500,', f'x: {W + 420},'),
                 ('data-width="1080" data-height="1920"', f'data-width="{W}" data-height="{H}"')]:
        assert a in wp, a
        wp = wp.replace(a, b)
    open(os.path.join(dst, 'wipe.html'), 'w', encoding='utf-8').write(wp)
    # logo: canto do formato; abertura centralizada no quadro (escala 2)
    lg = open(os.path.join(comp, 'logo.html'), encoding='utf-8').read()
    lx, ly, lw = F['logo']
    lh = lw * 301 / 1400
    for a, b in [('left:108px; top:90px; width:420px;', f'left:{lx}px; top:{ly}px; width:{lw}px;'),
                 ('{ x: 12, y: 790, scale: 2 }', f'{{ x: {round(W / 2 - lw - lx)}, y: {round(H / 2 - lh - ly)}, scale: 2 }}'),
                 ('data-width="1080" data-height="1920"', f'data-width="{W}" data-height="{H}"')]:
        assert a in lg, a
        lg = lg.replace(a, b)
    open(os.path.join(dst, 'logo.html'), 'w', encoding='utf-8').write(lg)
    # Aurudo: mesmo roteiro, posições do formato
    au = open(os.path.join(HERE, 'aurudo.tpl.html'), encoding='utf-8').read()
    au = au.replace('__W__', str(W)).replace('__H__', str(H)).replace('__LAYOUT__', json.dumps(F['lay']))
    au = au.replace('__PLUS__', str(54 if name != 'feed' else 46))
    open(os.path.join(dst, 'aurudo.html'), 'w', encoding='utf-8').write(au)


if __name__ == '__main__':
    only = os.environ.get('FORMATS')
    for proj in sys.argv[1:]:
        for name, F in FORMATS.items():
            if only and name not in only.split(','):
                continue
            build(proj, name, F)
            print(proj, name)
