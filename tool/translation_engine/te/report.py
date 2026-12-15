"""Saidas compactas para o Claude: estatisticas, erros agrupados e amostras curtas. Nunca despeja textos em massa."""
import json
import random
import re
from collections import Counter

from . import providers as PV
from .engine import period


def stats(store, cfg):
    by = {}
    for k, l, s, n in store.q('select kind,lang,status,count(*) from items group by 1,2,3'):
        by.setdefault('%s/%s' % (k, l), {})[s] = n
    quota = {}
    for name in ('azure', 'google'):
        lim = PV.PROVIDERS[name](cfg['providers'].get(name, {})).monthly_limit()
        used = store.usage(name, period())
        quota[name] = {'usado': used, 'limite_seguranca': lim, 'restante': lim - used}
    err = Counter()
    for (p,) in store.q("select problems from items where status in ('review','error','stale')"):
        for x in json.loads(p or '[]'):
            err[re.sub(r'[\d\[\]]+', '#', x['msg'])[:90]] += 1
    org = Counter()
    for o, n in store.q('select origin,count(*) from items where origin is not null group by 1'):
        org[':'.join(o.split(':')[:2]) if o.startswith('existing') else o] += n
    return {'itens': by, 'origens': dict(org),
            'tm_segmentos': store.q('select count(*) from tm')[0][0], 'quota_mes': quota, 'periodo': period(),
            'problemas_mais_comuns': err.most_common(8),
            'avisos_em_itens_done': store.q("select count(*) from items where status='done' and problems like '%\"warn\"%'")[0][0]}


def _clip(s, n):
    s = s if isinstance(s, str) else json.dumps(s, ensure_ascii=False)
    return s if len(s) <= n else s[:n] + '...'


def _loc(store, kind, id_, lang):
    r = store.q('select i.fields,s.fields from items i join sources s using(kind,id) where kind=? and id=? and lang=?', (kind, id_, lang))
    return (json.loads(r[0][0] or 'null'), json.loads(r[0][1])) if r else (None, None)


def review(store, n=8, clip=160, seed=1):
    """Amostra: itens em revisao/erro + avisos + checagem aleatoria de 'done'."""
    rnd = random.Random(seed)
    pick = []
    for cond, take in (("status in ('review','error','stale')", n), ("status='done' and problems like '%\"warn\"%'", n // 2),
                       ("status='done'", max(2, n // 4))):
        r = store.q('select kind,id,lang,status,problems from items where %s' % cond)
        rnd.shuffle(r)
        pick += r[:take]
    out = []
    for kind, id_, lang, st, pr in pick:
        t, s = _loc(store, kind, id_, lang)
        probs = json.loads(pr or '[]')
        f = (probs[0]['field'] if probs and probs[0].get('field') not in ('', '?', None) else None)
        base = f.split('[')[0] if f else None
        a, b = (s or {}).get(base) if base else None, (t or {}).get(base) if base else None
        if f and '[' in f:
            i = int(f.split('[')[1][:-1])
            a, b = (a or [None] * (i + 1))[i], (b or [None] * (i + 1))[i] if b else None
        out.append({'kind': kind, 'id': id_, 'lang': lang, 'status': st, 'problemas': [p['msg'][:120] for p in probs[:3]],
                    'campo': f, 'origem': _clip(a, clip) if a else None, 'traducao': _clip(b, clip) if b else None})
    return out


def show(store, kind, id_, lang, clip=600):
    t, s = _loc(store, kind, id_, lang)
    return {'origem': {k: _clip(v, clip) for k, v in (s or {}).items()}, 'traducao': {k: _clip(v, clip) for k, v in (t or {}).items()}}


# ---- comparacao entre provedores ----
def chrf(h, r, n=6, beta=2):
    h, r = (re.sub(r'\s+', '', x) for x in (h, r))
    if not h or not r:
        return 0.0
    ps, rs = [], []
    for k in range(1, n + 1):
        H = Counter(h[i:i + k] for i in range(len(h) - k + 1))
        R = Counter(r[i:i + k] for i in range(len(r) - k + 1))
        ov = sum((H & R).values())
        ps.append(ov / max(1, sum(H.values())))
        rs.append(ov / max(1, sum(R.values())))
    p, q = sum(ps) / n, sum(rs) / n
    return 0.0 if p + q == 0 else 100 * (1 + beta ** 2) * p * q / (beta ** 2 * p + q)


def flat(fields):
    out = []
    for v in (fields or {}).values():
        out += v if isinstance(v, list) else [v]
    return '\n'.join(x for x in out if x)
