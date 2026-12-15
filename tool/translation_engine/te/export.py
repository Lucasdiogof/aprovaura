"""Exportacao incremental para o Supabase: SO gera arquivos .sql (nunca executa).
`on conflict do nothing`: nao sobrescreve traducao ja existente/revisada em producao."""
import json
import os
import time

from .store import sha, canon

COLS = {
    'sheet': ('public.theory_sheet_translations', ['sheet_id', 'locale', 'title', 'body_md', 'source_version'], '(sheet_id, locale)'),
    'question': ('public.question_translations', ['question_id', 'locale', 'prompt', 'options', 'explanation'], '(question_id, locale)'),
    'flashcard': ('public.flashcard_translations',
                  ['flashcard_id', 'locale', 'source_version', 'front_md', 'back_md', 'hint_md', 'revision', 'approved'],
                  '(flashcard_id, locale)'),
}


def lit(s):
    if s is None:
        return 'null'
    n = 0
    while ('$te%s$' % (n or '')) in s:
        n += 1
    t = '$te%s$' % (n or '')
    return t + s + t


def row(kind, it, f):
    i, lang, v = lit(it['id']), lit(it['lang']), it['version'] or 1
    if kind == 'sheet':
        return '(%s::uuid,%s,%s,%s,%d)' % (i, lang, lit(f['title']), lit(f['body_md']), v)
    if kind == 'question':
        return '(%s::uuid,%s,%s,array[%s]::text[],%s)' % (i, lang, lit(f['prompt']), ','.join(lit(o) for o in f['options']), lit(f.get('explanation')))
    return '(%s,%s,%d,%s,%s,%s,1,false)' % (i, lang, v, lit(f['front_md']), lit(f['back_md']), lit(f.get('hint_md')))


def export(store, outdir, kinds, langs, include_existing=False, chunk=100, dry=False):
    """Incremental: so itens validados ('done') ainda nao exportados."""
    sts = ("'done'", "'existing'") if include_existing else ("'done'",)
    rows = store.q('select i.kind,i.id,i.lang,i.version,i.fields,i.origin from items i where i.status in (%s) and i.exported is null and not exists (select 1 from prod p where p.kind=i.kind and p.id=i.id and p.lang=i.lang) '
                   'and i.kind in (%s) and i.lang in (%s) order by i.kind,i.id,i.lang' % (
                       ','.join(sts), ','.join('?' * len(kinds)), ','.join('?' * len(langs))), (*kinds, *langs))
    stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
    d = os.path.join(outdir, stamp)
    man = {'batch': stamp, 'files': [], 'total': len(rows), 'executado_em_producao': False}
    by = {}
    for k, i, l, v, f, o in rows:
        by.setdefault(k, []).append(dict(kind=k, id=i, lang=l, version=v, fields=json.loads(f), origin=o))
    if not rows or dry:
        man['dry_run'] = dry
        man['por_tipo'] = {k: len(v) for k, v in by.items()}
        return man
    os.makedirs(d, exist_ok=True)
    for kind, items in by.items():
        tbl, cols, conflict = COLS[kind]
        for n in range(0, len(items), chunk):
            part = items[n:n + chunk]
            sql = ('-- Translation Engine %s | %s | %d linhas | NAO EXECUTADO em producao\nbegin;\ninsert into %s (%s) values\n%s\n'
                   'on conflict %s do nothing;\ncommit;\n') % (stamp, kind, len(part), tbl, ', '.join(cols),
                                                              ',\n'.join(row(kind, p, p['fields']) for p in part), conflict)
            name = '%s_%03d.sql' % (kind, n // chunk + 1)
            open(os.path.join(d, name), 'w', encoding='utf-8', newline='\n').write(sql)
            man['files'].append({'file': name, 'kind': kind, 'rows': len(part), 'sha256': sha(sql),
                                 'origins': sorted({p['origin'] for p in part})})
    open(os.path.join(d, 'manifest.json'), 'w', encoding='utf-8').write(json.dumps(man, ensure_ascii=False, indent=1))
    for k, i, l, *_ in rows:
        store.x('update items set exported=? where kind=? and id=? and lang=?', (stamp, k, i, l))
    man['dir'] = d
    return man
