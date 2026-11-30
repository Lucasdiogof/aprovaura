"""Exporta lotes de retraducao de EXPLICACAO (en/es ja existentes). Alvos: ids de explicacoes_alteradas_pt.json,
lote editorial explicacoes_20261201 e L001 (sem explicacao traduzida). Gera E001... (E001 = 170 'letras').
src: id,prompt,options,correct_index,explanation(pt atual),en{prompt,options,explanation},es{...},pt_hash"""
import sys, json, glob, os, hashlib
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
d = json.load(open("docs/content/i18n_lotes/explicacoes_alteradas_pt.json",encoding="utf-8"))
letras = [x["id"] for x in d["itens"]]
novos = {r["id"] for f in glob.glob("docs/content/i18n_lotes/L00[2-9].src.json")+glob.glob("docs/content/i18n_lotes/L0[1-9][0-9].src.json") for r in json.load(open(f,encoding="utf-8"))}
l001 = [r["id"] for r in json.load(open("docs/content/i18n_lotes/L001.src.json",encoding="utf-8"))]
rev = [r["row_id"] for r in run("select distinct row_id from editorial_revisao_log where lote='explicacoes_20261201' and tabela='questions' and campo='explanation' and revertido_em is null")]
resto = sorted(set(rev) | set(l001))
resto = [i for i in resto if i not in set(letras) and i not in novos]
def fetch(ids):
    out = {}
    for k in range(0, len(ids), 200):
        sub = ",".join("'%s'" % i for i in ids[k:k+200])
        for r in run(f"""select q.id,q.prompt,q.options,q.correct_index,q.explanation,
          (select to_jsonb(t)-'question_id'-'locale' from question_translations t where t.question_id=q.id and t.locale='en') en,
          (select to_jsonb(t)-'question_id'-'locale' from question_translations t where t.question_id=q.id and t.locale='es') es
          from questions q where q.id in ({sub})"""):
            r["pt_hash"] = hashlib.sha256(json.dumps([r["prompt"],r["options"],r["explanation"]],ensure_ascii=False).encode()).hexdigest()[:16]
            out[r["id"]] = r
    return out
alvo = letras + resto
dados = fetch(alvo)
lots = [letras] + [resto[i:i+150] for i in range(0, len(resto), 150)]
for n, ids in enumerate(lots, 1):
    rows = [dados[i] for i in ids if i in dados and dados[i]["en"] and dados[i]["es"] and dados[i]["explanation"]]
    json.dump(rows, open(f"docs/content/i18n_lotes/E{n:03d}.src.json","w",encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"E{n:03d}", len(rows))
