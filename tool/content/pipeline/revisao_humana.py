#!/usr/bin/env python3
"""Infraestrutura LOCAL de revisão humana especializada (sem portal; zero tokens; não simula revisão humana com IA).
  python revisao_humana.py preparar             gera tool/content/revisao_humana/{fila.jsonl, export/<especialidade>.jsonl, export/<especialidade>.md, RELATORIO.md}
  python revisao_humana.py registrar <decisoes.jsonl>   registra decisões de especialistas HUMANOS (aprovar|corrigir|rejeitar) e atualiza o estado do lote
Formato de decisão (uma linha JSON): {"id","decisao":"aprovar|corrigir|rejeitar","revisor":"nome humano","registro_profissional":"opcional","data":"AAAA-MM-DD","nota":"...","correcao":{campos opcionais}}
`aprovar` => publicavel (ainda NÃO publicado em produção); `rejeitar` => rejeitada; `corrigir` => volta a rejeitada com motivo `correcao_humana_solicitada` (entra em recuperação com a nota do revisor).
Revisor com nome vazio, ou que se declare IA/modelo (ex.: claude, gpt, ia, bot), é recusado."""
import collections, json, os, re, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import canonica, run  # noqa: E402

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "revisao_humana")
GRUPOS = {  # especialidade -> matérias
    "direito_publico": {"dir_constitucional", "dir_administrativo", "dir_eleitoral", "dir_tributario", "dir_internacional_publico", "dir_previdenciario", "licitacoes_contratos", "etica_servico_publico", "gestao_licitacoes"},
    "direito_privado_empresarial": {"dir_civil", "dir_empresarial", "dir_consumidor", "dir_proc_civil"},
    "direito_penal_processual_penal": {"dir_penal", "dir_proc_penal"},
    "direito_trabalho": {"dir_trabalho", "dir_proc_trabalho"},
    "direito_ambiental_humanos": {"dir_ambiental", "direitos_humanos"},
    "educacao_legislacao_educacional": {"gestao_escolar", "educacao_inclusiva", "legislacao_educacional", "legislacao_especifica", "politicas_publicas", "pedagogia", "didatica", "psicologia_educacao"},
    "saude_publica": {"saude_publica_sus"},
    "contabilidade_orcamento_auditoria": {"contabilidade_publica", "afo", "auditoria", "contabilidade_geral", "contabilidade_custos", "contabilidade_publica_afo"},
    "financeiro_bancario_economia": {"conhecimentos_bancarios", "economia", "educacao_financeira", "matematica_financeira"},
    "redacao_oficial_arquivologia": {"redacao_oficial", "arquivologia"},
}
IA = re.compile(r"\b(claude|gpt|chatgpt|gemini|llm|ia|ai|bot|modelo|assistente)\b", re.I)


def especialidade(materia):
    return next((g for g, ms in GRUPOS.items() if materia in ms), "outras")


def motivo_exigencia(q):
    m = ["matéria normativa/contábil: revisão de IA não substitui revisão humana especializada"] if q["materia"] in __import__("qc").ESPECIALISTA else []
    rev = q.get("revisao") or {}
    if rev.get("fonte_verificada") is None: m.append("fonte não verificada em texto literal (sem leitor local ou conceito sem dispositivo)")
    if rev.get("fonte_verificada") is False: m.append("fonte citada NÃO confere com o texto lido")
    for t in (rev.get("motivos") or []) + (q.get("motivos") or []):
        if re.search(r"revog|desatualiz|vigên|vigenc|confer", str(t), re.I): m.append("alerta do revisor: " + str(t)[:160])
    return m or ["exigência de revisão especializada da matéria"]


def prioridade(q, motivos):
    txt = " ".join(motivos).lower(); rev = q.get("revisao") or {}
    if rev.get("fonte_verificada") is False or "revog" in txt or "desatualiz" in txt: return "alta"
    return "baixa" if rev.get("fonte_verificada") is True else "media"


def cadeia(q, rows):
    out, cur, seen = [], q, set()
    while cur.get("reparo_de") in rows and cur["id"] not in seen:
        seen.add(cur["id"]); cur = rows[cur["reparo_de"]]
        out.append({"id": cur["id"], "estado": cur["estado"], "motivos": (cur.get("motivos") or [])[:3], "parecer": (cur.get("revisao") or {}).get("parecer")})
    return out


def preparar():
    rows = canonica.carregar(); filhos = {q.get("reparo_de") for q in rows.values()}; vistos = {}
    fila = []
    for q in rows.values():
        if q["estado"] != "revisao_especializada_pendente" or q["id"] in filhos or not q.get("enunciado"): continue
        mot = motivo_exigencia(q)
        fila.append({"id": q["id"], "lote": q["_lote"], "especialidade": especialidade(q["materia"]), "materia": q["materia"], "topico": q.get("topico"), "dificuldade": q.get("dificuldade"),
                     "prioridade": prioridade(q, mot), "motivo_exigencia": mot, "dispositivos": q.get("referencias") or [], "data_referencia": q.get("data_referencia"),
                     "enunciado": q["enunciado"], "alternativas": q["alternativas"], "gabarito": q["gabarito"], "explicacao": q.get("explicacao"),
                     "pareceres_anteriores": {"resolucao_cega": {k: (q.get("resolucao") or {}).get(k) for k in ("resposta", "confianca", "ambigua", "comentario")}, "revisao_pedagogica_ia": q.get("revisao")},
                     "historico_versoes": cadeia(q, rows), "revisao_humana": None})
    ordem = {"alta": 0, "media": 1, "baixa": 2}; fila.sort(key=lambda x: (x["especialidade"], ordem[x["prioridade"]], x["materia"], x["topico"] or "", x["id"]))
    dec = decisoes()
    for x in fila:
        if x["id"] in dec: x["revisao_humana"] = dec[x["id"]]
    os.makedirs(os.path.join(RAIZ, "export"), exist_ok=True)
    with open(os.path.join(RAIZ, "fila.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for x in fila: f.write(json.dumps(x, ensure_ascii=False) + "\n")
    por = collections.defaultdict(list)
    for x in fila: por[x["especialidade"]].append(x)
    for esp, xs in por.items():
        with open(os.path.join(RAIZ, "export", esp + ".jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for x in xs: f.write(json.dumps(x, ensure_ascii=False) + "\n")
        md = [f"# Revisão humana — {esp} ({len(xs)} questões)", "", "Para cada questão registre uma linha em decisoes.jsonl (ver `revisao_humana.py`). IA não substitui esta revisão.", ""]
        for x in xs:
            md += [f"## {x['id']} · {x['materia']} / {x['topico']} · prioridade {x['prioridade']} · {x['dificuldade']}", "", "**Motivo da exigência:** " + "; ".join(x["motivo_exigencia"]),
                   "**Dispositivos:** " + (", ".join(f"{r.get('citacao')} [{r.get('fonte')}]" for r in x["dispositivos"]) or "(sem referência registrada)"), "", x["enunciado"], ""]
            md += [f"{'ABCDE'[i]}) {a}" for i, a in enumerate(x["alternativas"])] + ["", f"**Gabarito:** {'ABCDE'[x['gabarito']]}", "", "**Explicação:** " + (x["explicacao"] or ""), "",
                   f"**Parecer IA:** {(x['pareceres_anteriores']['revisao_pedagogica_ia'] or {}).get('parecer')} · cega: {x['pareceres_anteriores']['resolucao_cega'].get('resposta')} · versões anteriores: {len(x['historico_versoes'])}", "", "---", ""]
        open(os.path.join(RAIZ, "export", esp + ".md"), "w", encoding="utf-8", newline="\n").write("\n".join(md))
    rel = ["# Fila de revisão humana especializada", "", f"Gerada em {time.strftime('%Y-%m-%d')} por `revisao_humana.py preparar` (fonte: contagem canônica). **Nenhuma questão aqui foi aprovada por humano; nada publicado.**", "",
           f"Total na fila: **{len(fila)}** · decisões humanas já registradas: {sum(1 for x in fila if x['revisao_humana'])}", "", "| especialidade | alta | média | baixa | total |", "|---|---|---|---|---|"]
    for esp, xs in sorted(por.items(), key=lambda kv: -len(kv[1])):
        c = collections.Counter(x["prioridade"] for x in xs); rel.append(f"| {esp} | {c['alta']} | {c['media']} | {c['baixa']} | {len(xs)} |")
    rel += ["", "## Por matéria e tópico (top 40)", "", "| matéria | tópico | questões |", "|---|---|---|"]
    for (m, t), n in collections.Counter((x["materia"], x["topico"]) for x in fila).most_common(40): rel.append(f"| {m} | {t} | {n} |")
    rel += ["", "## Dispositivos mais citados", ""]
    for d, n in collections.Counter(f"{r.get('citacao')} [{r.get('fonte')}]" for x in fila for r in x["dispositivos"]).most_common(25): rel.append(f"- {d}: {n}")
    open(os.path.join(RAIZ, "RELATORIO.md"), "w", encoding="utf-8", newline="\n").write("\n".join(rel) + "\n")
    print(f"fila: {len(fila)} · especialidades: { {k: len(v) for k, v in por.items()} }")


def decisoes():
    p = os.path.join(RAIZ, "decisoes_humanas.jsonl")
    return {json.loads(l)["id"]: json.loads(l) for l in open(p, encoding="utf-8") if l.strip()} if os.path.exists(p) else {}


def registrar(path):
    rows = canonica.carregar(); ok = rec = 0; os.makedirs(RAIZ, exist_ok=True); erros = []
    por_lote = collections.defaultdict(list)
    for l in open(path, encoding="utf-8"):
        if not l.strip(): continue
        d = json.loads(l); q = rows.get(d.get("id"))
        if not q or q["estado"] != "revisao_especializada_pendente": erros.append((d.get("id"), "questão inexistente ou fora da fila")); continue
        if d.get("decisao") not in ("aprovar", "corrigir", "rejeitar"): erros.append((d["id"], "decisão inválida")); continue
        nome = (d.get("revisor") or "").strip()
        if not nome or IA.search(nome): erros.append((d["id"], "revisor ausente ou declarado como IA (revisão humana não pode ser simulada)")); continue
        if d["decisao"] != "aprovar" and not (d.get("nota") or "").strip(): erros.append((d["id"], "corrigir/rejeitar exige nota")); continue
        d.setdefault("data", time.strftime("%Y-%m-%d")); por_lote[q["_lote"]].append(d)
    for lote, ds in por_lote.items():
        est = run.load(lote)
        for d in ds:
            q = est[d["id"]]; q["revisao_humana"] = {k: d.get(k) for k in ("decisao", "revisor", "registro_profissional", "data", "nota", "correcao")}
            if d["decisao"] == "aprovar": run.mover(q, "publicavel", "revisao_humana_especializada"); ok += 1
            elif d["decisao"] == "rejeitar": run.mover(q, "rejeitada", "revisao_humana_especializada", "rejeitada por especialista: " + d["nota"][:200]); rec += 1
            else: q["motivos"] = (q.get("motivos") or []) + ["correcao_humana_solicitada: " + d["nota"][:300]]; run.mover(q, "rejeitada", "revisao_humana_especializada", "correção solicitada por especialista"); rec += 1
            with open(os.path.join(RAIZ, "decisoes_humanas.jsonl"), "a", encoding="utf-8", newline="\n") as f: f.write(json.dumps(d, ensure_ascii=False) + "\n")
        run.save(lote, est)
    print(f"aprovadas: {ok} · rejeitadas/correção: {rec} · recusadas: {len(erros)}")
    for e in erros[:20]: print("  recusada:", e)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["preparar"]: preparar()
    elif a[:1] == ["registrar"] and len(a) > 1: registrar(a[1])
    else: print(__doc__)
