#!/usr/bin/env python3
"""Prepara (zero tokens) o material de revisão independente das famílias SEM certificação válida.
  python exportar_revisao.py <saida_dir> [--shards 3] [--amostras 6]
Cada família vira um item: metadados, código-fonte da função geradora e N questões geradas (com gabarito e verificação).
O revisor devolve uma linha por família: {familia, parecer: certificar|corrigir, problemas[], capacidade_pedagogica} (formato de `certificar.py registrar`)."""
import inspect, json, os, random, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
import certificar as C, gerador as G

saida = sys.argv[1]; shards = int(sys.argv[sys.argv.index("--shards") + 1]) if "--shards" in sys.argv else 3
n_am = int(sys.argv[sys.argv.index("--amostras") + 1]) if "--amostras" in sys.argv else 6
reg = json.load(open(C.REG, encoding="utf-8"))
pend = [n for n in G.FAMILIAS if not C.certificada(n, reg)]
os.makedirs(saida, exist_ok=True)
itens = []
for n in pend:
    rng = random.Random(7); qs = []
    for k in range(n_am * 3):
        if len(qs) >= n_am: break
        q = G.montar(n, rng, k % 4)
        if all(q["enunciado"] != x["enunciado"] for x in qs): qs.append(q)
    f = G.FAMILIAS[n]
    itens.append({"familia": n, "materia": f[0], "topico": f[1], "categorias": f[2], "estado_atual": reg.get(n, {}).get("status", "sem_registro"),
                  "pendencias_anteriores": reg.get(n, {}).get("pendencias", []), "codigo_funcao": inspect.getsource(f[3]),
                  "questoes": [{k: q[k] for k in ("enunciado", "alternativas", "gabarito", "explicacao", "dificuldade") if k in q} | {"verificacao_codigo": q["verificacao"]["codigo"]} for q in qs]})
for s in range(shards):
    with open(os.path.join(saida, f"entrada_{s + 1}.jsonl"), "w", encoding="utf-8") as fo:
        for it in itens[s::shards]: fo.write(json.dumps(it, ensure_ascii=False) + "\n")
print(f"{len(itens)} famílias em {shards} lotes: {[it['familia'] for it in itens]}")
