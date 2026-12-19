"""Nucleo: traduz itens por segmento (TM -> provedor), valida, grava checkpoint por item."""
import concurrent.futures as cf
import json
import os
import sys
import threading
import time
from datetime import datetime, timezone

from . import protect as P
from . import providers as PV
from . import validate as V
from .store import Store, sha

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANG = {'pt': 'pt', 'en': 'en', 'es': 'es'}


def load_config(path=None):
    cfg = {'db': os.path.join(HERE, 'state', 'te.sqlite'), 'glossaries': os.path.join(HERE, 'glossaries'),
           'providers': {}, 'workers': 4, 'auto_translate': False}
    path = path or os.path.join(HERE, 'te_config.json')
    if os.path.exists(path):
        cfg.update(json.load(open(path, encoding='utf-8')))
    os.makedirs(os.path.dirname(cfg['db']), exist_ok=True)
    return cfg


def period():
    return datetime.now(timezone.utc).strftime('%Y-%m')


def glossary(gdir, subject):
    """-> (hash, {'en': [(pt, alvo)], 'es': [...]}) ordenado por tamanho desc; 'keep' mantem o termo."""
    terms, keep = {}, []
    for name in ('_common', subject):
        p = os.path.join(gdir, name + '.json')
        if name and os.path.exists(p):
            g = json.load(open(p, encoding='utf-8'))
            terms.update(g.get('terms', {}))
            keep += g.get('keep', [])
    out = {}
    for lang in ('en', 'es'):
        lst = [(k, v[lang]) for k, v in terms.items() if v.get(lang)] + [(k, k) for k in keep]
        out[lang] = sorted(lst, key=lambda x: -len(x[0]))
    return sha(json.dumps(out, sort_keys=True))[:12], out


class Engine:
    def __init__(self, cfg, store=None):
        self.cfg = cfg
        self.store = store or Store(cfg['db'])
        self._gl = {}
        self.stop = threading.Event()
        self.stats = {'items': 0, 'segs_tm': 0, 'segs_mt': 0, 'chars': 0}

    def provider(self, name):
        if not self.cfg.get('auto_translate'):
            raise PV.ProviderError('traducao automatica DESATIVADA (decisao: traducoes sao feitas pelo GPT; use pack/import). '
                                   'Para reativar: "auto_translate": true em te_config.json')
        p = PV.get(name, self.cfg['providers'].get(name, {}))
        why = p.missing()
        if why:
            raise PV.ProviderError('%s nao configurado: %s' % (name, why))
        return p

    def gl(self, subject):
        if subject not in self._gl:
            self._gl[subject] = glossary(self.cfg['glossaries'], subject)
        return self._gl[subject]

    # ---- traducao de um item ----
    def translate_item(self, it, prov):
        lang, kind = it['lang'], it['kind']
        ghash, g = self.gl(it['subject'])
        docs = []  # (campo, indice|None, prot, template, segs)
        src = it['fields']
        for f in V.TEXT[kind]:
            if src.get(f):
                docs.append((f, None, src[f]))
        for f in V.LISTS[kind]:
            for i, x in enumerate(src.get(f) or []):
                docs.append((f, i, x))
        built = []
        for f, i, text in docs:
            pr = P.Prot()
            tpl, segs = P.split_doc(text, pr, g[lang])
            built.append((f, i, pr, tpl, segs))
        # TM por segmento (chave = texto original do segmento + idioma + versao do glossario)
        key = lambda pr, s: sha('%s|%s|%s' % (lang, ghash, pr.restore(s, 'src')))
        todo, done = {}, {}
        for _, _, pr, _, segs in built:
            for s in segs:
                k = key(pr, s)
                hit = self.store.tm_get(k)
                if hit is not None:
                    done[k] = hit
                    self.stats['segs_tm'] += 1
                else:
                    todo[k] = (pr, s)
        problems, chars = [], 0
        keys = list(todo)
        batches, cur, n = [], [], 0
        for k in keys:
            w = P.to_wire(todo[k][1], prov.html)
            if cur and (len(cur) >= prov.max_items or n + len(w) > prov.max_chars):
                batches.append(cur)
                cur, n = [], 0
            cur.append((k, w))
            n += len(w)
        if cur:
            batches.append(cur)
        for b in batches:
            if self.stop.is_set():
                raise PV.QuotaExceeded('execucao interrompida')
            nchars = sum(len(w) for _, w in b)
            limit = prov.monthly_limit()
            if not self.store.reserve(prov.name, period(), nchars, limit):
                raise PV.QuotaExceeded('franquia gratuita de %s esgotada (limite de seguranca %s caracteres/mes)' % (prov.name, limit))
            try:
                prov.throttle(nchars)
                outs = prov.translate([w for _, w in b], 'pt', lang)
            except Exception:
                self.store.refund(prov.name, period(), nchars)
                raise
            if len(outs) != len(b):
                raise PV.ProviderError('provedor devolveu %d de %d segmentos' % (len(outs), len(b)))
            chars += nchars
            self.stats['chars'] += nchars
            self.stats['segs_mt'] += len(b)
            for (k, _), o in zip(b, outs):
                pr, s = todo[k]
                md = P.from_wire(o, prov.html)
                bad = P.wire_ok(s, md)
                if bad:
                    problems.append({'sev': 'error', 'field': '?', 'msg': 'segmento %s: %s' % (k[:8], bad)})
                    continue
                final = pr.restore(md)
                done[k] = final
                self.store.tm_put(k, lang, pr.restore(s, 'src'), final, prov.name)
        # montagem
        out = {}
        for f, i, pr, tpl, segs in built:
            if any(key(pr, s) not in done for s in segs):
                continue
            text = P.join_doc(tpl, [done[key(pr, s)] for s in segs], pr)
            if i is None:
                out[f] = text
            else:
                out.setdefault(f, [])
                out[f] += [''] * (i - len(out[f])) + [text]
        if not any(p['sev'] == 'error' for p in problems):
            problems += V.check(kind, src, out, lang)
        bad = any(p['sev'] == 'error' for p in problems)
        return ('review' if bad else 'done'), out, problems, chars

    # ---- execucao em lote ----
    def run(self, kinds, langs, provider, workers=None, limit=None, max_chars=None, retranslate_stale=False, log=sys.stderr):
        prov = self.provider(provider)
        workers = max(1, min(workers or self.cfg['workers'], prov.max_workers))
        st = ('pending', 'error') + (('stale',) if retranslate_stale else ())
        items = self.store.pending(kinds, langs, st, limit=limit)
        res = {'provider': provider, 'selected': len(items), 'done': 0, 'review': 0, 'error': 0, 'stopped': None}
        t0 = time.time()
        spent = [0]

        def work(it):
            try:
                if self.stop.is_set():
                    return it, None
                return it, self.translate_item(it, prov)
            except PV.QuotaExceeded as e:
                self.stop.set()
                return it, e
            except Exception as e:
                return it, e

        it_iter = iter(items)
        with cf.ThreadPoolExecutor(workers) as ex:
            live = set()
            try:
                while True:
                    while len(live) < workers * 2 and not self.stop.is_set():
                        if max_chars and spent[0] >= max_chars:
                            self.stop.set()
                            res['stopped'] = 'orcamento de caracteres da execucao atingido'
                            break
                        nxt = next(it_iter, None)
                        if nxt is None:
                            break
                        live.add(ex.submit(work, nxt))
                    if not live:
                        break
                    fin, live = cf.wait(live, return_when=cf.FIRST_COMPLETED)
                    for f in fin:
                        it, r = f.result()
                        if r is None:
                            continue
                        if isinstance(r, PV.QuotaExceeded):
                            res['stopped'] = str(r)
                            continue
                        if isinstance(r, Exception):
                            self.store.set_result(it['kind'], it['id'], it['lang'], 'error', prov.name, None,
                                                  [{'sev': 'error', 'field': '', 'msg': str(r)[:300]}], 0, it['src_hash'])
                            res['error'] += 1
                            continue
                        status, out, problems, chars = r
                        spent[0] += chars
                        self.store.set_result(it['kind'], it['id'], it['lang'], status, prov.name, out, problems, chars, it['src_hash'])
                        res[status] += 1
                        self.stats['items'] += 1
                        n = res['done'] + res['review'] + res['error']
                        if n % 25 == 0:
                            print('[te] %d/%d itens (%.0fs)' % (n, len(items), time.time() - t0), file=log, flush=True)
            except KeyboardInterrupt:
                self.stop.set()
                res['stopped'] = 'interrompido (Ctrl-C); progresso salvo, rode de novo para retomar'
                for f in live:
                    f.cancel()
        res['seconds'] = round(time.time() - t0, 1)
        res.update(self.stats)
        return res
