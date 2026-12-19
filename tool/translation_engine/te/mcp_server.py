"""MCP minimo (stdio, JSON-RPC por linha), sem dependencias. Devolve so estatisticas/erros/amostras curtas."""
import json
import os
import subprocess
import sys

from . import gpt, report
from .engine import Engine
from .export import export

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = {
    'te_status': ('Estatisticas, quota gratuita do mes e problemas mais comuns.', {}),
    'te_review': ('Amostra curta de itens a revisar (erros, avisos e checagem aleatoria).', {'n': {'type': 'integer'}}),
    'te_show': ('Um item (origem x traducao), truncado.', {'kind': {'type': 'string'}, 'id': {'type': 'string'}, 'lang': {'type': 'string'}}),
    'te_run': ('Inicia traducao em SEGUNDO PLANO (retoma de onde parou). Respeita a franquia gratuita.',
               {'provider': {'type': 'string'}, 'limit': {'type': 'integer'}, 'max_chars': {'type': 'integer'}}),
    'te_pack': ('Gera megapacote(s) para o GPT (100 fichas / 300 questoes, EN+ES). Devolve so caminhos e contagens.',
                {'kind': {'type': 'string'}, 'megas': {'type': 'integer'}}),
    'te_import': ('Importa .json/pasta/.zip de saidas do GPT (parciais ok) e valida a estrutura. Devolve contagens.', {'paths': {'type': 'array'}}),
    'te_resume': ('Re-empacota so os lotes de um megapacote que ainda nao voltaram.', {'mega': {'type': 'string'}}),
    'te_progress': ('Andamento por megapacote (lotes e itens abertos).', {}),
    'te_fixpack': ('Gera pacotes de correcao so com os problemas.', {}),
    'te_export': ('Gera SQL incremental (NAO executa em producao).', {'dry_run': {'type': 'boolean'}}),
}


def call(eng, name, a):
    if name == 'te_status':
        return report.stats(eng.store, eng.cfg)
    if name == 'te_review':
        return report.review(eng.store, a.get('n', 8))
    if name == 'te_show':
        return report.show(eng.store, a['kind'], a['id'], a['lang'])
    if name == 'te_run':
        cmd = [sys.executable, '-m', 'te', 'run', '--provider', a['provider']]
        for k, f in (('limit', '--limit'), ('max_chars', '--max-chars')):
            if a.get(k):
                cmd += [f, str(a[k])]
        log = open(os.path.join(os.path.dirname(eng.cfg['db']), 'run.log'), 'a')
        p = subprocess.Popen(cmd, cwd=HERE, stdout=log, stderr=log)
        return {'pid': p.pid, 'log': 'state/run.log', 'dica': 'use te_status para acompanhar'}
    if name == 'te_pack':
        return gpt.pack(eng.store, eng.cfg, a.get('kind', 'sheet'), megas=a.get('megas', 1))
    if name == 'te_import':
        return [gpt.import_path(eng.store, f) for f in a['paths']]
    if name == 'te_resume':
        return gpt.resume(eng.store, eng.cfg, a['mega'])
    if name == 'te_progress':
        return gpt.progress(eng.store)
    if name == 'te_fixpack':
        return gpt.fixpack(eng.store, eng.cfg)
    if name == 'te_export':
        return export(eng.store, os.path.join(os.path.dirname(eng.cfg['db']), 'export'), ['question', 'flashcard', 'sheet'],
                      ['en', 'es'], dry=a.get('dry_run', False))
    raise ValueError(name)


def serve(cfg):
    eng = Engine(cfg)
    for line in sys.stdin:
        if not line.strip():
            continue
        m = json.loads(line)
        rid, meth = m.get('id'), m.get('method')
        if rid is None:
            continue
        try:
            if meth == 'initialize':
                r = {'protocolVersion': '2024-11-05', 'capabilities': {'tools': {}}, 'serverInfo': {'name': 'translation-engine', 'version': '1'}}
            elif meth == 'tools/list':
                r = {'tools': [{'name': n, 'description': d, 'inputSchema': {'type': 'object', 'properties': p}} for n, (d, p) in TOOLS.items()]}
            elif meth == 'tools/call':
                res = call(eng, m['params']['name'], m['params'].get('arguments') or {})
                r = {'content': [{'type': 'text', 'text': json.dumps(res, ensure_ascii=False)}]}
            else:
                r = {}
            msg = {'jsonrpc': '2.0', 'id': rid, 'result': r}
        except Exception as e:
            msg = {'jsonrpc': '2.0', 'id': rid, 'error': {'code': -32000, 'message': str(e)[:300]}}
        print(json.dumps(msg), flush=True)
