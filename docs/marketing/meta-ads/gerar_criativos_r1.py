"""Rodada 1 (R$ 500): 4 conceitos x 2 formatos (1080x1350 e 1080x1920) em criativos/r1. Uso: python gerar_criativos_r1.py"""
from PIL import Image, ImageDraw, ImageFont
import os
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
SHOT = os.path.join(R, 'docs', 'screenshots', 'pt-BR')
LOGO = os.path.join(R, 'lib', 'assets', 'branding', 'aprovaura_wordmark_dark.png')
OUT = os.path.join(R, 'docs', 'marketing', 'meta-ads', 'criativos', 'r1'); os.makedirs(OUT, exist_ok=True)
F = r'C:\Windows\Fonts'
BOLD, LIGHT = os.path.join(F, 'segoeuib.ttf'), os.path.join(F, 'segoeuil.ttf')
ARTES = [
    ('cr01_enem2027', 'mock-question', ['Sua preparação para o', 'ENEM 2027 começa agora'], 'Questões comentadas, simulados e revisão de erros'),
    ('cr02_concursos', 'practice', ['Estude para seu próximo', 'concurso de onde estiver'], 'Questões comentadas por disciplina'),
    ('cr03_redacao', 'essay-correcting', ['Pratique sua redação e', 'veja onde melhorar'], 'Feedback por inteligência artificial'),
    ('cr04_custobeneficio', 'home', ['Questões, simulados e', 'redação em um só app'], 'Premium R$ 19,90/mês · 3 dias grátis'),
]

def fundo(W, H):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=(int(35 + 24 * t), int(21 + 9 * t), int(78 + 39 * t)))
    return im

def fit(d, txt, path, size, maxw):
    while size > 30:
        f = ImageFont.truetype(path, size)
        if d.textlength(txt, font=f) <= maxw: return f
        size -= 2
    return ImageFont.truetype(path, size)

def arte(nome, shot, linhas, sub, W, H):
    im = fundo(W, H); d = ImageDraw.Draw(im)
    logo = Image.open(LOGO).convert('RGBA'); lw = 370; logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    OFF = 0 if H == 1350 else 170
    im.paste(logo, (72, 62 + OFF), logo)
    # selo "Gratuito agora"
    f = ImageFont.truetype(BOLD, 30); t = '3 dias grátis'; tw = d.textlength(t, font=f)
    x1 = W - 72; x0 = x1 - tw - 56
    d.rounded_rectangle([x0, 84 + OFF, x1, 140 + OFF], radius=28, fill=(250, 204, 21))
    d.text(((x0 + x1) / 2, 112 + OFF), t, font=f, fill=(35, 21, 78), anchor='mm')
    y = 205 + OFF
    for l in linhas:
        d.text((72, y), l, font=fit(d, l, BOLD, 82, W - 144), fill='white'); y += 100
    d.text((72, y + 12), sub, font=fit(d, sub, LIGHT, 42, W - 144), fill=(214, 200, 245))
    # celular
    pw, top, b = (470, 515, 7) if H == 1350 else (560, 780, 8)
    s = Image.open(os.path.join(SHOT, shot + '.webp')).convert('RGB'); s = s.resize((pw, int(s.height * pw / s.width)), Image.LANCZOS)
    x = (W - pw) // 2
    ph = H - top
    mask = Image.new('L', (pw + 2 * b, ph + 2 * b), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw + 2 * b - 1, ph + 2 * b + 80], radius=62, fill=255)
    frame = Image.new('RGB', mask.size, (245, 245, 250)); im.paste(frame, (x - b, top - b), mask)
    m2 = Image.new('L', (pw, ph), 0); ImageDraw.Draw(m2).rounded_rectangle([0, 0, pw - 1, ph + 80], radius=56, fill=255)
    im.paste(s.crop((0, 0, pw, ph)), (x, top), m2)
    im.save(os.path.join(OUT, nome), optimize=True)

if __name__ == '__main__':
    for n, sh, l, sub in ARTES:
        arte(n + '_1080x1350.png', sh, l, sub, 1080, 1350)
        arte(n + '_1080x1920.png', sh, l, sub, 1080, 1920)
