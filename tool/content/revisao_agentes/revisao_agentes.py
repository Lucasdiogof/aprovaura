#!/usr/bin/env python3
"""Revisão rigorosa por AGENTES especialistas (substitui a revisão humana individual por decisão do dono; NUNCA marca revisão humana, NUNCA aprova em massa).
Fluxo por questão:  R1 especialista (revisa/corrige, confere fonte local)  ->  R2 independente e CEGO (sem gabarito/explicação/parecer do R1)
  ->  conferências automáticas (forma, explicação, padrão editorial, duplicidade exata+MinHash, proveniência autoral)  ->  divergência => R3 -> persistindo => bloqueada.
  python revisao_agentes.py preparar [A|B] [--tam 20]   exporta fila em state/revisao_agentes/fila/<fila>-<materia>-NN.jsonl (R1 vê tudo)
  python revisao_agentes.py r2in                        gera entrada CEGA do R2 a partir dos R1 prontos (texto final, sem gabarito/explicação)
  python revisao_agentes.py r3in                        gera entrada do R3 para as divergências
  python revisao_agentes.py consolidar                  aplica regras, grava registro/revisao_agentes.jsonl e state/revisao_agentes/aprovadas.jsonl
  python revisao_agentes.py status
Classes: aprovada | corrigida_aprovada | reescrita | revisao_humana | rejeitada.  revisor_tipo é SEMPRE 'agente_ia'.
Formatos (uma linha JSON por questão, em state/revisao_agentes/{r1,r2,r3}/<bloco>.jsonl):
  R1: {id, agente, classificacao, correcao:{enunciado?,alternativas?,gabarito?,explicacao?}, dificuldade, gabarito_resolvido, ambiguidade, distratores,
       vigencia:'ok|nao_verificavel|desatualizado|n/a', fontes_verificadas:[{fonte,dispositivo,texto_conferido}], parecer}
  R2/R3 (cegos): {id, agente, resposta, ambigua, distratores:'bons|fracos', dificuldade, vigencia:'ok|duvida|desatualizado|n/a', parecer}"""
import collections, glob, hashlib, json, os, re, sys, datetime

AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [os.path.join(C, "pipeline"), os.path.join(C, "lib")]
ST = os.environ.get("REVISAO_ST") or os.path.join(C, "state", "revisao_agentes"); REG = os.environ.get("REVISAO_REG") or os.path.join(C, "registro", "revisao_agentes.jsonl")  # rodada 2 usa state/revisao_agentes_r2 + registro/revisao_agentes_r2.jsonl
CLASSES = ("aprovada", "corrigida_aprovada", "reescrita", "revisao_humana", "rejeitada")
APROV = ("aprovada", "corrigida_aprovada")
REVISOR_TIPO = "agente_ia"
HOJE = datetime.date.today().isoformat()
PADROES_RUINS = re.compile(r"\b(todas|nenhuma)\s+(as\s+)?(anteriores|alternativas|acima|abaixo)\b", re.I)
ORIGEM_OK = re.compile(r"^(autoral|gerad|familia|gerador)", re.I)  # proveniência autoral; terceiros sem licença nunca passam


def jl(p): return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []


def wjl(p, rows):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")


def lido(pasta):
    """Todas as linhas de state/revisao_agentes/<pasta>/*.jsonl indexadas por id (última vence)."""
    out = {}
    for p in sorted(glob.glob(os.path.join(ST, pasta, "*.jsonl"))):
        for r in jl(p): out[r["id"]] = r
    return out


def texto_final(q, r1):
    """Aplica a correção do R1 (campos opcionais) ao texto original. Alternativas e gabarito mudam juntos."""
    c = (r1 or {}).get("correcao") or {}
    return {"id": q["id"], "enunciado": c.get("enunciado", q["enunciado"]), "alternativas": c.get("alternativas", q["alternativas"]),
            "gabarito": int(c.get("gabarito", q["gabarito"])), "explicacao": c.get("explicacao", q.get("explicacao") or ""),
            "dificuldade": (r1 or {}).get("dificuldade") or q.get("dificuldade")}


def checagens(t, origem=None):
    """Conferências automáticas e determinísticas. Devolve lista de falhas (vazia = ok)."""
    f = []; alts = t["alternativas"]; norm = lambda s: re.sub(r"\W+", " ", s.lower()).strip()
    if not t["enunciado"].strip(): f.append("enunciado_vazio")
    if not 4 <= len(alts) <= 5: f.append("n_alternativas")
    if len({norm(a) for a in alts}) != len(alts) or any(not a.strip() for a in alts): f.append("alternativas_repetidas_ou_vazias")
    if not 0 <= t["gabarito"] < len(alts): f.append("gabarito_fora")
    if any(PADROES_RUINS.search(a) for a in alts): f.append("alternativa_todas_nenhuma_anteriores")
    if len(t["explicacao"] or "") < 150: f.append("explicacao_curta")
    if "  " in t["enunciado"] or t["enunciado"] != t["enunciado"].strip(): f.append("espacamento_enunciado")
    e = t["enunciado"].rstrip()  # enunciado de completar ("... denomina-se") pode terminar sem pontuação; interrogativo sem "?" ou termina em vírgula é defeito
    if e.endswith(",") or (e[-1:].isalnum() and "?" in e): f.append("pontuacao_enunciado")
    if t["enunciado"][:1].islower(): f.append("capitalizacao_enunciado")
    if origem is not None and not ORIGEM_OK.match(origem or ""): f.append("proveniencia_nao_autoral:" + str(origem))
    return f


def divergencias(r, t, normativa):
    m = []
    if int(r.get("resposta", -1)) != t["gabarito"]: m.append("resposta_cega_diverge")
    if r.get("ambigua"): m.append("ambigua")
    if normativa and r.get("vigencia") in ("duvida", "desatualizado"): m.append("vigencia_" + r["vigencia"])
    if r.get("distratores") == "fracos": m.append("distratores_fracos")
    return m


def classificar(q, r1, r2, r3, normativa, dup=None):
    """Regra pura (testada). q = original; r2/r3 cegos. Devolve (classe, motivos, precisa_r3)."""
    if not r1: return "revisao_humana", ["sem_r1"], False
    c1 = r1.get("classificacao")
    if c1 not in CLASSES: return "revisao_humana", ["classe_r1_invalida"], False
    if c1 not in APROV: return c1, ["r1:" + (r1.get("parecer") or "")[:200]], False
    t = texto_final(q, r1)
    falhas = checagens(t, q.get("origem"))
    if any(x.startswith("proveniencia") for x in falhas): return "revisao_humana", ["checagem:" + x for x in falhas], False
    if falhas: return "reescrita", ["checagem:" + x for x in falhas], False
    if dup: return "rejeitada", ["duplicada:" + dup], False
    if normativa:
        fv = [x for x in (r1.get("fontes_verificadas") or []) if x.get("fonte") and x.get("dispositivo") and x.get("texto_conferido")]
        if not fv or r1.get("vigencia") != "ok": return "revisao_humana", ["normativa_sem_fonte_local_verificada_ou_vigencia_nao_confirmada"], False
    if r1.get("ambiguidade") or int(r1.get("gabarito_resolvido", -1)) != t["gabarito"]: return "revisao_humana", ["r1_inconsistente_gabarito_ou_ambiguidade"], False
    if not r2: return "revisao_humana", ["aguardando_r2"], False
    d2 = divergencias(r2, t, normativa)
    if d2 == ["distratores_fracos"]: return "reescrita", ["distratores_fracos(R2): reescrever distratores"], False
    d2 = [x for x in d2 if x != "distratores_fracos"]
    if not d2: return c1, ["r1+r2_concordam"], False
    if not r3: return "revisao_humana", ["divergencia:" + ",".join(d2)], True
    d3 = [x for x in divergencias(r3, t, normativa) if x != "distratores_fracos"]
    if not d3: return c1, ["r3_resolveu_a_favor:" + ",".join(d2)], False
    return "revisao_humana", ["bloqueada_divergencia_persistente:" + ",".join(d3)], False


def indice_banco():
    """Duplicidade: legado + banco vivo (state/revisao_agentes/banco_vivo.jsonl, via `banco`) + staging de outros agentes (staging_externo.jsonl, se existir)."""
    from dedupe import Index
    ix = Index()
    for l in jl(os.path.join(C, "state", "legacy_full.jsonl")): ix.add("legado:" + str(l.get("id")), l.get("prompt") or "", l.get("options") or [])
    for nome in ("banco_vivo.jsonl", "staging_externo.jsonl"):
        for l in jl(os.path.join(ST, nome)): ix.add("banco:" + l["id"], l["prompt"], l.get("options") or [])
    return ix


def preparar(fila, tam):
    import canonica
    rows = canonica.carregar(); filhos = {q.get("reparo_de") for q in rows.values()}
    if fila == "A": pool = [q for q in rows.values() if q["estado"] == "revisao_especializada_pendente" and q["id"] not in filhos and q.get("enunciado")]
    elif fila == "C":  # lote-0022 (tópicos vazios + ética empresarial): pendentes/publicáveis ainda sem revisão por agentes
        pool = [q for q in rows.values() if q.get("_lote") == "lote-0022" and q["estado"] in ("revisao_especializada_pendente", "publicavel") and q["id"] not in filhos and q.get("enunciado")]
    else:
        ids = {i for b in json.load(open(os.path.join(C, "state", "qualidade_bloqueios.json"), encoding="utf-8"))["bloqueios"] for i in b["ids"]}
        pool = [rows[i] for i in sorted(ids) if i in rows and rows[i].get("enunciado")]
    por = collections.defaultdict(list)
    for q in sorted(pool, key=lambda q: q["id"]): por[q["materia"]].append(q)
    n = 0
    for mat, qs in sorted(por.items()):
        for k in range(0, len(qs), tam):
            nome = f"{fila}-{mat}-{k // tam + 1:02d}"
            wjl(os.path.join(ST, "fila", nome + ".jsonl"), [{
                "id": q["id"], "materia": mat, "topico": q.get("topico"), "dificuldade": q.get("dificuldade"), "origem": q.get("origem"),
                "enunciado": q["enunciado"], "alternativas": q["alternativas"], "gabarito": int(q["gabarito"]), "explicacao": q.get("explicacao"),
                "referencias": q.get("referencias"), "data_referencia": q.get("data_referencia"), "expira_em": q.get("expira_em"), "categorias": q.get("categorias"),
                "parecer_anterior": {k: (q.get("revisao") or {}).get(k) for k in ("parecer", "distratores", "fonte_nota", "fonte_verificada", "motivos")}} for q in qs[k:k + tam]])
            n += 1
    print(f"fila {fila}: {len(pool)} questões em {n} blocos ->", os.path.relpath(os.path.join(ST, "fila")))


def _fila_idx():
    return {r["id"]: r for p in glob.glob(os.path.join(ST, "fila", "*.jsonl")) for r in jl(p)}


def r2in():
    q = _fila_idx(); r1 = lido("r1"); r2 = lido("r2"); por = collections.defaultdict(list)
    for i, r in r1.items():
        if r.get("classificacao") in APROV and i in q and i not in r2:  # só o que ainda não tem R2
            t = texto_final(q[i], r)
            por[q[i]["materia"]].append({"id": i, "materia": q[i]["materia"], "enunciado": t["enunciado"], "alternativas": t["alternativas"]})
    for mat, xs in por.items():
        for k in range(0, len(xs), 30): wjl(os.path.join(ST, "r2_in", f"w{len(glob.glob(os.path.join(ST, 'r2_in', '*.jsonl'))) // 20 + 2}-{mat}-{k // 30 + 1:02d}.jsonl"), xs[k:k + 30])
    print("R2 (cego):", sum(map(len, por.values())), "questões,", len(por), "matérias")


def r3in():
    q = _fila_idx(); r1, r2, r3 = lido("r1"), lido("r2"), lido("r3"); norm = normativas(); xs = []
    for i, r in r1.items():
        if i in q and i not in r3 and r.get("classificacao") in APROV and i in r2:
            cl, mot, pr = classificar(q[i], r, r2[i], None, q[i]["materia"] in norm)
            if pr:
                t = texto_final(q[i], r); xs.append({"id": i, "materia": q[i]["materia"], "enunciado": t["enunciado"], "alternativas": t["alternativas"]})
    wjl(os.path.join(ST, "r3_in", "r3.jsonl"), xs); print("R3:", len(xs))


import padrao_editorial, qualidade_conteudo  # noqa: E402  (pipeline/)


def normativas():
    import qc
    return set(qc.ESPECIALISTA)


def consolidar(reg=REG):
    q = _fila_idx(); r1, r2, r3 = lido("r1"), lido("r2"), lido("r3"); norm = normativas(); ix = indice_banco(); out, aprov = [], []
    for i in sorted(q):
        if i not in r1: continue
        t = texto_final(q[i], r1[i]); dup = None
        if r1[i].get("classificacao") in APROV:
            d = ix.query(t["enunciado"], t["alternativas"])
            if d[0]: dup = f"{d[0]}:{d[2]}:{d[1]:.2f}"
        cl, mot, _ = classificar(q[i], r1[i], r2.get(i), r3.get(i), q[i]["materia"] in norm, dup)
        corrigida = t != texto_final(q[i], None)
        flags = []
        if cl in APROV:  # padrão editorial (normalização determinística) + detectores de conteúdo (flags 'alta' bloqueiam)
            t = {**t, **{k: v for k, v in padrao_editorial.normalizar_q({**t, "idioma": "pt-BR"}).items() if k in ("enunciado", "alternativas", "explicacao")}}
            flags = [f for f in qualidade_conteudo.avaliar(t) if f["severidade"] == "alta"]
            if flags: cl, mot = "revisao_humana", ["flag_conteudo_alta:" + ",".join(sorted({f["tipo"] for f in flags}))]
        if cl == "aprovada" and corrigida: cl = "corrigida_aprovada"
        if cl == "corrigida_aprovada" and not corrigida: cl = "aprovada"
        if cl in APROV: ix.add(i, t["enunciado"], t["alternativas"])
        rev = [{"papel": "r1_especialista", "agente": r1[i].get("agente"), "classificacao": r1[i].get("classificacao"), "parecer": r1[i].get("parecer")}]
        for papel, r in (("r2_independente_cego", r2.get(i)), ("r3_desempate", r3.get(i))):
            if r: rev.append({"papel": papel, "agente": r.get("agente"), "resposta": r.get("resposta"), "ambigua": r.get("ambigua"), "parecer": r.get("parecer")})
        out.append({"id": i, "materia": q[i]["materia"], "topico": q[i].get("topico"), "classificacao": cl, "motivos": mot, "revisor_tipo": REVISOR_TIPO,
                    "revisores": rev, "fontes_verificadas": r1[i].get("fontes_verificadas") or [], "vigencia": r1[i].get("vigencia"), "dificuldade_final": t["dificuldade"],
                    "gabarito_final": t["gabarito"], "texto_sha256": hashlib.sha256(json.dumps(t, ensure_ascii=False, sort_keys=True).encode()).hexdigest()[:16],
                    "data": HOJE, "corrigida": corrigida})
        if cl in APROV: aprov.append({**t, "materia": q[i]["materia"], "topico": q[i].get("topico"), "origem": q[i].get("origem"), "classificacao": cl,
                                      "categorias": q[i].get("categorias"), "referencias": q[i].get("referencias"), "data_referencia": q[i].get("data_referencia"), "expira_em": q[i].get("expira_em")})
    wjl(reg, out); wjl(os.path.join(ST, "aprovadas.jsonl"), aprov)
    print(collections.Counter(r["classificacao"] for r in out)); return out


def status():
    q = _fila_idx(); print("fila:", len(q), "R1:", len(lido("r1")), "R2:", len(lido("r2")), "R3:", len(lido("r3")))
    if os.path.exists(REG):
        reg = jl(REG); print(collections.Counter(r["classificacao"] for r in reg))


if __name__ == "__main__":
    a = sys.argv[1:]; cmd = a[0] if a else "status"
    tam = int(a[a.index("--tam") + 1]) if "--tam" in a else 20
    if cmd == "preparar": preparar(a[1] if len(a) > 1 and a[1] in ("A", "B", "C") else "A", tam)
    elif cmd == "r2in": r2in()
    elif cmd == "r3in": r3in()
    elif cmd == "consolidar": consolidar()
    else: status()
