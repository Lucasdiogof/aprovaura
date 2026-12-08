"""Gera as 4 artes 1080x1350 do AprovAura (Meta Ads). Uso: python gerar_criativos.py  (a partir da raiz do repo)."""
from PIL import Image, ImageDraw, ImageFont
import os
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
SHOT = os.path.join(R, 'docs', 'screenshots', 'pt-BR')
LOGO = os.path.join(R, 'lib', 'assets', 'branding', 'aprovaura_wordmark_dark.png')
OUT = os.path.join(R, 'docs', 'marketing', 'meta-ads', 'criativos')
F = r'C:\Windows\Fonts'
BOLD, LIGHT = os.path.join(F, 'segoeuib.ttf'), os.path.join(F, 'segoeuil.ttf')
W, H = 1080, 1350
ARTES = [
    ('aprovaura_1_questoes_1080x1350.png', 'practice', ['+15 mil questões', 'para praticar'], 'Escolha a matéria e comece agora'),
    ('aprovaura_2_comentadas_1080x1350.png', 'trail-question', ['Todas as questões', 'com explicação'], 'Entenda o porquê de cada resposta'),
    ('aprovaura_3_enem_1080x1350.png', 'trail', ['ENEM, vestibulares', 'e concursos'], 'Questões por matéria, no seu ritmo'),
    ('aprovaura_4_experiencia_1080x1350.png', 'mock-build', ['Monte seu simulado', 'pelo celular'], 'Escolha matérias, nível e número de questões'),
]

def fundo():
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

def arte(nome, shot, linhas, sub):
    im = fundo(); d = ImageDraw.Draw(im)
    logo = Image.open(LOGO).convert('RGBA'); lw = 370; logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    im.paste(logo, (72, 62), logo)
    # selo "Gratuito agora"
    f = ImageFont.truetype(BOLD, 30); t = 'Gratuito agora'; tw = d.textlength(t, font=f)
    x1 = W - 72; x0 = x1 - tw - 56
    d.rounded_rectangle([x0, 84, x1, 140], radius=28, fill=(250, 204, 21))
    d.text(((x0 + x1) / 2, 112), t, font=f, fill=(35, 21, 78), anchor='mm')
    y = 205
    for l in linhas:
        d.text((72, y), l, font=fit(d, l, BOLD, 82, W - 144), fill='white'); y += 100
    d.text((72, y + 12), sub, font=fit(d, sub, LIGHT, 42, W - 144), fill=(214, 200, 245))
    # celular
    pw, top, b = 470, 515, 7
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
    for a in ARTES: arte(*a)
