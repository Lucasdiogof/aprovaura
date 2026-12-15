"""Leitura de fontes (ingest) e de traducoes ja existentes (seed) nos formatos do AprovAura."""
import glob
import json
import os
import zipfile

from .store import legacy_hash, src_hash


def _read(path):
    if path.endswith('.jsonl'):
        return [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()]
    return json.load(open(path, encoding='utf-8'))


def _q(r, subject=None):
    return dict(kind='question', id=r.get('id') or r.get('question_id'), subject=subject or r.get('subject') or r.get('materia', ''),
                version=1, fields={k: r[k] for k in ('prompt', 'options', 'explanation') if r.get(k)})


def sources(path):
    """Detecta o formato e devolve registros nativos {kind,id,subject,version,fields}."""
    d = _read(path)
    if isinstance(d, dict) and 'questions' in d:                       # lote de traducao de questoes
        return [_q(q['source'] | {'id': q['question_id']}, q['subject']) for q in d['questions']]
    if isinstance(d, dict) and 'records' in d:                          # flashcards (pacote R31/R32)
        return [dict(kind='flashcard', id=r['id'], subject=r['subject'], version=r.get('version', 1),
                     fields={k: r[k] for k in ('front_md', 'back_md', 'hint_md') if r.get(k)})
                for r in d['records'] if r.get('record_type') == 'flashcard']
    out = []
    for r in d:
        if 'fields' in r and 'kind' in r:
            out.append(r)
        elif 'options' in r and 'prompt' in r:
            out.append(_q(r))
        elif 'body_md' in r:                                            # ficha teorica
            out.append(dict(kind='sheet', id=r['id'], subject=r['subject'], version=r.get('content_version', 1),
                            fields={'title': r['title'], 'body_md': r['body_md']}))
        else:
            raise ValueError('formato nao reconhecido em %s' % path)
    return out


def seeds(path):
    """Traducoes existentes -> (kind, id, lang, fields, origem, src_hash|None, subject, version)."""
    out = []
    if path.endswith('.zip'):                                           # pacotes AprovAura_Traducao_Fichas_Teoricas_R0x
        z = zipfile.ZipFile(path)
        man = json.loads(z.read('manifest.json'))
        orig = {(t['sheet_id'], t['locale']): t for t in man['traducoes']}
        rnd = os.path.basename(path).rsplit('_', 1)[-1][:-4]
        for n in z.namelist():
            if n.startswith('traducoes/') and n.endswith('.json'):
                lang, subject = n.split('/')[1], os.path.basename(n)[:-5]
                for r in json.loads(z.read(n)):
                    m = orig.get((r['sheet_id'], lang), {})
                    h = m.get('sha256_original')
                    out.append(('sheet', r['sheet_id'], lang, {'title': r['title'], 'body_md': r['body_md']}, 'pacote-' + rnd,
                                'legacy:' + h if h else None, subject, m.get('source_version', 1)))
        return out
    d = _read(path)
    if isinstance(d, dict) and 'questions' in d:                        # chatgpt-*.json
        for q in d['questions']:
            s = _q(q['source'] | {'id': q['question_id']}, q['subject'])
            for t in q.get('translations', []):
                f = {k: t[k] for k in ('prompt', 'options', 'explanation') if t.get(k)}
                out.append(('question', q['question_id'], t['locale'], f, 'chatgpt:' + os.path.basename(path)[:-5],
                            src_hash(s['fields']), q['subject'], 1))
        return out
    for r in d:                                                         # jsonl generico {kind,id,lang,fields,subject?,src_fields?}
        out.append((r['kind'], r['id'], r['lang'], r['fields'], r.get('origin', 'jsonl'),
                    src_hash(r['src_fields']) if r.get('src_fields') else None, r.get('subject', ''), r.get('version', 1)))
    return out


def expand(paths):
    for p in paths:
        yield from (glob.glob(p) or [p])
