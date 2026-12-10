"""Gera docs/learning/FICHAS_RETENCAO.md: destino de cada uma das 260 fichas originais no seed recuperado (out/theory_seed_recuperado.json).
Uso: python report_retencao.py (de qualquer pasta)."""
import json, os, collections
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, "out")
J = lambda p: json.load(open(os.path.join(OUT, p), encoding="utf-8"))
orig = J("theory_seed.json"); rec = {s["source_id"]: s for s in J("theory_seed_recuperado.json")}
apos = {a["source_id"]: a for a in J("rec_aposentadas.json")}
rows = []; cnt = collections.Counter()
for s in orig:
    sid = s["source_id"]
    if sid in rec:
        r = rec[sid]; st = r["review_state"]; det = f"no seed recuperado; lote {r.get('lote') or '-'}; revisão humana {'pendente' if r.get('requires_human_review') else 'não exigida (ainda não aprovada)'}"
    elif sid in apos:
        a = apos[sid]; st = "aposentada"; det = f"{a['acao']} em `{a['alvo']}` ({a['lote']}): {a['motivo']}"
    else:
        st = "fora_do_seed"; det = "sem registro de recuperação"
    cnt[st] += 1; rows.append((st, s["subject"], sid, s["title"], det))
rows.sort()
out = ["# Destino das 260 fichas originais (seed recuperado)", "",
       "Nenhuma ficha está `aprovada` por humano nem publicada: revisão por IA não equivale a revisão humana (D2: só `aprovada` publica). "
       f"Seed recuperado: **{len(rec)} fichas** em {len({s['subject'] for s in rec.values()})} matérias; {len(apos)} aposentadas por fusão/duplicidade.", "",
       "Resumo: " + ", ".join(f"{k}: {v}" for k, v in sorted(cnt.items())), "",
       "| Estado | Matéria | Ficha | Título | Situação |", "|---|---|---|---|---|"]
for st, sub, sid, t, d in rows:
    out.append(f"| {st} | {sub} | `{sid}` | {t.replace('|','/')} | {d.replace('|','/')} |")
open(os.path.join(H, "..", "..", "..", "docs", "learning", "FICHAS_RETENCAO.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
print(len(rows), dict(cnt))
