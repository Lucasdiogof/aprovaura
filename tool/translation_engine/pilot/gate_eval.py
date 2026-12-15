"""Mede o portao de qualidade: falso-positivo em traducoes boas (referencias GPT/Claude) e recall em erros injetados.
Uso: python gate_eval.py <state/te.sqlite> <eval.jsonl> <saida.json> [--judge] [--per 2]"""
import copy
import json
import random
import re
import sqlite3
import sys
import time

sys.path.insert(0, __file__.rsplit('pilot', 1)[0])
from te import gate, providers as PV, validate as V  # noqa: E402

db, sample, out = sys.argv[1:4]
USE_JUDGE = '--judge' in sys.argv
PER = int(sys.argv[sys.argv.index('--per') + 1]) if '--per' in sys.argv else 2
rnd = random.Random(11)
d = sqlite3.connect(db)
ids = [json.loads(l)['id'] for l in open(sample, encoding='utf-8')]
SENT = re.compile(r'(?<=[.!?])\s+')
NEGSUB = {'en': [(r'\bis not\b', 'is'), (r'\bare not\b', 'are'), (r'\bis\b', 'is not'), (r'\bare\b', 'are not'), (r'\bcan\b', 'cannot'), (r'\bcorrect\b', 'incorrect')],
          'es': [(r'\bno es\b', 'es'), (r'\bes\b', 'no es'), (r'\bson\b', 'no son'), (r'\bcorrecta\b', 'incorrecta'), (r'\bcorrecto\b', 'incorrecto')]}


def keyof(kind, f):
    return 'body_md' if kind == 'sheet' else ('explanation' if f.get('explanation') else 'prompt')


def corrupt(kind, src, ref, lang, typ):
    f = copy.deepcopy(ref)
    k = keyof(kind, f)
    t = f[k]
    if typ == 'omissao':
        lines = t.split('\n')
        c = [i for i, ln in enumerate(lines) if len(SENT.split(ln)) >= 2 and not ln.lstrip().startswith(('|', '$'))]
        if not c:
            return None
        i = rnd.choice(c)
        ss = SENT.split(lines[i])
        del ss[rnd.randrange(len(ss))]
        lines[i] = ' '.join(ss)
        f[k] = '\n'.join(lines)
    elif typ == 'negacao':
        for pat, rep in rnd.sample(NEGSUB[lang], len(NEGSUB[lang])):
            if re.search(pat, t):
                f[k] = re.sub(pat, rep, t, count=1)
                break
        else:
            return None
    elif typ == 'numero':
        m = [x for x in re.finditer(r'(?<![\w$.])\d+(?![\w$])', re.sub(r'\$[^$]+\$', lambda s: ' ' * len(s.group(0)), t))]
        if not m:
            return None
        x = rnd.choice(m)
        n = str(int(x.group(0)) + rnd.choice([1, 2, 10]))
        f[k] = t[:x.start()] + n + t[x.end():]
    elif typ == 'termo':
        ws = list(dict.fromkeys(w for w in re.findall(r'\b[^\W\d_]{8,}\b', t)))
        if len(ws) < 2:
            return None
        a, b = rnd.sample(ws, 2)
        f[k] = t.replace(a, b, 1)
    elif typ == 'invencao':
        extra = {'en': ' This rule always applies without exception.', 'es': ' Esta regla siempre se aplica sin excepcion.'}[lang]
        lines = t.split('\n')
        c = [i for i, ln in enumerate(lines) if len(ln) > 60 and not ln.lstrip().startswith(('|', '#', '$'))]
        if not c:
            return None
        i = rnd.choice(c)
        lines[i] += extra
        f[k] = '\n'.join(lines)
    elif typ == 'sem_traduzir':
        s0 = src.get(k) if isinstance(src.get(k), str) else None
        if not s0:
            return None
        p = [x for x in SENT.split(s0) if 40 < len(x) < 300]
        ss = SENT.split(t)
        if not p or len(ss) < 2:
            return None
        ss[rnd.randrange(len(ss))] = rnd.choice(p)
        f[k] = ' '.join(ss) if '\n' not in t else t.replace(SENT.split(t)[0], p[0], 1)
    return f if f[k] != t else None


libre = PV.get('libre', {'url': 'http://localhost:5000'})
rows = []
for id_ in ids:
    kind, s = d.execute('select kind,fields from sources where id=?', (id_,)).fetchone()
    src = json.loads(s)
    for lang in ('en', 'es'):
        ref = json.loads(d.execute("select fields from items where id=? and lang=? and status='existing'", (id_, lang)).fetchone()[0])
        rows.append(('limpa', kind, id_, lang, src, ref))
        types = ['omissao', 'negacao', 'numero', 'termo', 'invencao', 'sem_traduzir']
        rnd.shuffle(types)
        n = 0
        for typ in types:
            if n >= PER:
                break
            c = corrupt(kind, src, ref, lang, typ)
            if c:
                rows.append((typ, kind, id_, lang, src, c))
                n += 1

res = []
t0 = time.time()
for typ, kind, id_, lang, src, tgt in rows:
    hard = [p['msg'][:50] for p in V.check(kind, src, tgt, lang) if p['sev'] == 'error']
    cheap = gate.cheap(src, tgt, lang)
    sc, bk = gate.back(src, tgt, lang, libre)
    jv = None
    if USE_JUDGE:
        jv = gate.judge(src, tgt, lang)[0]
    res.append(dict(typ=typ, kind=kind, id=id_, lang=lang, hard=bool(hard), cheap=cheap, back=round(sc, 1), judge=jv))
json.dump(res, open(out, 'w'), ensure_ascii=False)
print('itens', len(res), 'segundos', round(time.time() - t0))
