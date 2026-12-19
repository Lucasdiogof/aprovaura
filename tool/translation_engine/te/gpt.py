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


# ---------------------------------------------------------------- megapacote
LANGS = ('en', 'es')
ITEMS = {'sheet': 100, 'question': 300, 'flashcard': 300}


def _select(store, kind, only=None):
    """Itens ainda sem traducao e fora de qualquer lote aberto, ordenados por disciplina; fontes identicas contam uma vez."""
    have_fc = store.q("select count(*) from prod where kind='flashcard_src'")[0][0] > 0
    rows = store.q(
        "select s.id,s.subject,s.version,s.fields,s.src_hash,group_concat(i.lang) from sources s join items i on i.kind=s.kind and i.id=s.id "
        "where s.kind=? and i.status in ('pending','error','stale') and not exists (select 1 from batch_items b where b.kind=s.kind and b.id=s.id "
        "and b.state='open') and not exists (select 1 from sources s2 join batch_items b2 on b2.kind=s2.kind and b2.id=s2.id and b2.state='open' "
        "where s2.kind=s.kind and s2.src_hash=s.src_hash) group by s.id order by s.subject,s.id", (kind,))
    seen, out, blocked = set(), [], 0
    for id_, subj, ver, f, h, ls in rows:
        if only is not None and id_ not in only:
            continue
        if kind == 'flashcard' and have_fc and not store.q("select 1 from prod where kind='flashcard_src' and id=?", (id_,)):
            blocked += 1  # FK de flashcard_translations: o cartao precisa existir em producao
            continue
        if h in seen:
            continue
        seen.add(h)
        out.append((id_, subj, ver, h, {'l': [l for l in LANGS if l in ls.split(',')], 'f': json.loads(f)}))
    return out, blocked


def _chunk(rows, max_chars):
    cur, n = [], 0
    for r in rows:
        size = len(_j(r[4])) + 12
        if cur and n + size > max_chars:
            yield cur
            cur, n = [], 0
        cur.append(r)
        n += size
    if cur:
        yield cur


def _gloss(gdir, subjects, text):
    """Glossario consolidado: so termos que aparecem no texto do pacote, uma linha por termo."""
    low, g = text.lower(), {}
    for s in sorted(subjects):
        _, gl = glossary(gdir, s)
        for lang in LANGS:
            for pt, v in gl[lang]:
                if pt.lower() in low:
                    g.setdefault(pt, {})[lang] = v
    return ['%s = %s | %s' % (pt, d.get('en', '-'), d.get('es', '-')) for pt, d in sorted(g.items())]


def _mega_prompt(mid, info, gloss, resto):
    n = sum(i[2] for i in info)
    ls = ', '.join(i[0] for i in info)
    return f"""# Megapacote {mid}{' (RETOMADA: so os lotes abaixo)' if resto else ''} - PT-BR -> EN + ES - {n} itens, {len(info)} lotes
Lotes (em `lotes/`, ordem de processamento): {ls}
Cada lote: {{"b":ID,"kind":...,"t":[{{"k":N,"l":[idiomas],"f":{{campos em portugues}}}}]}}.

## Como trabalhar (nao carregue o pacote inteiro)
1. Abra UM lote por vez, na ordem. Traduza so os idiomas de "l" (en = ingles americano didatico; es = espanhol neutro latino-americano, sem lusismos).
2. Assim que terminar o lote, GRAVE `saida_<ID do lote>.json` = {{"b":ID,"t":[{{"k":N,"en":{{campos}},"es":{{campos}}}}]}} e siga para o proximo. Nao releia lotes anteriores nem faca resumo entre lotes.
3. Entregue todos os `saida_*.json` juntos em um unico ZIP. Se a sessao estiver acabando, entregue o que ja gravou: nao refaca lotes prontos, a retomada cobre o resto.
4. Nao produza relatorio, auditoria, inventario, SQL nem comentario no chat. So os arquivos.

## Qualidade (prioridade maxima, acima de velocidade)
- Traduza tudo: nada resumido, omitido, acrescentado, reordenado ou "melhorado". Mesmos nomes de campo; `options` = lista com o mesmo numero e ordem (o gabarito e posicional) e alternativas que continuam distintas entre si.
- Fidelidade de sentido: preserve negacoes, quantificadores (todos/nenhum/apenas/sempre), modalidade e o julgamento certo/errado. Termo tecnico, juridico e cientifico consagrado, nunca traducao literal; mesmo termo para o mesmo conceito em todo o pacote.
- Markdown identico linha a linha (`##`, listas, negritos, tabelas com as mesmas linhas/colunas, linhas em branco). Traduza titulos, cabecalhos e o texto das celulas.
- Formulas LaTeX (`$...$`, `$$...$$`), codigo, URLs, valores numericos, siglas e numeracao de leis/artigos e referencias a alternativas "(C)" ficam IDENTICOS. Formato numerico: EN usa ponto decimal e virgula de milhar (0,02 -> 0.02; R$ 1.000,50 -> R$ 1,000.50); ES mantem o formato do original. Seculos em EN: 20th century (nao romano).
- Texto ja em ingles/espanhol (provas de idiomas) permanece como esta. Sem portugues residual, exceto nomes proprios e institucionais brasileiros (mantidos, com traducao curta na 1a ocorrencia). Nao inclua o gabarito onde o original nao o traz.
- Nao altere `k`.
""" + ('\n## Glossario (usar exatamente: PT = EN | ES)\n' + '\n'.join(gloss) + '\n' if gloss else '')


def _zip_mega(store, cfg, mid, lots, out, name, resto=False):
    d = os.path.join(out, mid)
    subj, texts, info = set(), [], []
    for bid in lots:
        body = open(os.path.join(d, 'lotes', bid + '.json'), encoding='utf-8').read()
        o = json.loads(body)
        man = json.loads(store.q('select manifest from batches where id=?', (bid,))[0][0])['items']
        subj |= {m['subject'] for m in man.values()}
        texts.append(body)
        info.append((bid, o['kind'], len(o['t'])))
    prompt = _mega_prompt(mid, info, _gloss(cfg['glossaries'], subj, ' '.join(texts)), resto)
    open(os.path.join(d, 'prompt.md'), 'w', encoding='utf-8').write(prompt)
    path = os.path.join(out, name + '.zip')
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        z.write(os.path.join(d, 'prompt.md'), 'prompt.md')
        for bid in lots:
            z.write(os.path.join(d, 'lotes', bid + '.json'), 'lotes/%s.json' % bid)
    return {'mega': mid, 'lotes': len(info), 'itens': sum(i[2] for i in info), 'chars_prompt': len(prompt),
            'kb_zip': round(os.path.getsize(path) / 1024), 'arquivo': path}


def build_mega(store, cfg, mid, groups, out, max_chars=24000):
    d = os.path.join(out, mid)
    os.makedirs(os.path.join(d, 'lotes'), exist_ok=True)
    n, lots = 0, []
    for kind, rows in groups:
        for chunk in _chunk(rows, max_chars):
            n += 1
            bid = '%s-%02d' % (mid, n)
            tasks, man = [], {}
            for k, (id_, subj, ver, h, it) in enumerate(chunk, 1):
                tasks.append({'k': k, **it})
                man[k] = {'id': id_, 'subject': subj, 'version': ver, 'h': h, 'l': it['l']}
            open(os.path.join(d, 'lotes', bid + '.json'), 'w', encoding='utf-8').write(_j({'b': bid, 'kind': kind, 't': tasks}))
            store.x('insert or replace into batches values(?,?,?,?,?)', (bid, kind, time.time(), 'open', _j({'items': man, 'fix': False, 'mega': mid})))
            for k, m in man.items():
                store.x("insert or replace into batch_items values(?,?,?,?,'open')", (bid, m['id'], kind, k))
            lots.append(bid)
    return _zip_mega(store, cfg, mid, lots, out, mid)


def _next_mid(store, prefix):
    return '%s%02d' % (prefix, store.q("select count(*) from batches where id like ?", (prefix + '%-01',))[0][0] + 1)


def pack(store, cfg, kind, items=None, megas=1, max_chars=24000, out=None):
    out = out or os.path.join(os.path.dirname(cfg['db']), 'gpt')
    items = items or ITEMS[kind]
    rows, blocked = _select(store, kind)
    res = []
    for i in range(megas):
        part = rows[i * items:(i + 1) * items]
        if not part:
            break
        res.append(build_mega(store, cfg, _next_mid(store, 'M' + CODE[kind]), [(kind, part)], out, max_chars))
    if blocked:
        res.append({'aviso': '%d flashcards nao existem em producao (FK): importar os cartoes antes de traduzir' % blocked})
    return res


def pilot(store, cfg, sheets=3, questions=10, out=None, max_chars=24000):
    """Piloto real e pequeno: fichas (tabela, formula, curta) e questoes de disciplinas variadas (formula, idioma estrangeiro)."""
    out = out or os.path.join(os.path.dirname(cfg['db']), 'gpt')
    S, _ = _select(store, 'sheet')
    Q, _ = _select(store, 'question')
    txt = lambda r: json.dumps(r[4]['f'], ensure_ascii=False)
    short = lambda rs: sorted(rs, key=lambda r: len(txt(r)))
    pick = []

    def take(rs, n, into):
        for r in rs:
            if len(into) >= n:
                break
            if r not in into:
                into.append(r)
    ps = []
    take(short([r for r in S if '|---' in txt(r) or '| ---' in txt(r)]), 1, ps)
    take(short([r for r in S if '$' in txt(r)]), 2, ps)
    take(short(S), sheets, ps)
    pq = []
    take(short([r for r in Q if '$' in txt(r)]), 2, pq)
    take(short([r for r in Q if any(w in r[1].lower() for w in ('ingl', 'espan'))]), 3, pq)
    seen = {r[1] for r in pq}
    for r in short(Q):
        if len(pq) >= questions:
            break
        if r[1] not in seen:
            pq.append(r)
            seen.add(r[1])
    return build_mega(store, cfg, _next_mid(store, 'MP'), [('sheet', ps), ('question', pq)], out, max_chars)


def resume(store, cfg, mid, out=None):
    """Re-empacota SO os lotes do megapacote ainda sem retorno (mesmos ids e arquivos)."""
    out = out or os.path.join(os.path.dirname(cfg['db']), 'gpt')
    lots = [r[0] for r in store.q("select id from batches where id like ? and state='open' order by id", (mid + '-%',))]
    if not lots:
        return {'mega': mid, 'lotes': 0, 'aviso': 'nada pendente'}
    return _zip_mega(store, cfg, mid, lots, out, mid + '_resto', True)


def progress(store):
    ls = {m: (n, o) for m, n, o in store.q("select substr(id,1,instr(id,'-')-1),count(*),sum(state='open') from batches where id like 'M%-%' group by 1")}
    it = dict(store.q("select substr(batch,1,instr(batch,'-')-1),count(*) from batch_items where state='open' and batch like 'M%-%' group by 1"))
    return {m: {'lotes': n, 'lotes_abertos': int(o), 'itens_abertos': it.get(m, 0)} for m, (n, o) in ls.items()}


# ---------------------------------------------------------------- importacao
def _items_from(text):
    """JSON da saida; se a sessao do GPT cortou o arquivo, aproveita os itens completos."""
    t = re.sub(r'^```(?:json)?\s*|\s*```$', '', text.strip())
    try:
        return json.loads(t), False
    except ValueError:
        pass
    m = re.search(r'"t"\s*:\s*\[', t)
    if not m:
        raise ValueError('JSON ilegivel')
    dec, i, items = json.JSONDecoder(), m.end(), []
    while True:
        while i < len(t) and t[i] in ' \r\n\t,':
            i += 1
        if i >= len(t) or t[i] != '{':
            break
        try:
            o, i = dec.raw_decode(t, i)
        except ValueError:
            break
        items.append(o)
    b = re.search(r'"b"\s*:\s*"([^"]+)"', t)
    return {'b': b and b.group(1), 't': items}, True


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


def import_text(store, text, name=''):
    d, trunc = _items_from(text)
    bid = d.get('b') if isinstance(d, dict) else None
    bid = bid or (re.search(r'M[A-Z]\d+-\d+|[QSF]f\d+', name) or [None])[0]
    row = store.q('select kind,manifest from batches where id=?', (bid,))
    if not row:
        raise ValueError('lote desconhecido: %s' % bid)
    kind, man = row[0][0], json.loads(row[0][1])
    items = man['items']
    tasks = d['t'] if isinstance(d, dict) else d
    r = {'lote': bid, 'truncado': trunc, 'ok': 0, 'revisar': 0, 'liberados': 0, 'duplicados': 0, 'desconhecidos': 0, 'fonte_alterada': 0}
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
            store.x("update batch_items set state='released' where batch=? and k=?", (bid, int(k)))
            continue
        miss = 0
        for l in m['l']:
            f = _norm(kind, t.get(l))
            if not f:
                miss += 1
                continue
            pr = V.check(kind, src, f, l)
            bad = any(p['sev'] == 'error' for p in pr)
            store.set_result(kind, m['id'], l, 'review' if bad else 'done', 'gpt:' + bid, f, pr, 0, cur)
            r['revisar' if bad else 'ok'] += 1
            for p in pr:
                if p['sev'] == 'error':
                    key = re.sub(r'[\d\[\]]+', '#', p['msg'])[:60]
                    probs[key] = probs.get(key, 0) + 1
        r['liberados'] += miss
        store.x("update batch_items set state=? where batch=? and k=?", ('released' if miss else 'imported', bid, int(k)))
    for k, m in items.items():  # itens ausentes do arquivo voltam para a fila (retomada so do que falta)
        if k not in seen and not man.get('fix'):
            r['liberados'] += len(m['l'])
            store.x("update batch_items set state='released' where batch=? and k=?", (bid, int(k)))
    left = store.q("select count(*) from batch_items where batch=? and state='released'", (bid,))[0][0]
    store.x("update batches set state=? where id=?", ('partial' if left else 'imported', bid))
    if man.get('fix'):
        store.x("update batch_items set state='imported' where batch=?", (bid,))
    r['problemas'] = probs
    return r


def import_path(store, path):
    """Aceita .json, pasta ou .zip com varios saida_*.json (inclusive parciais/truncados)."""
    blobs = []
    if os.path.isdir(path):
        for root, _, fs in os.walk(path):
            blobs += [(f, open(os.path.join(root, f), encoding='utf-8-sig').read()) for f in fs if f.lower().endswith('.json') and not f.startswith('entrada')]
    elif path.lower().endswith('.zip'):
        with zipfile.ZipFile(path) as z:
            for n in z.namelist():
                b = os.path.basename(n)
                if b.lower().endswith('.json') and not b.startswith('entrada') and '/lotes/' not in '/' + n:
                    blobs.append((b, z.read(n).decode('utf-8-sig')))
    else:
        blobs.append((os.path.basename(path), open(path, encoding='utf-8-sig').read()))
    agg = {'arquivos': 0, 'ok': 0, 'revisar': 0, 'liberados': 0, 'duplicados': 0, 'desconhecidos': 0, 'fonte_alterada': 0,
           'truncados': [], 'erros': [], 'problemas_mais_comuns': {}}
    for name, text in sorted(blobs):
        try:
            r = import_text(store, text, name)
        except (ValueError, KeyError, TypeError) as e:
            agg['erros'].append('%s: %s' % (name, e))
            continue
        agg['arquivos'] += 1
        for k in ('ok', 'revisar', 'liberados', 'duplicados', 'desconhecidos', 'fonte_alterada'):
            agg[k] += r[k]
        if r['truncado']:
            agg['truncados'].append(r['lote'])
        for p, n in r['problemas'].items():
            agg['problemas_mais_comuns'][p] = agg['problemas_mais_comuns'].get(p, 0) + n
    agg['problemas_mais_comuns'] = sorted(agg['problemas_mais_comuns'].items(), key=lambda x: -x[1])[:5]
    agg['copiadas_de_fontes_identicas'] = dedupe(store)
    agg['andamento'] = progress(store)
    agg['aviso'] = 'validacao estrutural, nao semantica; liberados = itens ausentes que voltam para o proximo pack'
    return agg


# ---------------------------------------------------------------- correcao
def fixpack(store, cfg, out=None, max_chars=24000):
    """Pacotes SO com o que falhou: campo com erro (PT + traducao atual + erro). Itens omitidos voltam sozinhos ao proximo pack."""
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
            prompt = (f'# Correcao {bid}\nAnexo `entrada.json`: tarefas {{"k","l","c"(campo),"pt"(original),"gpt"(traducao atual),"e"(erro)}}. '
                      f'Corrija APENAS o campo indicado, com a mesma qualidade e regras do pacote original '
                      f'(Markdown identico linha a linha, formulas/numeros/siglas identicos, mesmo n. de alternativas).\n'
                      f'Saida: SOMENTE `saida_{bid}.json` = {{"b":"{bid}","t":[{{"k":N,"x":"texto corrigido"}}]}}. Sem comentarios nem relatorio.\n')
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
