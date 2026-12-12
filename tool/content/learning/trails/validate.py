"""Valida out/tracks_seed.json contra o banco (SELECT) e o inventario de fichas; escreve out/validacao.md."""
import json, os, sys
SP = r"C:\Users\lucas\AppData\Local\Temp\claude\s\518213104957\scratchpad"; sys.path.insert(0, SP)
import db
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, "out")
seed = json.load(open(os.path.join(OUT, "tracks_seed.json"), encoding="utf-8"))["tracks"]
inv = {f["id"]: f for f in json.load(open(os.path.join(SP, "learning", "fichas_inventario.json"), encoding="utf-8"))}
c = db.connect()
nodes = {r[0]: (r[1], r[2], r[3]) for r in c.execute("select id::text,subject,title,parent_id::text from catalog_nodes")}
qd = dict(c.execute("select catalog_node_id::text,count(*) from servable_questions group by 1").fetchall())
kids = {}
for i, (s, t, p) in nodes.items(): kids.setdefault(p, []).append(i)
def desc(i): return {i}.union(*[desc(k) for k in kids.get(i, [])])
def tot(i): return qd.get(i, 0) + sum(tot(k) for k in kids.get(i, []))
KINDS = {"theory", "practice", "mixed", "review", "assessment", "mock"}
errs, lines = [], []
slugs = set()
def E(slug, msg): errs.append(f"[{slug}] {msg}")
for t in seed:
    s = t["slug"]
    if s in slugs: E(s, "slug duplicado")
    slugs.add(s)
    st = t["steps"]
    if len(st) < 4 and t["readiness"] != "incompleta_poucas_etapas": E(s, f"menos de 4 etapas ({len(st)})")  # D4: compacta 4-5
    if [x["position"] for x in st] != list(range(1, len(st) + 1)): E(s, "posicoes nao sequenciais")
    if not t["objectives"] or not t["description"]: E(s, "sem objetivos/descricao")
    for lg in ("en", "es"):
        tr = t["translations"].get(lg)
        if not tr or not tr["title"] or not tr["description"] or len(tr["objectives"]) != len(t["objectives"]): E(s, f"traducao {lg} incompleta"); continue
        for x in st:
            e = tr["steps"].get(str(x["position"]))
            if not e or not e["title"] or not e["objective"]: E(s, f"traducao {lg} etapa {x['position']}")
    pos = {x["position"] for x in st}
    adj = {}
    topic_nodes = set()
    for x in st:
        if x["kind"] not in KINDS: E(s, f"kind invalido {x['position']}")
        if not x["node_ids"]: E(s, f"etapa {x['position']} sem nos")
        for n in x["node_ids"]:
            if n not in nodes: E(s, f"no inexistente {n}")
        for sid in x["sheet_source_ids"]:
            f = inv.get(sid)
            if not f: E(s, f"ficha inexistente {sid}")
            elif f["catalog_node_id"] not in desc(x["node_ids"][0]): E(s, f"ficha {sid} fora dos nos da etapa {x['position']}")
        adj[x["position"]] = x["prerequisite_positions"]
        for p in x["prerequisite_positions"]:
            if p not in pos or p >= x["position"]: E(s, f"prerequisito invalido {x['position']}->{p}")
        if x["kind"] in ("mixed", "practice"):
            q = sum(tot(n) for n in x["node_ids"]); topic_nodes.add(x["node_ids"][0])
            if q < 9: E(s, f"etapa {x['position']} com {q} questoes")
            if x["practice_target"] > q: E(s, f"practice_target>{q} etapa {x['position']}")
            if x["kind"] == "mixed" and not x["sheet_source_ids"]: E(s, f"mixed sem ficha {x['position']}")
            if x["kind"] == "practice" and x["sheet_source_ids"]: E(s, f"practice com ficha {x['position']}")
        if x["kind"] == "assessment":
            for p in x["config"].get("positions", []):
                if p not in pos or p >= x["position"]: E(s, f"avaliacao com posicao invalida {p}")
            if not x["config"].get("positions"): E(s, "avaliacao sem positions")
            if {st[p - 1]["node_ids"][0] for p in x["config"]["positions"]} != topic_nodes: E(s, "avaliacao nao cobre todos os topicos")
        if x["kind"] == "review":
            rp = x["config"].get("review_of_positions", [])
            if not rp or any(p >= x["position"] for p in rp): E(s, f"revisao invalida {x['position']}")
    if st[-1]["kind"] != "assessment": E(s, "ultima etapa nao e avaliacao")
    # ciclos (DFS)
    seen = {}
    def dfs(u):
        seen[u] = 1
        for v in adj.get(u, []):
            if seen.get(v) == 1 or (v not in seen and dfs(v)): return True
        seen[u] = 2; return False
    if any(u not in seen and dfs(u) for u in adj): E(s, "ciclo de prerequisitos")
    nt = len(topic_nodes)
    lines.append((s, t["readiness"], len(st), nt, sum(1 for x in st if x["kind"] == "mixed"), sum(1 for x in st if x["kind"] == "practice"),
                  sum(tot(n) for n in topic_nodes), min(tot(n) for n in topic_nodes), t["est_minutes"]))
md = ["# Validacao das trilhas iniciais (tracks_seed.json)", "", f"Trilhas: {len(seed)} - erros: {len(errs)}. Banco consultado somente com SELECT.", "",
      "| trilha | prontidao | etapas | topicos | mixed | so pratica | questoes servaveis (soma) | min/topico | min. estimados |", "|---|---|---|---|---|---|---|---|---|"]
md += [f"| {a} | {b} | {c_} | {d} | {e} | {f} | {g} | {h} | {i} |" for a, b, c_, d, e, f, g, h, i in lines]
md += ["", "## Verificacoes", "", "- slugs unicos; posicoes 1..N; kind valido; nos existentes em catalog_nodes; fichas existentes no inventario", "- sem ciclos e prerequisite_positions vazio; practice_target <= questoes servaveis (descendentes incluidos); topicos >= 9 questoes",
       "- mixed exige ficha mapeada; practice nao tem ficha; revisao e avaliacao apontam so para posicoes anteriores; avaliacao final cobre todos os topicos", "- traducoes en/es para titulo, descricao, objetivos e todas as etapas", "", "## Erros", ""]
md += [f"- {e}" for e in errs] or ["Nenhum."]
open(os.path.join(OUT, "validacao.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
print(len(errs), "erros"); [print(e) for e in errs]
