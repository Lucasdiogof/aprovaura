"""Exporta um lote de questoes sem traducao. Uso: export_lote.py NOME N 'regex_raiz' [excluir_regex]
Gera docs/content/i18n_lotes/NOME.src.json com id, pt (prompt/options/explanation), hash da pt."""
import sys, json, hashlib, re, os
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
nome, n, rx = sys.argv[1], int(sys.argv[2]), sys.argv[3]
sql = f"""with recursive t as (select id,title as root from catalog_nodes where parent_id is null
 union all select c.id,t.root from catalog_nodes c join t on c.parent_id=t.id)
select q.id,t.root,q.prompt,q.options,q.correct_index,q.explanation from questions q join t on t.id=q.catalog_node_id
where t.root ~ '{rx}' and not exists(select 1 from question_translations x where x.question_id=q.id)
order by t.root,q.id limit {n}"""
import glob
usados = {r["id"] for f in glob.glob("docs/content/i18n_lotes/*.src.json") for r in json.load(open(f,encoding="utf-8"))}
import csv
usados |= {r["id"] for r in csv.DictReader(open("docs/content/i18n_lotes/nao_traduzir.csv",encoding="utf-8"))}
# ids tratados pelo fluxo ChatGPT (importados/pendentes a parte): qualquer uuid nesses arquivos
_uuid = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")
for _f in ("aprovadas","rejeitadas","pendencias_chatgpt"):
    _p = f"tool/content/translations/chatgpt_import/{_f}.json"
    if os.path.exists(_p):
        usados |= set(_uuid.findall(open(_p,encoding="utf-8").read()))
rows = [r for r in run(sql.replace(f"limit {n}", "")) if r["id"] not in usados][:n]
for r in rows:
    r["pt_hash"] = hashlib.sha256(json.dumps([r["prompt"],r["options"],r["explanation"]],ensure_ascii=False).encode()).hexdigest()[:16]
out = os.path.join("docs","content","i18n_lotes",nome+".src.json")
json.dump(rows, open(out,"w",encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(rows), "->", out)
