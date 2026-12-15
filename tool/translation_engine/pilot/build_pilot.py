"""Monta a amostra de 20 conteudos (8 fichas, 8 questoes, 4 flashcards) de disciplinas variadas.
So le arquivos locais; nada em producao. Uso: python build_pilot.py <originais.json> <flashcards_R32.zip> <out.jsonl>"""
import glob
import json
import os
import sys
import zipfile

orig, fcz, out = sys.argv[1:4]
chat = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'content', 'translations', 'chatgpt')
recs = []

PRIO = ['matematica', 'historia', 'literatura', 'psicologia', 'dir_civil', 'contabilidade_publica', 'afo', 'saude_publica_sus']
sheets = sorted((r for r in json.load(open(orig, encoding='utf-8')) if 600 <= len(r['body_md']) <= 4500),
                key=lambda r: (PRIO.index(r['subject']) if r['subject'] in PRIO else 99, len(r['body_md'])))
seen = set()
for r in sheets:
    if r['subject'] not in seen and len(seen) < 8:
        seen.add(r['subject'])
        recs.append(dict(kind='sheet', id=r['id'], subject=r['subject'], version=r['content_version'],
                         fields={'title': r['title'], 'body_md': r['body_md']}))

seen = set()
for p in sorted(glob.glob(os.path.join(chat, '*.json'))):
    for q in json.load(open(p, encoding='utf-8'))['questions']:
        s = q['source']
        if q['subject'] not in seen and len(seen) < 8 and s.get('explanation') and 3 <= len(s['options']) <= 5:
            seen.add(q['subject'])
            recs.append(dict(kind='question', id=q['question_id'], subject=q['subject'], version=1,
                             fields={k: s[k] for k in ('prompt', 'options', 'explanation')}))

cards = json.loads(zipfile.ZipFile(fcz).read('aprovaura_flashcards_novos_R32.json'))['records']
seen = set()
for c in cards:
    if c['subject'] not in seen and len(seen) < 4:
        seen.add(c['subject'])
        recs.append(dict(kind='flashcard', id=c['id'], subject=c['subject'], version=c.get('version', 1),
                         fields={k: c[k] for k in ('front_md', 'back_md', 'hint_md') if c.get(k)}))

with open(out, 'w', encoding='utf-8') as f:
    for r in recs:
        f.write(json.dumps(r, ensure_ascii=False) + '\n')
print(len(recs), 'conteudos;', sum(len(json.dumps(r['fields'], ensure_ascii=False)) for r in recs), 'caracteres')
