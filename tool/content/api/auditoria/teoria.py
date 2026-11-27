"""Auditoria SOMENTE LEITURA das fichas teóricas -> docs/content/AUDITORIA_TEORIA.md. Uso: python teoria.py"""
import sys, os, json, glob, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'pipeline'))
from carga import BASE
import qc
ROOT = os.path.abspath(os.path.join(BASE, '..')); REPO = os.path.abspath(os.path.join(ROOT, '..', '..'))
mats = qc.carregar_curriculo(); fontes = qc.fontes_texto_oficial()
rev = {}
for f in glob.glob(os.path.join(BASE, '*', 'revisao_reforcada', 'teoria*.jsonl')):
    for l in open(f, encoding='utf-8'):
        if l.strip(): r = json.loads(l); rev[r['id']] = r.get('parecer')
rows = []; prob = collections.Counter(); porlote = collections.Counter(); ids = collections.Counter(); porm = collections.Counter()
for f in sorted(glob.glob(os.path.join(BASE, '*', 'autoria', '*teoria*.jsonl'))):
    lote = f.split(os.sep)[-3]
    for l in open(f, encoding='utf-8'):
        if not l.strip(): continue
        r = json.loads(l); ids[r['id']] += 1; porlote[lote] += 1; porm[r['materia']] += 1; p = []
        txt = r.get('conteudo') or r.get('conteudo_md') or ''
        if len(txt) < 400: p.append('conteudo_curto')
        m = mats.get(r['materia'])
        if not m: p.append('materia_fora_da_matriz')
        elif r['topico'] not in m['topicos'] and not r['materia'] == 'atualidades': p.append('topico_fora_da_matriz')
        refs = r.get('referencias') or []
        if r['materia'] in qc.NORMATIVAS and not refs: p.append('normativa_sem_referencia')
        for x in refs:
            if x.get('fonte') not in fontes: p.append('fonte_nao_cadastrada:' + str(x.get('fonte')))
            elif fontes[x['fonte']]['uso'] != 'texto_oficial': p.append('fonte_nao_texto_oficial')
        if r['materia'] in qc.MUTAVEIS and not r.get('data_referencia'): p.append('sem_data_referencia')
        if r['id'] in rev: pass
        else: p.append('sem_revisao_independente')
        for x in set(p): prob[x.split(':')[0]] += 1
        rows.append({'id': r['id'], 'lote': lote, 'materia': r['materia'], 'problemas': sorted(set(p)), 'revisao': rev.get(r['id'])})
dup = [i for i, n in ids.items() if n > 1]
L = ['# Auditoria das fichas teóricas (somente leitura, 2026-11-27)', '', f"Fichas: **{len(rows)}** em {len(porm)} matérias ({', '.join(f'{k}: {v}' for k, v in sorted(porlote.items()))}). Ids duplicados: {len(dup)}.",
     'Dois esquemas coexistem: lote-0001/0002 (`conteudo_md`, `nivel`, `categorias`) e lote-0005 (`conteudo`). Ambos aceitos; padronizar no próximo lote com `conteudo`.', '',
     '| problema | fichas |', '|---|---:|'] + [f'| {k} | {v} |' for k, v in prob.most_common()]
L += ['', f"Revisadas por revisor independente: **{sum(1 for r in rows if r['revisao'])}** (lote-0001; pareceres: {dict(collections.Counter(r['revisao'] for r in rows if r['revisao']))}). Nenhuma ficha passou por revisão humana especializada.",
      '', 'Providências na fila: tarefas `T-rev*` (revisão independente das fichas sem revisão, com WebFetch para as normativas), `T-<matéria>-compl` (exemplos resolvidos, resumos e erros comuns) e `T-<matéria>-trilha` (trilhas), todas separadas da produção de questões e de menor prioridade.']
open(os.path.join(REPO, 'docs', 'content', 'AUDITORIA_TEORIA.md'), 'w', encoding='utf-8').write('\n'.join(L) + '\n'); json.dump(rows, open(os.path.join(ROOT, 'state', 'auditoria_teoria.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(rows), dict(prob), dup[:3])
