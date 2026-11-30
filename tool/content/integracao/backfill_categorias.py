"""Backfill de categorias das 2.609 questoes ANTIGAS (aditivo, em lotes, reversivel). Sem IA paga: usa a classificacao ja registrada
(registro/backfill_categorias.jsonl, feita por agentes) filtrada por regra deterministica (matriz materia->categorias de curriculum.json).
  python backfill_categorias.py plano|backup <dir>|migrar|aplicar|verificar|reverter
Regras: aplicado = proposto  interseccao  matriz. Confianca baixa ou nada aplicavel -> NADA e gravado em question_categories (fila 'pendente').
Categoria fora da matriz -> nao aplicada, vai para a fila ('auto_com_pendencia'). Nunca altera questions."""
import collections, hashlib, json, os, sys, urllib.request, urllib.error
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.join(AQUI, "..")
sys.path.insert(0, os.path.join(C, "lib"))
from prodread import select, _pat
REF = "cesuqfgrtcitatxvokez"; LOTE = "backfill-20261130"; CATS = ("enem", "vestibular", "concurso"); M = {"E": "enem", "V": "vestibular", "C": "concurso"}
MIG = os.path.join(C, "..", "..", "supabase", "migrations", "20261215000100_question_category_classification.sql")
OUT = os.path.join(AQUI, "backfill_categorias_plano.json")
q = lambda s: "'" + str(s).replace("'", "''") + "'"
arr = lambda a: "array[" + ",".join(q(x) for x in a) + "]::text[]"


def run(sql):
    req = urllib.request.Request(f"https://api.supabase.com/v1/projects/{REF}/database/query", data=json.dumps({"query": sql}).encode(),
                                 headers={"Authorization": "Bearer " + _pat(), "Content-Type": "application/json", "User-Agent": "aura-backfill/1"})
    try:
        return json.loads(urllib.request.urlopen(req, timeout=300).read().decode())
    except urllib.error.HTTPError as e:
        raise SystemExit("ERRO SQL: " + e.read().decode("utf-8", "replace")[:800])


def plano():
    cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))["existentes"]
    reg = [json.loads(l) for l in open(os.path.join(C, "registro", "backfill_categorias.jsonl"), encoding="utf-8")]
    live = {r["id"]: r["m"] for r in select("select q.id, cn.subject m from questions q join catalog_nodes cn on cn.id=q.catalog_node_id "
                                            "where q.id not in (select question_id from question_provenance)")}
    out = []
    for r in reg:
        prop = [c for c in CATS if r[c]]; ok = {M[x] for x in cur[live[r["id"]]]["categorias"]}
        app = [c for c in prop if c in ok]; drop = [c for c in prop if c not in ok]
        conf = r["confianca"]
        if drop and conf == "alta": conf = "media"
        if not app or conf == "baixa": st, app2 = "pendente", []
        elif drop: st, app2 = "auto_com_pendencia", app
        else: st, app2 = "auto", app
        why = "; ".join(x for x in [("fora da matriz da materia: " + ",".join(drop)) if drop else "", "confianca baixa" if r["confianca"] == "baixa" else "",
                                    ("motivo: " + r["motivo"]) if st != "auto" else ""] if x)
        out.append({"id": r["id"], "materia": live[r["id"]], "proposed": prop, "applied": app2, "dropped": drop, "confidence": conf, "state": st, "reason": why[:400]})
    assert len(out) == len(live) == 2609 and {o["id"] for o in out} == set(live), (len(out), len(live))
    json.dump(out, open(OUT, "w", encoding="utf-8"), ensure_ascii=False)
    return out


def carrega():
    return json.load(open(OUT, encoding="utf-8")) if os.path.exists(OUT) else plano()


def main(f):
    if f == "plano":
        o = plano(); print(collections.Counter(x["state"] for x in o), collections.Counter(x["confidence"] for x in o))
        print("vinculos:", sum(len(x["applied"]) for x in o), "questoes com vinculo:", sum(1 for x in o if x["applied"]))
        print("por categoria:", {c: sum(1 for x in o if c in x["applied"]) for c in CATS})
    elif f == "backup":
        d = sys.argv[2]; os.makedirs(d, exist_ok=True); man = {}
        for t, order in [("question_categories", "question_id,category"), ("question_provenance", "question_id"), ("content_batches", "id"),
                         ("content_question_staging", "id"), ("catalog_node_categories", "catalog_node_id,category")]:
            rows = select(f"select * from {t} order by {order}"); p = os.path.join(d, t + ".jsonl")
            with open(p, "w", encoding="utf-8", newline="\n") as fh:
                for r in rows: fh.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")
            man[t] = {"linhas": len(rows), "sha256": hashlib.sha256(open(p, "rb").read()).hexdigest()}
        r = select("select count(*) n, md5(string_agg(id::text||catalog_node_id::text||prompt||array_to_string(options,'|')||correct_index::text||explanation||coalesce(difficulty,''),',' order by id)) h "
                   "from questions where id not in (select question_id from question_provenance)")[0]
        man["questions_antigas"] = {"linhas": r["n"], "md5": r["h"]}
        json.dump(man, open(os.path.join(d, "MANIFESTO.json"), "w"), indent=1); print(json.dumps(man, indent=1))
    elif f == "migrar":
        print(run("begin;\n" + open(MIG, encoding="utf-8").read() + "\ncommit;\nselect count(*) from question_category_classification;"))
    elif f == "aplicar":
        o = carrega(); n = 0
        for i in range(0, len(o), 250):
            ch = o[i:i + 250]; s = ["begin;"]
            s.append("insert into question_category_classification (question_id, method, confidence, proposed_categories, applied_categories, dropped_categories, review_state, reason, batch_code) values\n" +
                     ",\n".join(f"({q(x['id'])}::uuid,'matriz_materia+classificacao_ia_agentes',{q(x['confidence'])},{arr(x['proposed'])},{arr(x['applied'])},{arr(x['dropped'])},{q(x['state'])},{q(x['reason'])},{q(LOTE)})" for x in ch) +
                     "\non conflict (question_id) do nothing;")
            v = [f"({q(x['id'])}::uuid,{q(c)})" for x in ch for c in x["applied"]]
            if v: s.append("insert into question_categories (question_id, category) select v.a, v.b from (values " + ",".join(v) + ") v(a,b) where exists (select 1 from questions z where z.id=v.a) on conflict do nothing;")
            s.append("commit;"); run("\n".join(s)); n += len(ch); print("lote ok", n, flush=True)
    elif f == "verificar":
        print(json.dumps(select(f"""select (select count(*) from question_category_classification where batch_code='{LOTE}') registros,
 (select count(*) from question_category_classification where batch_code='{LOTE}' and review_state='pendente') pendentes,
 (select count(*) from question_category_classification where batch_code='{LOTE}' and review_state='auto_com_pendencia') com_pendencia,
 (select count(distinct question_id) from question_categories where question_id in (select question_id from question_category_classification)) antigas_com_categoria,
 (select count(*) from questions) questions""")[0], default=str))
        print(select("select * from content_coverage"))
    elif f == "reverter":
        print(run(f"begin; delete from question_categories where question_id in (select question_id from question_category_classification where batch_code='{LOTE}'); "
                  f"delete from question_category_classification where batch_code='{LOTE}'; commit; select 1 j;"))


if __name__ == "__main__":
    main(sys.argv[1])
