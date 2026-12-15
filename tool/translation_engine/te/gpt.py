"""Fluxo GPT Work: pacotes enxutos -> traducao pelo GPT -> importacao + validacao estrutural (0 tokens) -> pacotes de correcao.
ATENCAO: validacao estrutural NAO garante qualidade semantica; revisar amostra (te review) antes de publicar."""
import json
import os
import re
import time
import zipfile

from . import validate as V
from .engine import glossary
from .store import canon, sha

CODE = {'question': 'Q', 'sheet': 'S', 'flashcard': 'F'}
FIELDS = {'question': ['prompt', 'options', 'explanation'], 'flashcard': ['front_md', 'back_md', 'hint_md'], 'sheet': ['title', 'body_md']}


def _j(o):
    return json.dumps(o, ensure_ascii=False, separators=(',', ':'))


# ---------------------------------------------------------------- reconciliacao / dedupe
def reconcile(store, rows):
    """rows: {k,id,locale} lidos do Supabase (somente leitura). Marca o que ja esta em producao."""
    store.x('delete from prod')
    with store.lock:
        store.db.execute('begin')
        store.db.executemany('insert or ignore into prod values(?,?,?)', [(r['k'], r['id'], r['locale']) for r in rows])
        store.db.execute('commit')
    n = store.x("update items set status='existing', origin='prod', fields=null, problems=null where status in ('pending','error','stale') "
                "and exists (select 1 from prod p where p.kind=items.kind and p.id=items.id and p.lang=items.lang)").rowcount
    return {'linhas_prod': len(rows), 'pendentes_que_ja_estavam_em_producao': n}


def dedupe(store):
    """Itens pendentes com fonte IDENTICA a de um item ja traduzido recebem a mesma traducao (0 tokens)."""
    rows = store.q("select p.kind,p.id,p.lang,d.fields,d.id from items p join sources sp on sp.kind=p.kind and sp.id=p.id "
                   "join sources sd on sd.kind=sp.kind and sd.src_hash=sp.src_hash and sd.id<>sp.id "
                   "join items d on d.kind=sd.kind and d.id=sd.id and d.lang=p.lang and d.status in ('done','existing') and d.fields is not null "
                   "where p.status in ('pending','error','stale')")
    seen = set()
    for kind, id_, lang, f, did in rows:
        if (kind, id_, lang) in seen:
            continue
        seen.add((kind, id_, lang))
        h = store.q('select src_hash from sources where kind=? and id=?', (kind, id_))[0][0]
        store.set_result(kind, id_, lang, 'done', 'dup:' + did[:8], json.loads(f), [], 0, h)
    return len(seen)


# ---------------------------------------------------------------- pacote
def _prompt(batch, kind, langs, subjects, gdir):
    gl = {}
    for s in sorted(subjects):
        _, g = glossary(gdir, s)
        for lang in ('en', 'es'):
            for pt, v in g[lang]:
                gl.setdefault(pt, {})[lang] = v
    lines = ['%s = %s' % (pt, ' | '.join('%s: %s' % (l, v) for l, v in sorted(d.items()))) for pt, d in sorted(gl.items())]
    L = {'en': 'ingles americano didatico', 'es': 'espanhol neutro latino-americano (sem lusismos)'}
    tgt = ', '.join('"%s" = %s' % (l, L[l]) for l in langs)
    fields = ', '.join(FIELDS[kind])
    return f"""# Lote {batch} - traduzir PT-BR -> {', '.join(langs)}
Anexo: `entrada.json` = {{"b":"{batch}","t":[{{"k":N,"l":[idiomas],"f":{{campos em portugues}}}}]}}. Campos: {fields}.
Entregue SOMENTE um arquivo JSON `saida_{batch}.json`: {{"b":"{batch}","t":[{{"k":N,"en":{{campos}},"es":{{campos}}}}]}} (apenas os idiomas em "l"; {tgt}). Sem comentarios nem relatorio no chat.

Regras (inegociaveis):
- Traduza TUDO, sem resumir, omitir, acrescentar, reordenar ou "melhorar". Mesmos nomes de campo; `options` = lista com o mesmo numero e ordem de itens (o gabarito e posicional).
- Markdown identico linha a linha: mesmos `##`, listas, negritos, tabelas (mesmas linhas/colunas), linhas em branco. Traduza titulos, cabecalhos e o texto dentro de celulas de tabela.
- Formulas LaTeX (`$...$`, `$$...$$`), codigo, URLs, numeros, siglas de leis/artigos (Lei 8.666/1993, CF/88) e referencias a alternativas ("(C)") ficam IDENTICOS. Nao converta formato numerico.
- Texto que ja esta em ingles/espanhol (provas de idiomas) permanece como esta.
- Preserve negacoes, quantificadores e a opiniao de certo/errado; terminologia tecnica/juridica correta e consistente; sem portugues residual (exceto nomes proprios e termos institucionais brasileiros, mantidos entre aspas com traducao curta na 1a ocorrencia).
- Nao altere `k`.
""" + ('\nGlossario (use exatamente):\n' + '\n'.join(lines) + '\n' if lines else '')


def pack(store, cfg, kinds, max_chars=24000, max_batches=4, out=None, langs=('en', 'es')):
    out = out or os.path.join(os.path.dirname(cfg['db']), 'gpt')
    have_fc_src = store.q("select count(*) from prod where kind='flashcard_src'")[0][0] > 0
    res = []
    for kind in kinds:
        rows = store.q(
            "select s.id,s.subject,s.version,s.fields,s.src_hash,group_concat(i.lang) from sources s join items i on i.kind=s.kind and i.id=s.id "
            "where s.kind=? and i.status in ('pending','error','stale') and not exists (select 1 from batch_items b where b.kind=s.kind and b.id=s.id "
            "and b.state='open') and not exists (select 1 from sources s2 join batch_items b2 on b2.kind=s2.kind and b2.id=s2.id and b2.state='open' "
            "where s2.kind=s.kind and s2.src_hash=s.src_hash) group by s.id order by s.subject,s.id", (kind,))
        seen, cur, n, blocked = set(), [], 0, 0
        batches = []
        for id_, subj, ver, f, h, ls in rows:
            if kind == 'flashcard' and have_fc_src and not store.q("select 1 from prod where kind='flashcard_src' and id=?", (id_,)):
                blocked += 1  # flashcard ainda nao existe em producao: a FK de flashcard_translations impediria o INSERT
                continue
            if h in seen:
                continue  # fonte identica a outra do lote: dedupe() copia depois
            seen.add(h)
            need = [l for l in langs if l in ls.split(',')]
            it = {'k': 0, 'l': need, 'f': json.loads(f)}
            size = len(_j(it)) + 12
            if cur and n + size > max_chars:
                batches.append(cur)
                cur, n = [], 0
            cur.append((id_, subj, ver, h, it))
            n += size
        if cur:
            batches.append(cur)
        existing = store.q('select count(*) from batches where kind=?', (kind,))[0][0]
        for bi, b in enumerate(batches[:max_batches]):
            bid = '%s%03d' % (CODE[kind], existing + bi + 1)
            d = os.path.join(out, bid)
            os.makedirs(d, exist_ok=True)
            tasks, man = [], {}
            for k, (id_, subj, ver, h, it) in enumerate(b, 1):
                it['k'] = k
                tasks.append(it)
                man[k] = {'id': id_, 'subject': subj, 'version': ver, 'h': h, 'l': it['l']}
            langs_used = sorted({l for t in tasks for l in t['l']})
            body = _j({'b': bid, 't': tasks})
            prompt = _prompt(bid, kind, langs_used, {m['subject'] for m in man.values()}, cfg['glossaries'])
            open(os.path.join(d, 'entrada.json'), 'w', encoding='utf-8').write(body)
            open(os.path.join(d, 'prompt.md'), 'w', encoding='utf-8').write(prompt)
            with zipfile.ZipFile(os.path.join(out, bid + '.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
                z.write(os.path.join(d, 'entrada.json'), 'entrada.json')
                z.write(os.path.join(d, 'prompt.md'), 'prompt.md')
            store.x('insert or replace into batches values(?,?,?,?,?)', (bid, kind, time.time(), 'open', _j({'items': man, 'fix': False})))
            for k, m in man.items():
                store.x("insert or replace into batch_items values(?,?,?,?,'open')", (bid, m['id'], kind, k))
            res.append({'lote': bid, 'itens': len(tasks), 'chars_entrada': len(body), 'chars_prompt': len(prompt),
                        'arquivos': os.path.join(out, bid + '.zip')})
        if blocked:
            res.append({'aviso': '%d flashcards nao existem em producao (FK): importar os cartoes antes de traduzir' % blocked})
    return res


# ---------------------------------------------------------------- importacao
def _loads(path):
    t = open(path, encoding='utf-8-sig').read().strip()
    t = re.sub(r'^```(?:json)?\s*|\s*```$', '', t)
    return json.loads(t)


def _norm(kind, v):
    if not isinstance(v, dict):
        return None
    f = {}
    for k in FIELDS[kind]:
        x = v.get(k)
        if x is None or x == '':
            continue
        f[k] = [str(o) for o in x] if k == 'options' and isinstance(x, list) else (x if isinstance(x, str) else str(x))
    return f


def _src(store, kind, id_):
    r = store.q('select fields,src_hash from sources where kind=? and id=?', (kind, id_))
    return (json.loads(r[0][0]), r[0][1]) if r else (None, None)


def _setf(fields, label, val):
    m = re.fullmatch(r'(\w+)\[(\d+)\]', label)
    if m:
        a = fields.setdefault(m.group(1), [])
        i = int(m.group(2))
        a += [''] * (i + 1 - len(a))
        a[i] = val
    else:
        fields[label] = val


def import_file(store, path):
    d = _loads(path)
    bid = d.get('b') if isinstance(d, dict) else None
    bid = bid or (re.search(r'[QSF]\d{3}(?:f\d+)?', os.path.basename(path)) or [None])[0]
    row = store.q('select kind,manifest from batches where id=?', (bid,))
    if not row:
        raise ValueError('lote desconhecido: %s' % bid)
    kind, man = row[0][0], json.loads(row[0][1])
    items = man['items']
    tasks = d['t'] if isinstance(d, dict) else d
    r = {'lote': bid, 'ok': 0, 'revisar': 0, 'omitidos': 0, 'duplicados': 0, 'desconhecidos': 0, 'fonte_alterada': 0}
    probs, seen = {}, set()
    for t in tasks:
        k = str(t.get('k'))
        if k not in items:
            r['desconhecidos'] += 1
            continue
        if k in seen:
            r['duplicados'] += 1
            continue
        seen.add(k)
        m = items[k]
        src, cur = _src(store, kind, m['id'])
        if man.get('fix'):
            _apply_fix(store, kind, m, t, r, probs)
            continue
        if src is None or cur != m['h']:
            r['fonte_alterada'] += 1
            for l in m['l']:
                store.x("update items set status='stale' where kind=? and id=? and lang=?", (kind, m['id'], l))
            continue
        for l in m['l']:
            f = _norm(kind, t.get(l))
            if not f:
                r['omitidos'] += 1
                continue
            pr = V.check(kind, src, f, l)
            bad = any(p['sev'] == 'error' for p in pr)
            store.set_result(kind, m['id'], l, 'review' if bad else 'done', 'gpt:' + bid, f, pr, 0, cur)
            r['revisar' if bad else 'ok'] += 1
            for p in pr:
                if p['sev'] == 'error':
                    key = re.sub(r'[\d\[\]]+', '#', p['msg'])[:60]
                    probs[key] = probs.get(key, 0) + 1
    r['omitidos'] += sum(len(items[k]['l']) for k in items if k not in seen)
    store.x("update batch_items set state='imported' where batch=?", (bid,))
    store.x("update batches set state='imported' where id=?", (bid,))
    r['problemas_mais_comuns'] = sorted(probs.items(), key=lambda x: -x[1])[:5]
    r['copiadas_de_fontes_identicas'] = dedupe(store)
    r['aviso'] = 'validacao estrutural, nao semantica'
    return r


# ---------------------------------------------------------------- correcao
def fixpack(store, cfg, out=None, max_chars=24000):
    """Pacotes SO com o que falhou: campo com erro (PT + traducao atual + erro) ou item omitido por inteiro."""
    out = out or os.path.join(os.path.dirname(cfg['db']), 'gpt')
    tasks = []
    for kind, id_, lang, f, pr in store.q("select kind,id,lang,fields,problems from items where status='review' and origin like 'gpt:%' "
                                          "and not exists (select 1 from batch_items b where b.kind=items.kind and b.id=items.id and b.state='open')"):
        src, h = _src(store, kind, id_)
        f, pr = json.loads(f or '{}'), json.loads(pr or '[]')
        for fld in dict.fromkeys(p['field'] for p in pr if p['sev'] == 'error' and p.get('field')):
            m = re.fullmatch(r'(\w+)\[(\d+)\]', fld)
            a = src.get(m.group(1), [None] * 99)[int(m.group(2))] if m else src.get(fld)
            c = (f.get(m.group(1)) or [])[int(m.group(2))] if m and len(f.get(m.group(1)) or []) > int(m.group(2)) else (None if m else f.get(fld))
            tasks.append((kind, id_, lang, {'c': fld, 'pt': a, 'gpt': c, 'e': '; '.join(p['msg'][:80] for p in pr if p.get('field') == fld and p['sev'] == 'error')}))
    for kind, id_, lang, st in store.q("select kind,id,lang,status from items where status in ('pending','error') and exists "
                                       "(select 1 from batch_items b where b.kind=items.kind and b.id=items.id and b.state='imported') and not exists "
                                       "(select 1 from batch_items b where b.kind=items.kind and b.id=items.id and b.state='open')"):
        src, _ = _src(store, kind, id_)
        tasks.append((kind, id_, lang, {'c': '*', 'pt': src, 'e': 'omitido'}))
    res = []
    for kind in sorted({t[0] for t in tasks}):
        cur, n, parts = [], 0, []
        for t in [t for t in tasks if t[0] == kind]:
            size = len(_j(t[3])) + 20
            if cur and n + size > max_chars:
                parts.append(cur)
                cur, n = [], 0
            cur.append(t)
            n += size
        parts.append(cur)
        for pi, part in enumerate(parts):
            bid = '%sf%d' % (CODE[kind], store.q("select count(*) from batches where id like ?", (CODE[kind] + 'f%',))[0][0] + 1)
            man, tl = {}, []
            for k, (kd, id_, lang, tk) in enumerate(part, 1):
                man[str(k)] = {'id': id_, 'h': _src(store, kd, id_)[1], 'l': [lang], 'c': tk['c'], 'subject': ''}
                tl.append({'k': k, 'l': lang, **tk})
            d = os.path.join(out, bid)
            os.makedirs(d, exist_ok=True)
            body = _j({'b': bid, 't': tl})
            prompt = (f'# Correcao {bid}\nAnexo `entrada.json`: tarefas {{"k","l","c"(campo),"pt","gpt"(traducao atual),"e"(erro)}}. '
                      f'Corrija APENAS o campo indicado (c="*": traduza todos os campos de "pt"). Regras do lote original valem '
                      f'(Markdown identico linha a linha, formulas/numeros/siglas identicos, mesmo n. de alternativas).\n'
                      f'Saida: SOMENTE `saida_{bid}.json` = {{"b":"{bid}","t":[{{"k":N,"x":"texto corrigido" ou {{campos}}}}]}}. Sem comentarios.\n')
            open(os.path.join(d, 'entrada.json'), 'w', encoding='utf-8').write(body)
            open(os.path.join(d, 'prompt.md'), 'w', encoding='utf-8').write(prompt)
            with zipfile.ZipFile(os.path.join(out, bid + '.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
                z.write(os.path.join(d, 'entrada.json'), 'entrada.json')
                z.write(os.path.join(d, 'prompt.md'), 'prompt.md')
            store.x('insert or replace into batches values(?,?,?,?,?)', (bid, kind, time.time(), 'open', _j({'items': man, 'fix': True})))
            for k, m in man.items():
                store.x("insert or replace into batch_items values(?,?,?,?,'open')", (bid, m['id'], kind, int(k)))
            res.append({'lote': bid, 'tarefas': len(part), 'chars_entrada': len(body), 'arquivos': os.path.join(out, bid + '.zip')})
    return res


def _apply_fix(store, kind, m, t, r, probs):
    id_, lang = m['id'], m['l'][0]
    src, h = _src(store, kind, id_)
    if src is None or h != m['h']:
        r['fonte_alterada'] += 1
        return
    x = t.get('x')
    row = store.q('select fields from items where kind=? and id=? and lang=?', (kind, id_, lang))
    f = json.loads(row[0][0]) if row and row[0][0] else {}
    if m['c'] == '*':
        f = _norm(kind, x) or f
    elif isinstance(x, str):
        _setf(f, m['c'], x)
    else:
        r['omitidos'] += 1
        return
    pr = V.check(kind, src, f, lang)
    bad = any(p['sev'] == 'error' for p in pr)
    store.set_result(kind, id_, lang, 'review' if bad else 'done', 'gpt:fix', f, pr, 0, h)
    r['revisar' if bad else 'ok'] += 1
    for p in pr:
        if p['sev'] == 'error':
            key = re.sub(r'[\d\[\]]+', '#', p['msg'])[:60]
            probs[key] = probs.get(key, 0) + 1
