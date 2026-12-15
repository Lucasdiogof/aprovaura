"""Portao de qualidade SEM IA paga: sinais baratos (negacao, siglas, omissao), retrotraducao (LibreTranslate local)
e juiz LLM local (Ollama). So o que for sinalizado vai para revisao por IA mais capaz."""
import json
import re
from collections import Counter

from . import providers as PV
from .protect import RX_TOK
from .report import chrf

NEG = {
    'pt': r"\b(n[aã]o|nunca|jamais|nenhum[a]?s?|nem|sem|exceto|salvo|incorret[oa]s?|errad[oa]s?|fals[oa]s?|inv[aá]lid[oa]s?|ilegal|ileg[ií]tim[oa]s?|vedad[oa]s?|proibid[oa]s?|inadmiss[ií]vel)\b",
    'en': r"\b(not|n't|never|no|none|neither|nor|without|except|incorrect|wrong|false|invalid|illegal|unlawful|prohibited|forbidden|inadmissible|cannot|unless)\b",
    'es': r"\b(no|nunca|jam[aá]s|ning[uú]n[oa]?s?|ni|sin|excepto|salvo|incorrect[oa]s?|err[oó]ne[oa]s?|fals[oa]s?|inv[aá]lid[oa]s?|ilegal|prohibid[oa]s?|inadmisible)\b",
}
_ACR = re.compile(r'\b[A-ZÁÉÍÓÚÂÊÔÃÕÇ]{2,}\b')
_SENT = re.compile(r'[.!?;:]\s+|\n+')


def _txt(fields):
    out = []
    for v in (fields or {}).values():
        out += v if isinstance(v, list) else [v]
    return '\n'.join(x for x in out if x)


def _clean(t):
    return RX_TOK.sub(' ', re.sub(r'\$\$.+?\$\$|\$[^$\n]+\$|```.*?```|`[^`\n]+`', ' ', t, flags=re.S))


def cheap(src, tgt, lang):
    """Sinais deterministicos. -> lista de nomes de sinais."""
    s, t = _clean(_txt(src)), _clean(_txt(tgt))
    sig = []
    ns, nt = len(re.findall(NEG['pt'], s, re.I)), len(re.findall(NEG[lang], t, re.I))
    if abs(ns - nt) >= 1 and (ns == 0 or nt == 0 or abs(ns - nt) >= 2):
        sig.append('negacao')
    a, b = Counter(_ACR.findall(s)), Counter(_ACR.findall(t))
    if sum((a - b).values()) > 0 and sum((a - b).values()) >= max(1, sum(a.values()) // 4):
        sig.append('siglas')
    ss, st = len([x for x in _SENT.split(s) if len(x.split()) >= 3]), len([x for x in _SENT.split(t) if len(x.split()) >= 3])
    if ss >= 3 and st < ss * 0.8:
        sig.append('omissao')
    if len(s) > 80 and (len(t) / len(s) < 0.7 or len(t) / len(s) > 1.45):
        sig.append('tamanho')
    return sig


def _chunks(text, n=900):
    out, cur = [], ''
    for ln in text.split('\n'):
        if cur and len(cur) + len(ln) > n:
            out.append(cur)
            cur = ''
        cur += ln + '\n'
    return out + ([cur] if cur.strip() else [])


def back(src, tgt, lang, libre, floor=45.0):
    """Retrotraduz (lang->pt) com LibreTranslate e compara com a fonte (chrF). -> (score, sinais)."""
    t = _clean(_txt(tgt))
    parts = _chunks(t)
    bt = libre.translate(parts, lang, 'pt') if parts else []
    sc = chrf(' '.join(bt), _clean(_txt(src)))
    return sc, (['retrotraducao'] if sc < floor else [])


_JUDGE = ('You are a strict QA reviewer of translations of Brazilian exam/study material. SOURCE is Brazilian Portuguese; '
          'TRANSLATION is %s. Report only REAL defects: omitted content, added content, changed meaning, negation or quantifier errors, '
          'wrong technical/legal/scientific terminology, altered numbers or formulas, or text left untranslated by mistake '
          '(foreign-language exam text may stay). Ignore style and word choice. '
          'Reply with JSON only: {"verdict":"ok"} or {"verdict":"defect","issues":["short description"]}.')


def judge(src, tgt, lang, llm_cfg=None):
    """Juiz LLM local. -> (veredito, issues)."""
    llm = PV.Ollama(llm_cfg or {})
    msg = 'SOURCE:\n%s\n\nTRANSLATION:\n%s' % (_txt(src), _txt(tgt))
    r = PV.http_json(llm.cfg.get('url', 'http://localhost:11434') + '/api/chat', {
        'model': llm.cfg.get('judge_model', llm.cfg.get('model', 'gemma3:12b')), 'stream': False, 'format': 'json',
        'options': {'temperature': 0, 'num_ctx': 8192},
        'messages': [{'role': 'system', 'content': _JUDGE % {'en': 'American English', 'es': 'Latin American Spanish'}[lang]},
                     {'role': 'user', 'content': msg}]}, {}, timeout=600)
    try:
        j = json.loads(r['message']['content'])
        return j.get('verdict', 'ok'), j.get('issues', [])
    except Exception:
        return 'ok', ['juiz sem JSON valido']
