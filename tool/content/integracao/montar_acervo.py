"""Monta o conjunto integrável do acervo novo (só leitura; não escreve no banco).
Usa a contagem canônica (publicável, não bloqueado, não duplicado) + checagens de duplicidade contra o BANCO VIVO
+ visão embaralhada (embaralhar.aplicar). Saída: integracao/manifesto.json (dados completos em arquivo temporário informado).
  python integracao/montar_acervo.py <saida_completa.json>"""
import collections, json, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.join(AQUI, "..")
sys.path[:0] = [os.path.join(C, "pipeline"), os.path.join(C, "lib")]
import canonica as K, dedupe, embaralhar
from prodread import select

rows = K.carregar(); bl = K.bloqueios(); tot, *_ = K.contar(rows)
reais = {i: q for i, q in rows.items() if q.get("enunciado")}
filhos = collections.defaultdict(list)
for i, q in reais.items():
    if q.get("reparo_de") in reais: filhos[q["reparo_de"]].append(i)
def raiz(i):
    s = set()
    while reais[i].get("reparo_de") in reais and i not in s: s.add(i); i = reais[i]["reparo_de"]
    return i
lin = collections.defaultdict(list)
for i in reais: lin[raiz(i)].append(i)
atual = {r: max([i for i in ids if not filhos.get(i)] or ids) for r, ids in lin.items()}
vivas = [a for a in atual.values() if reais[a]["estado"] != "desatualizada"]
vivas = [a for a in vivas if not (reais[a]["estado"] == "rejeitada" and any("deduplicacao" in str(m) for m in reais[a].get("motivos") or []))]
pt = collections.defaultdict(list)
for a in vivas: pt[K.norm(reais[a]["enunciado"])].append(a)
leg = K.legado(); unicas = []
for t, ids in pt.items():
    if t in leg: continue
    ids.sort(key=lambda a: (K.ORDEM.get(reais[a]["estado"], 5), a)); unicas.append(ids[0])
pub = sorted(a for a in unicas if reais[a]["estado"] == "publicavel" and a not in bl)
assert len(pub) == tot["publicavel"], (len(pub), tot["publicavel"])

# banco vivo: duplicidade exata e quase-duplicata
live = select("select id,prompt,options from questions")
idx = dedupe.Index()
for r in live: idx.add(r["id"], r["prompt"], r["options"])
dup_live = []
for a in pub:
    q = reais[a]; hit = idx.query(q["enunciado"], q["alternativas"])
    if hit[0]: dup_live.append((a, hit[0], round(hit[1], 3), hit[2]))
# entre si (quase-duplicata) — informativo
idx2 = dedupe.Index(); dup_int = []
for a in pub:
    q = reais[a]; hit = idx2.query(q["enunciado"], q["alternativas"], thr_prompt=0.9, thr_full=0.92)
    if hit[0]: dup_int.append((a, hit[0], round(hit[1], 3), hit[2]))
    idx2.add(a, q["enunciado"], q["alternativas"])
cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))
novas = {n["slug"] for n in cur["novas"]}
nodes = select("select distinct subject from catalog_nodes"); sub_live = {r["subject"] for r in nodes}
out = []
for a in pub:
    q = embaralhar.aplicar(reais[a]); m = q["materia"]
    destino = "promover" if m in sub_live else ("fora_atualidades_dossie" if m == "atualidades" else "fora_redacao_sem_catalogo" if m == "redacao" else "staging_materia_nova")
    out.append({"id": a, "materia": m, "topico": q["topico"], "categorias": q["categorias"], "idioma": q.get("idioma", "pt-BR"), "enunciado": q["enunciado"],
                "alternativas": q["alternativas"], "gabarito": q["gabarito"], "explicacao": q["explicacao"], "dificuldade": q["dificuldade"], "origem": q["origem"],
                "referencias": q.get("referencias", []), "data_referencia": q.get("data_referencia"), "expira_em": q.get("expira_em"), "lote": reais[a]["_lote"] if "_lote" in reais[a] else None,
                "embaralhada": q.get("embaralhada", False), "destino": destino})
json.dump(out, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False)
res = {"publicaveis": len(pub), "dup_banco_vivo": dup_live, "dup_entre_si_quase": dup_int, "destino": collections.Counter(o["destino"] for o in out),
       "materias_novas_com_conteudo": len({o["materia"] for o in out if o["materia"] in novas}), "materias_existentes_com_conteudo": len({o["materia"] for o in out if o["materia"] in cur["existentes"]}),
       "gabarito_visao_importada": collections.Counter(o["gabarito"] for o in out), "nao_embaralhadas": sum(1 for o in out if not o["embaralhada"]),
       "banco_vivo_questoes": len(live)}
json.dump(res, open(os.path.join(AQUI, "manifesto.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=lambda x: dict(x))
print(json.dumps(res, ensure_ascii=False, default=lambda x: dict(x))[:3000])
