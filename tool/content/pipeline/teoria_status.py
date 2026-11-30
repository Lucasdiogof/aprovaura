#!/usr/bin/env python3
"""Status consolidado das fichas teóricas e trilhas (zero tokens) -> docs/content/TEORIA_STATUS.md. Revisão por IA ≠ revisão humana."""
import collections, glob, json, os
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
rd = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
fich = {}
for f in glob.glob(os.path.join(C, "batches", "lote-*", "autoria", "*teoria*.jsonl")):
    for q in rd(f): fich[q["id"]] = q
rev = {}  # último parecer conhecido, em ordem cronológica de arquivos
for f in [os.path.join(C, "batches", "lote-0006", "revisao_teoria", "teoria_compl_revisao.jsonl")] + [os.path.join(C, "revisao_teoria", n) for n in ("revisao_a.jsonl", "revisao_b.jsonl", "rerevisao_corrigidas.jsonl", "rerevisao_2a.jsonl")]:
    if os.path.exists(f):
        for r in rd(f): rev[r["id"]] = r
seg = {r["id"] for r in rd(os.path.join(C, "revisao_teoria", "fichas_corrigidas_2a.jsonl"))} if os.path.exists(os.path.join(C, "revisao_teoria", "fichas_corrigidas_2a.jsonl")) else set()
c = collections.Counter(); hum = 0; sem = []
for i, q in fich.items():
    r = rev.get(i)
    corr = (i in seg and not os.path.exists(os.path.join(C, "revisao_teoria", "rerevisao_2a.jsonl"))) or (q.get("revisao_status") == "corrigida_ia_pendente_nova_revisao" and (r is None or r["parecer"] == "ajustar"))
    if r is None and not corr: e = "sem_parecer_independente" if not i.startswith("L1-teo") else "revisada_lote_0001 (anterior)"
    elif corr: e = "corrigida_aguarda_nova_revisao_ia"
    else: e = "aprovada_ia" if r["parecer"] == "aprovado" else "ajustar_pendente"
    if e == "sem_parecer_independente": sem.append(i)
    c[e] += 1; hum += bool(q.get("requer_revisao_humana") or (r or {}).get("requer_revisao_humana"))
tr = glob.glob(os.path.join(C, "curriculum", "trilhas", "*.json")); st = collections.Counter(json.load(open(f, encoding="utf-8")).get("status") for f in tr)
S = ["# Status de teorias e trilhas (gerado por `pipeline/teoria_status.py`)", "", f"Fichas: **{len(fich)}**", "", "| estado | fichas |", "|---|---|"] + [f"| {k} | {v} |" for k, v in c.most_common()]
S += ["", f"Requer revisão humana especializada: **{hum}** fichas (IA não aprova conteúdo normativo). Sem parecer independente: {len(sem)}.", "", f"Trilhas: **{len(tr)}** · status: {dict(st)} (revisão por IA; 5 trilhas de humanas sem lista de tópicos na matriz para conferir cobertura).",
      "", "Fluxo: ficha → parecer IA → correção (arquivo `fichas_corrigidas_*`, original em `versoes/fichas_pre_correcao/`) → nova revisão IA → revisão humana onde indicado. Fontes a verificar: `revisao_humana/fila_documental.jsonl`."]
open(os.path.join(C, "..", "..", "docs", "content", "TEORIA_STATUS.md"), "w", encoding="utf-8", newline="\n").write("\n".join(S) + "\n"); print(dict(c), hum, len(sem))
