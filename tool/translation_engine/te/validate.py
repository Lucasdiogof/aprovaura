"""Validacao estrutural automatica. Severidade: 'error' bloqueia exportacao; 'warn' vai para amostra de revisao."""
import re

from .lang import is_foreign, pt_words
from .protect import Prot, _SEP_ROW

TEXT = {'question': ['prompt', 'explanation'], 'flashcard': ['front_md', 'back_md', 'hint_md'], 'sheet': ['title', 'body_md']}
LISTS = {'question': ['options'], 'flashcard': [], 'sheet': []}
LIMITS = {'flashcard': {'front_md': 600, 'back_md': 2000, 'hint_md': 600}}
_PT_ONLY = re.compile(r'[ãõç]|\b(não|também|são|então|você|através|isso|pelo|pela|após|ção|ções)\b', re.I)
_NUM = re.compile(r'\d+(?:[.,]\d+)*')


def _shape(text):
    s = []
    for ln in text.strip().split('\n'):  # espacos/linhas em branco nas pontas nao contam
        t = ln.strip()
        if not t:
            s.append('b')
        elif t.startswith('```'):
            s.append('f')
        elif _SEP_ROW.match(ln) and '|' in ln:
            s.append('s%d' % ln.count('|'))
        elif t.startswith('|'):
            s.append('r%d' % ln.count('|'))
        elif re.match(r'#{1,6}\s', t):
            s.append('h%d' % len(t.split()[0]))
        elif re.match(r'([-*+]|\d+[.)])\s', t):
            s.append('l')
        elif t.startswith('>'):
            s.append('q')
        else:
            s.append('p')
    return s


def _opaque(text):
    p = Prot()
    rest = p.protect(text)
    return sorted(x[0] for x in p.t), re.sub(r'XQ\d+X', ' ', rest)


def field(label, src, tgt, lang):
    out = []
    err = lambda m: out.append({'sev': 'error', 'field': label, 'msg': m})
    warn = lambda m: out.append({'sev': 'warn', 'field': label, 'msg': m})
    if not tgt or not tgt.strip():
        err('vazio')
        return out
    if _shape(src) != _shape(tgt):
        err('estrutura markdown diferente (linhas/titulos/listas/tabelas)')
    so, srest = _opaque(src)
    to, trest = _opaque(tgt)
    trest = re.sub(r'\b\d{2}(?:st|nd|rd|th)[ -]century', '', trest)  # EN: 'XX century' -> '20th century' (romano no original)
    if so != to:
        err('LaTeX/codigo/URL/alternativas alterados: %d -> %d' % (len(so), len(to)))
    ns = sorted(re.sub(r'[.,]', '', n) for n in _NUM.findall(srest))
    nt = sorted(re.sub(r'[.,]', '', n) for n in _NUM.findall(trest))
    if ns != nt:
        err('numeros diferentes: %s -> %s' % (ns[:6], nt[:6]))
    if src.count('**') != tgt.count('**'):
        warn('negritos: %d -> %d' % (src.count('**') // 2, tgt.count('**') // 2))
    if len(src) >= 40:
        r = len(tgt) / len(src)
        if not 0.55 <= r <= 1.7:
            err('tamanho fora da faixa (razao %.2f)' % r)
        if tgt.strip() == src.strip() and not is_foreign(src) and pt_words(src) >= 2:
            err('identico ao original (nao traduzido)')
    n = len(_PT_ONLY.findall(trest))
    if n >= 3:
        warn('possivel portugues residual (%d marcas)' % n)
    if re.search(r'XQ\d+X|</?(span|b|i)\b', tgt):
        err('marcador interno sobrando')
    return out


def check(kind, src, tgt, lang):
    out = []
    for f in TEXT[kind]:
        if src.get(f):
            out += field(f, src[f], tgt.get(f) or '', lang)
        elif tgt.get(f):
            out.append({'sev': 'error', 'field': f, 'msg': 'traducao de campo vazio na origem'})
    for f in LISTS[kind]:
        a, b = src.get(f) or [], tgt.get(f) or []
        if len(a) != len(b):
            out.append({'sev': 'error', 'field': f, 'msg': 'quantidade de alternativas %d -> %d (gabarito quebraria)' % (len(a), len(b))})
            continue
        for i, (x, y) in enumerate(zip(a, b)):
            out += field('%s[%d]' % (f, i), x, y, lang)
        if len(set(x.strip().lower() for x in b)) < len(set(x.strip().lower() for x in a)):
            out.append({'sev': 'error', 'field': f, 'msg': 'alternativas distintas viraram iguais'})
    for f, lim in LIMITS.get(kind, {}).items():
        if tgt.get(f) and len(tgt[f]) > lim:
            out.append({'sev': 'error', 'field': f, 'msg': 'excede %d caracteres (%d)' % (lim, len(tgt[f]))})
    return out
