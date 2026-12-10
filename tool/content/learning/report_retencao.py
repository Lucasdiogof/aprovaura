import json, collections
seed = json.load(open("out/theory_seed.json", encoding="utf-8"))
final = {s["source_id"] for s in json.load(open("out/theory_seed_final.json", encoding="utf-8"))}
held = {a: b for a, b in json.load(open("out/retidas_referencias.json", encoding="utf-8"))}
rev = {}
import glob
for f in glob.glob("review/out_*.json"):
    for r in json.load(open(f, encoding="utf-8")): rev[r["source_id"]] = r
rows = []
cnt = collections.Counter()
for s in seed:
    sid = s["source_id"]
    if sid in final: continue
    st = s["publishability"]
    reasons = list(s.get("publishability_reasons") or [])
    if sid in rev and rev[sid]["decisao"] == "reter":
        st = "retida_na_revisao_ia"; reasons = ["revisão IA: " + "; ".join(rev[sid].get("problemas", [])[:2])]
    if sid in held:
        st = "retida_referencias"; reasons = [held[sid]] + reasons
    cnt[st] += 1
    rows.append((st, s["subject"], sid, s["title"], "; ".join(reasons) or "-"))
rows.sort()
out = ["# Fichas não publicáveis agora — razão individual", "",
"Origem do número: o `AUDITORIA_TEORIA.md` (27/11) listava 125 fichas em 65 matérias e está defasado; o inventário atual (`TEORIA_STATUS.md`, normalizado em `out/theory_seed.json`) tem **260 fichas em 75 matérias**. Destas, **70** estão no seed final (`revisada_ia`, referências verificadas, nenhuma `aprovada` por humano); as **%d** restantes estão abaixo, uma a uma. (77 eram elegíveis; 1 foi retida pela revisão por IA e 6 pela verificação bibliográfica.)" % len(rows), "",
"Resumo: " + ", ".join(f"{k}: {v}" for k, v in cnt.items()), "",
"| Estado | Matéria | Ficha | Título | Razões |", "|---|---|---|---|---|"]
for st, sub, sid, t, r in rows:
    out.append(f"| {st} | {sub} | `{sid}` | {t.replace('|','/')} | {r.replace('|','/')} |")
open("../../../docs/learning/FICHAS_RETENCAO.md", "w", encoding="utf-8").write("\n".join(out) + "\n")
print(len(rows), cnt)
