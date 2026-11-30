"""Amostra estratificada e reprodutível (seed fixa) para a auditoria geral de qualidade: por lote (21) + acervo legado,
balanceada por matéria e dificuldade dentro de cada estrato; exclui itens já bloqueados e os da auditoria anterior.
Saída: state/auditoria_geral/amostra_{A,B,C}.jsonl (+ amostra_manifesto.json). Rodar: python amostra_geral.py [por_lote] [legado]"""
import collections, glob, json, os, random, sys
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
POR_LOTE = int(sys.argv[1]) if len(sys.argv) > 1 else 8; N_LEG = int(sys.argv[2]) if len(sys.argv) > 2 else 40
GER = {"lote-0008", "lote-0009", "lote-0013", "lote-0014", "lote-0015", "lote-0016", "lote-0017", "lote-0018"}  # lotes dominados por geradores de código
rnd = random.Random(20261201)
bloq = {i for b in json.load(open(os.path.join(C, "state", "qualidade_bloqueios.json"), encoding="utf-8"))["bloqueios"] for i in b["ids"]}
ant = {r["id"] for r in jl(os.path.join(C, "state", "auditoria_pedagogica_amostra.jsonl"))} if os.path.exists(os.path.join(C, "state", "auditoria_pedagogica_amostra.jsonl")) else set()

def estrato(itens, n):
    por = collections.defaultdict(list)
    for q in itens: por[(q.get("materia"), q.get("dificuldade") or q.get("difficulty"))].append(q)
    ch = list(por.values()); [rnd.shuffle(x) for x in ch]; rnd.shuffle(ch); out = []; i = 0
    while len(out) < n and any(ch):
        if ch[i % len(ch)]: out.append(ch[i % len(ch)].pop())
        i += 1
    return out

S = []
for p in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
    lote = p.split(os.sep)[-3]
    it = [q for q in jl(p) if q.get("estado") == "publicavel" and q.get("enunciado") and q["id"] not in bloq and q["id"] not in ant]
    for q in estrato(it, POR_LOTE):
        S.append(dict(id=q["id"], lote=lote, origem=q.get("origem"), gerada_por_codigo=lote in GER, materia=q.get("materia"), topico=q.get("topico"), dificuldade=q.get("dificuldade"),
                      enunciado=q["enunciado"], alternativas=q["alternativas"], gabarito=q["gabarito"], explicacao=q.get("explicacao"), referencias=q.get("referencias")))
leg = jl(os.path.join(C, "state", "legacy_full.jsonl"))
for q in estrato([dict(x, materia=x.get("materia"), dificuldade=x.get("difficulty")) for x in leg], N_LEG):
    S.append(dict(id=q["id"], lote="legado_producao", origem="legado", gerada_por_codigo=False, materia=q.get("materia"), topico=q.get("topico"), dificuldade=q.get("difficulty"),
                  enunciado=q["prompt"], alternativas=q["options"], gabarito=q["correct_index"], explicacao=q.get("explanation"), referencias=None))
grupos = {"A": [s for s in S if s["lote"] in ("legado_producao",) or s["lote"] <= "lote-0007"],
          "B": [s for s in S if s["gerada_por_codigo"] and s["lote"] > "lote-0007"],
          "C": [s for s in S if s["lote"] not in ("legado_producao",) and s["lote"] > "lote-0007" and not s["gerada_por_codigo"]]}
d = os.path.join(C, "state", "auditoria_geral"); os.makedirs(d, exist_ok=True)
for k, v in grupos.items():
    rnd.shuffle(v); open(os.path.join(d, f"amostra_{k}.jsonl"), "w", encoding="utf-8", newline="\n").write("\n".join(json.dumps(x, ensure_ascii=False) for x in v) + "\n")
json.dump({"seed": 20261201, "por_lote": POR_LOTE, "legado": N_LEG, "tamanhos": {k: len(v) for k, v in grupos.items()}, "por_materia": dict(collections.Counter(s["materia"] for s in S)), "total": len(S)},
          open(os.path.join(d, "amostra_manifesto.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in grupos.items()}, len(S), "materias", len({s["materia"] for s in S}))
