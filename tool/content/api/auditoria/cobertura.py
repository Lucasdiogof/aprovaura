"""Cobertura real por matéria (somente leitura): legado + novas por estado + metas/categorias. Uso: python cobertura.py [--json]"""
import sys, os, json, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'pipeline'))
from carga import todas, BASE
import qc
ROOT = os.path.abspath(os.path.join(BASE, '..'))

def tabela():
    inv = json.load(open(os.path.join(ROOT, 'state', 'inventory.json'), encoding='utf-8'))['por_materia']
    mats = qc.carregar_curriculo(); c = json.load(open(os.path.join(ROOT, 'curriculum', 'curriculum.json'), encoding='utf-8'))
    meta = {k: v.get('meta', 0) for k, v in c['existentes'].items()}; meta.update({m['slug']: m.get('meta', 0) for m in c['novas']})
    por = collections.defaultdict(collections.Counter)
    for q in todas(): por[q['materia']][q['estado']] += 1
    L = []
    for m, v in mats.items():
        e = por[m]; leg = inv.get(m, {}).get('questions', 0)
        L.append({'materia': m, 'categorias': sorted(v['categorias']), 'topicos': len(v['topicos']), 'legado': leg, 'publicavel': e['publicavel'], 'espec_pendente': e['revisao_especializada_pendente'],
                  'rejeitada': e['rejeitada'], 'aproveitavel': leg + e['publicavel'] + e['revisao_especializada_pendente'], 'meta': meta.get(m, 0), 'normativa': m in qc.NORMATIVAS})
    return L

if __name__ == '__main__':
    L = tabela()
    if '--json' in sys.argv: print(json.dumps(L, ensure_ascii=False))
    else:
        for r in sorted(L, key=lambda r: r['aproveitavel']): print(r['materia'], r['categorias'], 'leg', r['legado'], 'pub', r['publicavel'], 'esp', r['espec_pendente'], 'rej', r['rejeitada'], 'aprov', r['aproveitavel'], 'meta', r['meta'], 'N' if r['normativa'] else '', 'top', r['topicos'])
