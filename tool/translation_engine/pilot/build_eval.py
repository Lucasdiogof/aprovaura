"""Amostra de avaliacao com referencia (traducoes existentes GPT/Claude): N questoes por disciplinas variadas + M fichas.
Uso: python build_eval.py <state/te.sqlite> <out.jsonl> [N=40] [M=10]"""
import json
import random
import sqlite3
import sys

db, out = sys.argv[1:3]
N = int(sys.argv[3]) if len(sys.argv) > 3 else 40
M = int(sys.argv[4]) if len(sys.argv) > 4 else 10
d = sqlite3.connect(db)
rnd = random.Random(7)
rows = d.execute("select s.kind,s.id,s.subject,s.version,s.fields from sources s where exists "
                 "(select 1 from items i where i.kind=s.kind and i.id=s.id and i.status='existing' and i.lang='en') and "
                 "exists (select 1 from items i where i.kind=s.kind and i.id=s.id and i.status='existing' and i.lang='es')").fetchall()
recs = []
for kind, n in (('question', N), ('sheet', M)):
    pool = [r for r in rows if r[0] == kind]
    if kind == 'sheet':
        pool = [r for r in pool if 1500 <= len(json.loads(r[4])['body_md']) <= 4500]
    by = {}
    for r in pool:
        by.setdefault(r[2], []).append(r)
    subs = sorted(by)
    rnd.shuffle(subs)
    i = 0
    while len([x for x in recs if x['kind'] == kind]) < n and subs:
        s = subs[i % len(subs)]
        i += 1
        if by[s]:
            r = by[s].pop(rnd.randrange(len(by[s])))
            recs.append(dict(kind=r[0], id=r[1], subject=r[2], version=r[3], fields=json.loads(r[4])))
with open(out, 'w', encoding='utf-8') as f:
    for r in recs:
        f.write(json.dumps(r, ensure_ascii=False) + '\n')
print(len(recs), 'itens;', len({r['subject'] for r in recs}), 'disciplinas;', sum(len(json.dumps(r['fields'], ensure_ascii=False)) for r in recs), 'chars')
