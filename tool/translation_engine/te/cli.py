import argparse
import json
import os
import sys
import time

from . import adapters, gpt, report
from . import providers as PV
from .engine import Engine, load_config
from .export import export
from .store import Store

KINDS = ['question', 'flashcard', 'sheet']


def out(o):
    print(json.dumps(o, ensure_ascii=False, indent=1))


def do_ingest(eng, paths, langs):
    n = 0
    for p in adapters.expand(paths):
        for r in adapters.sources(p):
            eng.store.ingest(r, langs)
            n += 1
    return {'fontes_lidas': n, 'idiomas': langs}


def do_seed(eng, paths):
    seen, dup, per = set(), 0, {}
    for p in adapters.expand(paths):
        for kind, id_, lang, f, origin, h, subj, ver in adapters.seeds(p):
            eng.store.seed(kind, id_, lang, f, origin, h, subj, ver)
            if (kind, id_, lang) in seen:
                dup += 1  # pacotes R01-R06 sao cumulativos: a mesma traducao aparece em varios zips
            seen.add((kind, id_, lang))
            per[origin.split(':')[0]] = per.get(origin.split(':')[0], 0) + 1
    return {'traducoes_unicas': len(seen), 'repetidas_entre_pacotes': dup, 'linhas_lidas_por_origem': per}


def plan(eng, kinds, langs, provider):
    items = eng.store.pending(kinds, langs, ('pending', 'error'), max_tries=99)
    chars = sum(len(json.dumps(i['fields'], ensure_ascii=False)) for i in items)
    p = PV.get(provider, eng.cfg['providers'].get(provider, {}))
    lim = p.monthly_limit()
    from .engine import period
    used = eng.store.usage(provider, period())
    return {'itens_pendentes': len(items), 'caracteres_estimados_max': chars,
            'provedor': provider, 'configurado': p.missing() or 'ok', 'gratuito_local': p.local,
            'quota': None if lim is None else {'usado': used, 'limite_seguranca': lim, 'cabe': used + chars <= lim},
            'nota': 'estimativa maxima: segmentos ja na memoria de traducao nao consomem franquia'}


def compare(cfg, sample, provs, langs, outdir):
    os.makedirs(outdir, exist_ok=True)
    recs = adapters.sources(sample)
    main = Store(cfg['db'])
    ref = {(k, i, l): json.loads(f) for k, i, l, f in main.q("select kind,id,lang,fields from items where status='existing'")}
    res, texts = {}, {}
    for name in provs:
        c = dict(cfg, db=os.path.join(outdir, 'cmp_%s.sqlite' % name))
        if os.path.exists(c['db']):
            os.remove(c['db'])
        e = Engine(c)
        try:
            e.provider(name)
        except Exception as ex:
            res[name] = {'status': 'nao executado', 'motivo': str(ex)}
            continue
        for r in recs:
            e.store.ingest(r, langs)
        t0 = time.time()
        r = e.run(KINDS, langs, name, workers=2)
        rows = e.store.q('select kind,id,lang,status,fields,problems from items')
        sc, nprob = [], {'error': 0, 'warn': 0}
        for k, i, l, st, f, pr in rows:
            f = json.loads(f or 'null')
            texts[(name, k, i, l)] = report.flat(f)
            for p in json.loads(pr or '[]'):
                nprob[p['sev']] += 1
            if f and (k, i, l) in ref:
                sc.append(report.chrf(report.flat(f), report.flat(ref[(k, i, l)])))
        res[name] = {'status': 'ok', 'itens': len(rows), 'aprovados_validacao': sum(1 for x in rows if x[3] == 'done'),
                     'em_revisao': sum(1 for x in rows if x[3] == 'review'), 'erros_execucao': r['error'],
                     'problemas': nprob, 'caracteres_enviados': r['chars'], 'segundos': round(time.time() - t0, 1),
                     'chrF_vs_existente_media': round(sum(sc) / len(sc), 1) if sc else None, 'n_com_referencia': len(sc)}
    names = [n for n in provs if res[n]['status'] == 'ok']
    agree = {}
    for a in names:
        for b in names:
            if a < b:
                v = [report.chrf(texts[(a,) + k], texts[(b,) + k]) for k in {x[1:] for x in texts if x[0] == a}
                     if texts.get((b,) + k) and texts[(a,) + k]]
                agree['%s~%s' % (a, b)] = round(sum(v) / len(v), 1) if v else None
    summary = {'amostra': len(recs), 'idiomas': langs, 'provedores': res, 'concordancia_chrF_entre_provedores': agree,
               'aviso': 'chrF mede similaridade com a traducao existente (rascunho de IA), nao qualidade absoluta; revisar amostras'}
    open(os.path.join(outdir, 'comparativo.json'), 'w', encoding='utf-8').write(json.dumps(summary, ensure_ascii=False, indent=1))
    return summary


def main(argv=None):
    ap = argparse.ArgumentParser(prog='te', description='Translation Engine do AprovAura (PT-BR -> EN/ES)')
    ap.add_argument('--config')
    sp = ap.add_subparsers(dest='cmd', required=True)
    for n in ('ingest', 'seed'):
        s = sp.add_parser(n)
        s.add_argument('paths', nargs='+')
        s.add_argument('--langs', default='en,es')
    s = sp.add_parser('plan')
    s.add_argument('--provider', default='libre')
    s.add_argument('--kinds', default=','.join(KINDS))
    s.add_argument('--langs', default='en,es')
    s = sp.add_parser('run')
    s.add_argument('--provider', required=True)
    s.add_argument('--kinds', default=','.join(KINDS))
    s.add_argument('--langs', default='en,es')
    s.add_argument('--workers', type=int)
    s.add_argument('--limit', type=int)
    s.add_argument('--max-chars', type=int)
    s.add_argument('--retranslate-stale', action='store_true')
    sp.add_parser('status')
    s = sp.add_parser('review')
    s.add_argument('-n', type=int, default=8)
    s = sp.add_parser('show')
    s.add_argument('kind'); s.add_argument('id'); s.add_argument('lang')
    s = sp.add_parser('export')
    s.add_argument('--out', default=None)
    s.add_argument('--kinds', default=','.join(KINDS))
    s.add_argument('--langs', default='en,es')
    s.add_argument('--include-existing', action='store_true')
    s.add_argument('--dry-run', action='store_true')
    s = sp.add_parser('compare')
    s.add_argument('sample')
    s.add_argument('--providers', default='azure,google,libre,ollama')
    s.add_argument('--langs', default='en,es')
    s.add_argument('--out', default=None)
    s = sp.add_parser('reconcile', help='carrega a presenca de traducoes em producao (JSON de leitura) e marca o que ja existe')
    s.add_argument('prod_json')
    sp.add_parser('dedupe', help='copia traducoes para fontes identicas (0 tokens)')
    s = sp.add_parser('pack', help='megapacote(s) para o GPT: 100 fichas ou 300 questoes, EN+ES, lotes internos')
    s.add_argument('kind', choices=['sheet', 'question', 'flashcard'])
    s.add_argument('--items', type=int, help='itens por megapacote (padrao 100 fichas / 300 questoes)')
    s.add_argument('--megas', type=int, default=1)
    s.add_argument('--max-chars', type=int, default=24000, help='tamanho de cada lote interno')
    sp.add_parser('pilot', help='pacote piloto real e pequeno (fichas + questoes variadas)')
    s = sp.add_parser('resume', help='re-empacota so os lotes do megapacote que ainda nao voltaram')
    s.add_argument('mega')
    sp.add_parser('progress')
    s = sp.add_parser('import', help='importa .json, pasta ou .zip com varios saida_*.json (parciais aceitos)')
    s.add_argument('paths', nargs='+')
    s = sp.add_parser('fixpack', help='pacotes de correcao so com os problemas')
    s.add_argument('--max-chars', type=int, default=24000)
    s = sp.add_parser('mcp')
    a = ap.parse_args(argv)
    cfg = load_config(a.config)
    if a.cmd == 'mcp':
        from .mcp_server import serve
        return serve(cfg)
    split = lambda v: [x for x in v.split(',') if x]
    if a.cmd == 'compare':
        return out(compare(cfg, a.sample, split(a.providers), split(a.langs), a.out or os.path.join(os.path.dirname(cfg['db']), 'compare')))
    eng = Engine(cfg)
    if a.cmd == 'reconcile':
        return out(gpt.reconcile(eng.store, json.load(open(a.prod_json, encoding='utf-8'))))
    if a.cmd == 'dedupe':
        return out({'copiadas': gpt.dedupe(eng.store)})
    if a.cmd == 'pack':
        gpt.dedupe(eng.store)
        return out(gpt.pack(eng.store, cfg, a.kind, a.items, a.megas, a.max_chars))
    if a.cmd == 'pilot':
        return out(gpt.pilot(eng.store, cfg))
    if a.cmd == 'resume':
        return out(gpt.resume(eng.store, cfg, a.mega))
    if a.cmd == 'progress':
        return out(gpt.progress(eng.store))
    if a.cmd == 'import':
        return out([gpt.import_path(eng.store, p) for p in a.paths])
    if a.cmd == 'fixpack':
        return out(gpt.fixpack(eng.store, cfg, max_chars=a.max_chars))
    if a.cmd == 'ingest':
        out(do_ingest(eng, a.paths, split(a.langs)))
    elif a.cmd == 'seed':
        out(do_seed(eng, a.paths))
    elif a.cmd == 'plan':
        out(plan(eng, split(a.kinds), split(a.langs), a.provider))
    elif a.cmd == 'run':
        out(eng.run(split(a.kinds), split(a.langs), a.provider, a.workers, a.limit, a.max_chars, a.retranslate_stale))
    elif a.cmd == 'status':
        out(report.stats(eng.store, cfg))
    elif a.cmd == 'review':
        out(report.review(eng.store, a.n))
    elif a.cmd == 'show':
        out(report.show(eng.store, a.kind, a.id, a.lang))
    elif a.cmd == 'export':
        out(export(eng.store, a.out or os.path.join(os.path.dirname(cfg['db']), 'export'), split(a.kinds), split(a.langs),
                   a.include_existing, dry=a.dry_run))


if __name__ == '__main__':
    sys.exit(main())
