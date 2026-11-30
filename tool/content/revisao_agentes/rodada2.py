"""Rodada 2 (01/12/2026): monta a fila D (reescrita, revisao_humana por falta de fonte, rejeitadas do lote-0022) em state/revisao_agentes_r2/fila.
Uso: python rodada2.py  (depois REVISAO_ST=state/revisao_agentes_r2 REVISAO_REG=registro/revisao_agentes_r2.jsonl python revisao_agentes.py r2in|r3in|consolidar)"""
import glob, json, os, sys, collections
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [os.path.join(C, "pipeline"), os.path.join(C, "lib")]
import canonica
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
OLD = os.path.join(C, "state", "revisao_agentes"); NEW = os.path.join(C, "state", "revisao_agentes_r2")
reg = {r["id"]: r for r in jl(os.path.join(C, "registro", "revisao_agentes.jsonl"))}
fila = {r["id"]: r for p in sorted(glob.glob(os.path.join(OLD, "fila", "*.jsonl"))) for r in jl(p)}
rows = canonica.carregar(); out = collections.defaultdict(list)
for i, r in reg.items():
    if r["classificacao"] in ("reescrita", "revisao_humana"):
        f = dict(fila[i]); f["parecer_anterior"] = {**(f.get("parecer_anterior") or {}), "rodada1_classificacao": r["classificacao"], "rodada1_motivos": r["motivos"][:2]}
        out[f["materia"]].append(f)
for q in rows.values():
    if q.get("_lote") == "lote-0022" and q["estado"] == "rejeitada":
        out[q["materia"]].append({"id": q["id"], "materia": q["materia"], "topico": q.get("topico"), "dificuldade": q.get("dificuldade"), "origem": q.get("origem"),
            "enunciado": q["enunciado"], "alternativas": q["alternativas"], "gabarito": int(q["gabarito"]), "explicacao": q.get("explicacao"), "referencias": q.get("referencias"),
            "data_referencia": q.get("data_referencia"), "expira_em": q.get("expira_em"), "categorias": q.get("categorias"),
            "parecer_anterior": {"rodada1_classificacao": "rejeitada_lote0022", "parecer": (q.get("revisao") or {}).get("parecer"), "motivos": q.get("motivos")}})
os.makedirs(os.path.join(NEW, "fila"), exist_ok=True); n = 0
for mat, xs in sorted(out.items()):
    for k in range(0, len(xs), 15):
        with open(os.path.join(NEW, "fila", f"D-{mat}-{k // 15 + 1:02d}.jsonl"), "w", encoding="utf-8", newline="\n") as fh:
            for x in sorted(xs[k:k + 15], key=lambda x: x["id"]): fh.write(json.dumps(x, ensure_ascii=False, sort_keys=True) + "\n")
        n += 1
print(sum(map(len, out.values())), "questões,", n, "blocos")
