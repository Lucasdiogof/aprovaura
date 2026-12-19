"""Protege o que NAO se traduz (LaTeX, codigo, URLs, gabarito inline, termos de glossario),
divide o Markdown em segmentos traduziveis preservando a estrutura linha a linha e reconstroi."""
import html
import re

from .lang import is_foreign

TOK = 'XQ{}X'
RX_TOK = re.compile(r'XQ(\d+)X', re.I)
RX_SPAN = re.compile(r'<span[^>]*>\s*(XQ\d+X)\s*</span>', re.I)
RX_MARK = re.compile(r'\x00(\d+)\x00')

_PROTECT = [  # a ordem importa: blocos maiores primeiro
    re.compile(r'```.*?```', re.S),
    re.compile(r'\$\$.+?\$\$', re.S),
    re.compile(r'(?<![\w$\\])\$(?=\S)[^$\n]*?\S\$(?![\w$])|(?<![\w$\\])\$\S\$(?![\w$])'),
    re.compile(r'`[^`\n]+`'),
    re.compile(r'\]\([^)\s]*\)'),
    re.compile(r'https?://[^\s)\]>]+'),
    re.compile(r'</?[a-zA-Z][^>\n]*>'),
    re.compile(r'\(\s*[A-E]\s*\)|(?<![\w])[A-E]\)'),  # (C) / C) -> referencia a alternativa
]
_PREFIX = re.compile(r'^(\s*(?:>\s?)*(?:#{1,6}\s+|[-*+]\s+|\d+[.)]\s+)?(?:\[[ xX]\]\s+)?)(.*)$', re.S)
_SEP_ROW = re.compile(r'^\s*\|?[\s:|-]*-[\s:|-]*\|?\s*$')


class Prot:
    """Tabela de tokens de UM documento: lista de (original, valor_final)."""

    def __init__(self):
        self.t = []

    def add(self, src, val=None):
        self.t.append((src, src if val is None else val))
        return TOK.format(len(self.t) - 1)

    def protect(self, text):
        for rx in _PROTECT:
            text = rx.sub(lambda m: self.add(m.group(0)), text)
        return text

    def glossary(self, text, terms):
        """terms: lista [(termo_pt, valor_alvo)] ja ordenada por tamanho desc."""
        for src, val in terms:
            def rep(m, val=val):
                v = val
                if m.group(0)[:1].isupper() and v[:1].islower():
                    v = v[:1].upper() + v[1:]
                return self.add(m.group(0), v)
            text = re.sub(r'(?<!\w)' + re.escape(src) + r'(?!\w)', rep, text, flags=re.I)
        return text

    def restore(self, text, use='val'):
        i = 1 if use == 'val' else 0
        return RX_TOK.sub(lambda m: self.t[int(m.group(1))][i], text)


def has_letters(s):
    s = RX_TOK.sub('', s)
    return bool(re.search(r'[^\W\d_]', s)) and not is_foreign(s)  # texto ja em ES/EN (disciplinas de idiomas) fica como esta


def split_doc(text, prot, terms=()):
    """-> (template com marcadores \\x00i\\x00, segmentos[str tokenizados])."""
    text = prot.protect(text)
    if terms:
        text = prot.glossary(text, terms)
    segs, out = [], []

    def seg(core):
        if not has_letters(core):
            return core
        segs.append(core)
        return '\x00%d\x00' % (len(segs) - 1)

    for line in text.split('\n'):
        if _SEP_ROW.match(line) and '|' in line:
            out.append(line)
        elif line.lstrip().startswith('|'):
            cells = line.split('|')
            for k, c in enumerate(cells):
                core = c.strip()
                if core:
                    a = c.index(core)
                    cells[k] = c[:a] + seg(core) + c[a + len(core):]
            out.append('|'.join(cells))
        else:
            pre, rest = _PREFIX.match(line).groups()
            core = rest.strip()
            if core:
                a = rest.index(core)
                rest = rest[:a] + seg(core) + rest[a + len(core):]
            out.append(pre + rest)
    return '\n'.join(out), segs


def join_doc(template, translated, prot):
    return prot.restore(RX_MARK.sub(lambda m: translated[int(m.group(1))], template))


def tokens_of(s):
    return sorted(int(x) for x in RX_TOK.findall(s))


# ---- ida/volta do formato enviado ao provedor (HTML minimo) ----
def to_wire(seg, as_html=True):
    if not as_html:  # LLMs entendem Markdown nativo: sem conversao para HTML
        return seg
    s = html.escape(seg, quote=False)
    s = re.sub(r'\*\*(.+?)\*\*|__(.+?)__', lambda m: '<b>%s</b>' % (m.group(1) or m.group(2)), s)
    s = re.sub(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])', r'<i>\1</i>', s)
    s = re.sub(r'(?<!\w)_(?!\s)(.+?)(?<!\s)_(?!\w)', r'<i>\1</i>', s)
    return RX_TOK.sub(lambda m: '<span class="notranslate" translate="no">%s</span>' % m.group(0), s)


def from_wire(out, as_html=True):
    if not as_html:
        return RX_SPAN.sub(r'\1', out).strip()
    s = RX_SPAN.sub(r'\1', out)
    s = re.sub(r'<b>\s*', '**', s, flags=re.I)
    s = re.sub(r'\s*</b>', '**', s, flags=re.I)
    s = re.sub(r'<i>\s*', '*', s, flags=re.I)
    s = re.sub(r'\s*</i>', '*', s, flags=re.I)
    return html.unescape(s)


def wire_ok(seg, out_md):
    """Segmento traduzido (ja em Markdown, tokens ainda nao restaurados) preserva tokens e enfase?"""
    if tokens_of(seg) != tokens_of(out_md):
        return 'tokens'
    if re.search(r'</?[a-zA-Z][^>]*>', out_md):
        return 'tags_inesperadas'
    if len(re.findall(r'\*\*(.+?)\*\*|__(.+?)__', seg)) != out_md.count('**') // 2:
        return 'negrito'
    return None
