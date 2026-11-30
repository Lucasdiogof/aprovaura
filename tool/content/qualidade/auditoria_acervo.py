#!/usr/bin/env python3
"""Auditoria de QUALIDADE DE CONTEÚDO do acervo de produção (+ staging). Só leitura em produção; zero custo externo.
  python auditoria_acervo.py det       detectores determinísticos em todo o acervo + distribuição de gabaritos -> state/qualidade_acervo/{flags_det.jsonl,dist.json,staging.json}
  python auditoria_acervo.py pool      monta o pool de resolução CEGA (priorizado + amostra estratificada) -> state/qualidade_acervo/cego/*.jsonl (sem gabarito) e chave.json
  python auditoria_acervo.py merge     lê state/qualidade_acervo/cego_resp/*.jsonl, compara com o gabarito e gera flags de gabarito/ambiguidade/desatualização
  python auditoria_acervo.py relatorio gera docs/content/AUDITORIA_QUALIDADE_ACERVO.md, fila priorizada e SQL de carga (state/qualidade_acervo/flags.sql)
O banco NÃO é alterado por este script; a carga das flags é um SQL separado (tabela question_quality_flags). `questions` nunca é alterada."""
import collections, glob, json, math, os, random, re, sys
D = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(D, ".."))
sys.path.insert(0, os.path.join(C, "pipeline")); sys.path.insert(0, os.path.join(C, "lib"))
import qualidade_conteudo as Q, embaralhar as E
ST = os.path.join(C, "state", "qualidade_acervo"); DOCS = os.path.abspath(os.path.join(C, "..", "..", "docs", "content"))
SEMENTE = 20261219; FRACAO_AMOSTRA = 0.10; MIN_AMOSTRA = 8; POR_ARQUIVO = 75
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
wj = lambda p, o: (os.makedirs(os.path.dirname(p), exist_ok=True), json.dump(o, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1))
SEV = {"alta": 0, "media": 1, "baixa": 2}


def prod():
    return [dict(id=r["id"], materia=r["materia"], lote=r["batch_id"] or "(legado)", q=dict(enunciado=r["prompt"], alternativas=r["options"], gabarito=r["correct_index"],
                 explicacao=r["explanation"], materia=r["materia"]), topico=r["topico"]) for r in jl(os.path.join(ST, "prod.jsonl"))]


def chi2(cont):
    n = sum(cont.values()); e = n / 4
    return sum((cont.get(i, 0) - e) ** 2 / e for i in range(4)) if n else 0.0


def dist(rows, chave):
    g = collections.defaultdict(collections.Counter)
    for r in rows: g[chave(r)][r["q"]["gabarito"]] += 1
    out = []
    for k, c in g.items():
        n = sum(c.values()); x = chi2(c)
        out.append(dict(grupo=k, n=n, A=c[0], B=c[1], C=c[2], D=c[3], chi2=round(x, 2), alerta=("p<0,001" if x > 16.27 else "p<0,01" if x > 11.34 else "") if n >= 40 else "n<40 (ruído)"))
    return sorted(out, key=lambda d: -d["chi2"])


def conformidade_embaralhamento():
    """Staging: o índice exportado bate com a posição determinística do embaralhar.permutacao (hash do id-raiz)? Mede se o lote foi embaralhado pelo método oficial."""
    import hashlib
    por = collections.defaultdict(lambda: [0, 0])
    for p in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
        lote = p.split(os.sep)[-3]
        for q in jl(p):
            if not q.get("enunciado") or q.get("estado") in ("rejeitada", "desatualizada") or len(q.get("alternativas", [])) != 4: continue
            if E.dependente_de_posicao(q["alternativas"]): continue
            rng = __import__("random").Random(int(hashlib.sha256(f"{E.SAL}|{E.raiz_id(q['id'])}|4".encode()).hexdigest(), 16)); t = rng.randrange(4)
            e = E.aplicar(dict(q))["gabarito"]  # visão exportada
            por[lote][0] += 1; por[lote][1] += (e == t)
    return {k: dict(n=v[0], conforme=v[1], pct=round(100 * v[1] / v[0], 1)) for k, v in sorted(por.items())}


def cmd_det():
    rows = prod(); flags = []
    for r in rows:
        for f in Q.avaliar(r["q"]): flags.append(dict(question_id=r["id"], materia=r["materia"], lote=r["lote"], origem="prod", **f))
    with open(os.path.join(ST, "flags_det.jsonl"), "w", encoding="utf-8") as f:
        for x in flags: f.write(json.dumps(x, ensure_ascii=False) + "\n")
    wj(os.path.join(ST, "dist.json"), dict(global_=dist(rows, lambda r: "acervo"), materia=dist(rows, lambda r: r["materia"]), lote=dist(rows, lambda r: r["lote"]),
                                             topico=[d for d in dist(rows, lambda r: r["materia"] + "/" + r["topico"]) if d["alerta"] in ("p<0,01", "p<0,001")][:40]))
    # staging (novas ainda não promovidas ou já promovidas): mesmos detectores no estado dos lotes
    st = collections.Counter(); tot = 0; ex = []
    for p in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
        for q in jl(p):
            if not q.get("enunciado") or q.get("estado") in ("rejeitada", "desatualizada") or len(q.get("alternativas", [])) != 4: continue
            tot += 1
            for f in Q.avaliar(dict(enunciado=q["enunciado"], alternativas=q["alternativas"], gabarito=q["gabarito"], explicacao=q.get("explicacao", ""), materia=q.get("materia"))):
                if f["severidade"] != "baixa": st[(f["tipo"], f["severidade"])] += 1; ex.append(dict(id=q["id"], lote=p.split(os.sep)[-3], **f)) if len(ex) < 60 else None
    wj(os.path.join(ST, "staging.json"), dict(total=tot, contagens={f"{k[0]}|{k[1]}": v for k, v in st.items()}, exemplos=ex, conformidade_embaralhamento=conformidade_embaralhamento()))
    c = collections.Counter((f["tipo"], f["severidade"]) for f in flags)
    print("prod:", len(rows), "flags:", len(flags), "questões com flag:", len({f["question_id"] for f in flags})); [print(" ", k, v) for k, v in sorted(c.items())]
    print("staging:", tot, dict(st))


def _txt(r):
    q = r["q"]; return "\n".join([q["enunciado"].strip()] + [f"{Q.LETRAS[i]}) {a}" for i, a in enumerate(q["alternativas"])])


def cmd_pool():
    rows = prod(); rng = random.Random(SEMENTE); flags = jl(os.path.join(ST, "flags_det.jsonl")); por_q = collections.defaultdict(list)
    for f in flags: por_q[f["question_id"]].append(f)
    # prioridade: qualquer flag que não seja só 'explicacao_superficial'/'pista_de_formato' baixa + matérias normativas/contábeis/exatas de concurso (ver NUCLEO)
    prio = {i for i, fs in por_q.items() if any(f["tipo"] not in ("explicacao_superficial", "pista_de_formato") for f in fs)}
    por_mat = collections.defaultdict(list)
    for r in rows: por_mat[r["materia"]].append(r)
    amostra = set()
    for m, rs in por_mat.items():
        n = min(len(rs), max(MIN_AMOSTRA, math.ceil(len(rs) * FRACAO_AMOSTRA)))
        amostra |= {r["id"] for r in rng.sample(rs, n)}
    escolhidas = [r for r in rows if r["id"] in prio or r["id"] in amostra]
    escolhidas.sort(key=lambda r: (r["materia"], r["id"])); chave = {}; arqs = []
    for i in range(0, len(escolhidas), POR_ARQUIVO):
        bloco = escolhidas[i:i + POR_ARQUIVO]; k = i // POR_ARQUIVO + 1; linhas = []
        for j, r in enumerate(bloco):
            n = f"{k:02d}-{j + 1:03d}"; chave[n] = dict(id=r["id"], materia=r["materia"], gabarito=r["q"]["gabarito"], prioridade=r["id"] in prio, amostra=r["id"] in amostra)
            linhas.append(dict(n=n, materia=r["materia"], questao=_txt(r)))
        p = os.path.join(ST, "cego", f"cego_{k:02d}.jsonl"); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "w", encoding="utf-8").write("\n".join(json.dumps(l, ensure_ascii=False) for l in linhas) + "\n"); arqs.append(p)
    wj(os.path.join(ST, "chave.json"), chave)
    print("prioridade:", len(prio), "amostra:", len(amostra), "união:", len(escolhidas), "arquivos:", len(arqs))


def cmd_merge():
    chave = json.load(open(os.path.join(ST, "chave.json"), encoding="utf-8")); resp = {}
    for p in sorted(glob.glob(os.path.join(ST, "cego_resp", "*.jsonl"))):
        for r in jl(p): resp[r["n"]] = r
    out = []; flags = []; vm = os.path.join(ST, "verificacao_manual.json")
    falsos = json.load(open(vm, encoding="utf-8")) if os.path.exists(vm) else {}  # discordâncias que a conferência independente (enumeração/cálculo) refutou
    for n, r in resp.items():
        k = chave.get(n)
        if not k: continue
        ab = Q.LETRAS.index(r["resp"]) if r.get("resp") in list(Q.LETRAS) else None
        if n in falsos: r = dict(r, resp=Q.LETRAS[k["gabarito"]], nota="falso positivo do resolutor: " + falsos[n])
        out.append(dict(n=n, **k, resp=ab if n not in falsos else k["gabarito"], conf=r.get("conf"), defeito=r.get("defeito", "nenhum"), nota=r.get("nota", "")))
        if ab is not None and ab != k["gabarito"] and n not in falsos:
            sev = "alta" if r.get("conf") == "alta" and r.get("defeito", "nenhum") == "nenhum" else "media"
            flags.append(dict(question_id=k["id"], materia=k["materia"], tipo="gabarito_suspeito", severidade=sev, opcao_sugerida=ab,
                              evidencia=f"resolução cega indicou {Q.LETRAS[ab]} (conf. {r.get('conf')}); gabarito {Q.LETRAS[k['gabarito']]}. {r.get('nota', '')}"[:400]))
        d = r.get("defeito", "nenhum")
        if d in ("duas_corretas", "nenhuma_correta"):
            flags.append(dict(question_id=k["id"], materia=k["materia"], tipo="ambiguidade_possivel", severidade="media" if r.get("conf") != "baixa" else "baixa", evidencia=f"{d}: {r.get('nota', '')}"[:400]))
        elif d == "enunciado_incompleto":
            flags.append(dict(question_id=k["id"], materia=k["materia"], tipo="enunciado_truncado", severidade="media", evidencia=f"revisor cego: {r.get('nota', '')}"[:400]))
        elif d == "desatualizada":
            flags.append(dict(question_id=k["id"], materia=k["materia"], tipo="desatualizada", severidade="media", evidencia=f"revisor cego: {r.get('nota', '')}"[:400]))
        elif d == "erro_factual_alternativa":
            flags.append(dict(question_id=k["id"], materia=k["materia"], tipo="ambiguidade_possivel", severidade="baixa", evidencia=f"alternativa com erro factual/inconsistência: {r.get('nota', '')}"[:400]))
    wj(os.path.join(ST, "cego_resultado.json"), out)
    with open(os.path.join(ST, "flags_cego.jsonl"), "w", encoding="utf-8") as f:
        for x in flags: f.write(json.dumps(x, ensure_ascii=False) + "\n")
    print("respostas:", len(resp), "de", len(chave), "| flags cegas:", len(flags))


def wilson(k, n, z=1.96):
    if not n: return (0.0, 0.0)
    p = k / n; d = 1 + z * z / n; c = p + z * z / (2 * n); a = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return (max(0, (c - a) / d), min(1, (c + a) / d))


def estatistica_cega():
    """Taxa de discordância na AMOSTRA aleatória (não na priorizada) por matéria, com IC de Wilson 95%. Discordância != erro: é a fila para decisão humana."""
    res = json.load(open(os.path.join(ST, "cego_resultado.json"), encoding="utf-8")); por = collections.defaultdict(lambda: [0, 0, 0, 0]); tot = [0, 0, 0, 0]
    for r in res:
        if not r["amostra"] or r["resp"] is None: continue
        for a in (por[r["materia"]], tot):
            a[0] += 1; a[1] += r["resp"] != r["gabarito"]; a[2] += r["defeito"] in ("duas_corretas", "nenhuma_correta"); a[3] += r["defeito"] in ("desatualizada", "enunciado_incompleto", "erro_factual_alternativa")
    return por, tot


def fila(flags):
    """Fila priorizada: gabarito_suspeito (alta) > explicacao_contradiz > ambiguidade/desatualizada/truncada/imagem > resto."""
    peso = {"gabarito_suspeito": 0, "explicacao_contradiz_gabarito": 1, "alternativas_repetidas": 1, "dependente_de_imagem": 2, "placeholder": 2, "ambiguidade_possivel": 3,
            "desatualizada": 3, "enunciado_truncado": 3, "dependente_de_texto": 3, "alternativas_quase_repetidas": 4, "todas_as_anteriores": 4, "explicacao_superficial": 6, "pista_de_formato": 7}
    return sorted(flags, key=lambda f: (SEV[f["severidade"]], peso.get(f["tipo"], 9), f["materia"], f["question_id"]))


def sql_literal(s): return "'" + str(s).replace("'", "''") + "'"


def cmd_relatorio():
    flags = jl(os.path.join(ST, "flags_det.jsonl")); cego = os.path.join(ST, "flags_cego.jsonl")
    if os.path.exists(cego): flags += [dict(origem="cego", lote="", **f) for f in jl(cego)]
    # deduplica por (questão, tipo) mantendo a pior severidade (a tabela tem unique(question_id, tipo))
    mel = {}
    for f in flags:
        k = (f["question_id"], f["tipo"])
        if k not in mel or SEV[f["severidade"]] < SEV[mel[k]["severidade"]] or (f["severidade"] == mel[k]["severidade"] and f.get("opcao_sugerida") is not None and mel[k].get("opcao_sugerida") is None): mel[k] = f
    flags = fila(list(mel.values()))
    # quarentena: SÓ comprovadamente quebrada (duas alternativas idênticas)
    for f in flags: f["estado"] = "quarentena" if f["tipo"] == "alternativas_repetidas" or (f["tipo"] in ("enunciado_truncado", "dependente_de_texto") and ("ausente" in f["evidencia"] or "mesmo texto" in f["evidencia"].lower())) else "aberta"
    os.makedirs(ST, exist_ok=True)
    with open(os.path.join(C, "qualidade", "fila_prioritaria.jsonl"), "w", encoding="utf-8") as fh:
        for f in flags:
            if f["severidade"] != "baixa" or f["tipo"] in ("gabarito_suspeito", "ambiguidade_possivel"): fh.write(json.dumps({k: f.get(k) for k in ("question_id", "materia", "tipo", "severidade", "opcao_sugerida", "estado", "evidencia")}, ensure_ascii=False) + "\n")
    linhas = []
    for i in range(0, len(flags), 500):
        vals = ",\n".join(f"({sql_literal(f['question_id'])}::uuid,{sql_literal(f['tipo'])},{sql_literal(f['severidade'])},{sql_literal(f['evidencia'])},{sql_literal(f['estado'])},"
                          f"{'null' if f.get('opcao_sugerida') is None else int(f['opcao_sugerida'])},{sql_literal(f.get('origem', 'det'))})" for f in flags[i:i + 500])
        linhas.append("insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado, opcao_sugerida, detector)\nselect v.question_id, v.tipo, v.severidade, v.evidencia, v.estado, v.opcao_sugerida::smallint, v.detector from (values\n" + vals + "\n) v(question_id, tipo, severidade, evidencia, estado, opcao_sugerida, detector)\n"
                      "where exists (select 1 from questions q where q.id = v.question_id)\non conflict (question_id, tipo) do nothing;")
    open(os.path.join(ST, "flags.sql"), "w", encoding="utf-8").write("\n".join(linhas) + "\n")
    cont = collections.Counter((f["tipo"], f["severidade"]) for f in flags); mat = collections.defaultdict(collections.Counter)
    for f in flags: mat[f["materia"]][f["severidade"]] += 1
    d = json.load(open(os.path.join(ST, "dist.json"), encoding="utf-8")); stg = json.load(open(os.path.join(ST, "staging.json"), encoding="utf-8"))
    L = ["# Auditoria de qualidade de CONTEÚDO do acervo (30/11/2026)", "",
         "Frente do dono: defeitos de **conteúdo** (não de formatação) nas 9.259 questões de produção e nas do staging. Leitura apenas em produção; `questions` **não foi alterada**.",
         "Custo externo: **zero** (detectores determinísticos locais + resolução cega por agentes da própria sessão). Detectores: `tool/content/pipeline/qualidade_conteudo.py` (versão " + Q.VERSAO + ").", "",
         "## 1. Flags por tipo e severidade (produção)", "", "| tipo | alta | média | baixa | total |", "|---|---:|---:|---:|---:|"]
    tipos = sorted({t for t, _ in cont}, key=lambda t: -sum(v for (a, _), v in cont.items() if a == t))
    for t in tipos: L.append(f"| {t} | {cont[(t, 'alta')]} | {cont[(t, 'media')]} | {cont[(t, 'baixa')]} | {sum(cont[(t, s)] for s in SEV)} |")
    L += ["", f"Total: **{len(flags)}** flags em **{len({f['question_id'] for f in flags})}** questões (de 9.259). Estado inicial: `aberta`; `quarentena` apenas para alternativas idênticas ({sum(1 for f in flags if f['estado'] == 'quarentena')}).", "",
          "## 2. Flags por matéria (média+alta; baixa entre parênteses)", "", "| matéria | alta | média | baixa |", "|---|---:|---:|---:|"]
    for m, c in sorted(mat.items(), key=lambda kv: -(kv[1]["alta"] * 100 + kv[1]["media"])): L.append(f"| {m} | {c['alta']} | {c['media']} | {c['baixa']} |")
    if os.path.exists(os.path.join(ST, "cego_resultado.json")):
        por, tot = estatistica_cega(); lo, hi = wilson(tot[1], tot[0])
        L += ["", "## 3. Resolução cega (amostra aleatória estratificada, ~10% por matéria, mínimo 8)", "",
              f"Amostra: **{tot[0]}** questões; discordância gabarito x resolução cega: **{tot[1]}** ({100 * tot[1] / max(tot[0], 1):.1f}%, IC95% {100 * lo:.1f}–{100 * hi:.1f}%). Duas-corretas/nenhuma-correta: {tot[2]}; desatualizada/incompleta/erro factual: {tot[3]}.",
              "Discordância não é erro comprovado: é a fila para decisão humana. Resolutor e autor são da mesma família de modelo (erros correlacionados: a taxa é limite INFERIOR do erro real).", "",
              "| matéria | n | discordâncias | taxa | IC95% | ambíguas | outros defeitos |", "|---|---:|---:|---:|---|---:|---:|"]
        for m, a in sorted(por.items(), key=lambda kv: -kv[1][1] / max(kv[1][0], 1)):
            l2, h2 = wilson(a[1], a[0]); L.append(f"| {m} | {a[0]} | {a[1]} | {100 * a[1] / a[0]:.0f}% | {100 * l2:.0f}–{100 * h2:.0f}% | {a[2]} | {a[3]} |")
    L += ["", "## 4. Distribuição das letras do gabarito (produção)", "", "| grupo | n | A | B | C | D | χ² (gl=3) | alerta |", "|---|---:|---:|---:|---:|---:|---:|---|"]
    g = d["global_"][0]; L.append(f"| **acervo** | {g['n']} | {g['A']} | {g['B']} | {g['C']} | {g['D']} | {g['chi2']} | {g['alerta']} |")
    for k in ("lote", "materia"):
        for x in d[k][:6]: L.append(f"| {k}: {x['grupo']} | {x['n']} | {x['A']} | {x['B']} | {x['C']} | {x['D']} | {x['chi2']} | {x['alerta']} |")
    L += ["", "Limiares: χ²>11,34 (p<0,01) e >16,27 (p<0,001), só com n≥40. Em ~60 matérias e ~22 lotes, 1–2 alertas p<0,01 são esperados por acaso; o que importa é o acervo todo e os desvios p<0,001.",
          "", "### Conformidade com o embaralhamento determinístico (staging)", "", "Os UUIDs de produção não preservam o id-raiz do pipeline, então a conformidade só é verificável no staging: % de questões cuja letra exportada coincide com a posição do `embaralhar.permutacao`.", "",
          "| lote | n | conforme | % |", "|---|---:|---:|---:|"]
    for k, v in stg["conformidade_embaralhamento"].items(): L.append(f"| {k} | {v['n']} | {v['conforme']} | {v['pct']} |")
    L += ["", "## 5. Staging (novas questões)", "", f"{stg['total']} questões não rejeitadas/desatualizadas verificadas; flags média+alta: " + (", ".join(f"{k}={v}" for k, v in stg["contagens"].items()) or "nenhuma") + ".",
          "", "## 6. Fila e carga", "", "- Fila priorizada (média+alta e todos os `gabarito_suspeito`/`ambiguidade_possivel`): `tool/content/qualidade/fila_prioritaria.jsonl`.",
          "- Carga em produção: tabela `question_quality_flags` (RLS fechada a anon/authenticated; só service_role/admin). Migration `20261219000100_question_quality_flags.sql`.",
          "- Decisão humana por item: `estado` = aberta → em_analise → confirmada/descartada/corrigida; correção de gabarito/texto NÃO é feita por esta frente.",
          "- Os detectores agora rodam na geração (`qc.conteudo`), e as instruções dos agentes especialistas os citam (`tool/content/agents/gen_agents.py`)."]
    open(os.path.join(DOCS, "AUDITORIA_QUALIDADE_ACERVO.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
    print("flags únicas:", len(flags), "sql:", os.path.join(ST, "flags.sql"))


if __name__ == "__main__":
    {"det": cmd_det, "pool": cmd_pool, "merge": cmd_merge, "relatorio": cmd_relatorio}[sys.argv[1]]()
