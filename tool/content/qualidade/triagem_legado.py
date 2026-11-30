"""Triagem mecânica (zero tokens) do acervo legado em produção: marca candidatos a revisão por pistas objetivas. NÃO altera produção.
Sinais: correta >=1.5x o comprimento médio dos distratores; absolutos nos distratores e não na correta; explicação de <=1 linha; rótulo 'hard'. Saída: state/legado_triagem.json (+ resumo)."""
import collections, json, os, re
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ABS = re.compile(r"\b(sempre|nunca|jamais|todos|todas|nenhum|nenhuma|apenas|somente|unicamente|exclusivamente|totalmente|ausência total|qualquer)\b", re.I)
out = []; cnt = collections.Counter(); porm = collections.defaultdict(collections.Counter)
for l in open(os.path.join(C, "state", "legacy_full.jsonl"), encoding="utf-8"):
    q = json.loads(l); o = q["options"]; c = q["correct_index"]; d = [x for i, x in enumerate(o) if i != c]
    if len(o) < 2 or not d: continue
    s = []
    if len(o[c]) >= 1.5 * (sum(len(x) for x in d) / len(d)): s.append("correta_muito_mais_longa")
    if sum(1 for x in d if ABS.search(x)) >= 2 and not ABS.search(o[c]): s.append("absolutos_nos_distratores")
    if len((q.get("explanation") or "").strip()) < 90: s.append("explicacao_curta")
    if str(q.get("difficulty")).lower() in ("hard", "dificil", "difícil", "3"): s.append("rotulo_dificil")
    for x in s: cnt[x] += 1
    if s: porm[q.get("materia")]["n"] += 1
    out.append(dict(id=q["id"], materia=q.get("materia"), sinais=s))
alto = [r["id"] for r in out if len([x for x in r["sinais"] if x != "rotulo_dificil"]) >= 2]
json.dump({"total": len(out), "contagem_sinais": cnt, "prioridade_alta_ids": alto, "por_materia": {m: v["n"] for m, v in porm.items()}}, open(os.path.join(C, "state", "legado_triagem.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), dict(cnt), "prioridade alta (>=2 sinais de forma):", len(alto))
