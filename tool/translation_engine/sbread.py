"""Leitura SOMENTE LEITURA do Supabase (endpoint read-only da Management API). Token vem de SUPABASE_PAT (env).
Uso: python sbread.py <arquivo.sql> [--out arquivo.json]   -> sem --out imprime so contagem de linhas."""
import json
import os
import sys
import urllib.request

REF = 'cesuqfgrtcitatxvokez'
sql = open(sys.argv[1], encoding='utf-8-sig').read()
req = urllib.request.Request('https://api.supabase.com/v1/projects/%s/database/query/read-only' % REF,
                             data=json.dumps({'query': sql}).encode(), method='POST',
                             headers={'Authorization': 'Bearer ' + os.environ['SUPABASE_PAT'], 'Content-Type': 'application/json',
                                      'User-Agent': 'translation-engine/1'})
try:
    rows = json.loads(urllib.request.urlopen(req, timeout=300).read().decode('utf-8'))
except urllib.error.HTTPError as e:
    sys.exit('HTTP %s: %s' % (e.code, e.read().decode('utf-8', 'replace')[:300]))
if '--out' in sys.argv:
    json.dump(rows, open(sys.argv[sys.argv.index('--out') + 1], 'w', encoding='utf-8'), ensure_ascii=False)
    print(len(rows), 'linhas gravadas')
else:
    print(json.dumps(rows, ensure_ascii=False)[:3000])
