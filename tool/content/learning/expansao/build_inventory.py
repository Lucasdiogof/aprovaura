"""Inventario editorial de Teoria e Trilhas do AprovAura.

Uso: python build_inventory.py [--offline]
  sem --offline: consulta o banco (SELECT, readonly) e regrava questoes_por_no.json.
  --offline: usa questoes_por_no.json (cache) e nao conecta ao banco.
Gera em docs/learning/expansao: INVENTARIO_MATERIAS/TOPICOS/FICHAS/TRILHAS .csv, INVENTARIO_MATERIAS.md,
INVENTARIO_TRILHAS.md e RESUMO.md. Nao escreve em nenhum outro lugar.
"""
import csv, difflib, glob, json, os, re, sys, datetime
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)  # tool/content/learning
ROOT = os.path.abspath(os.path.join(L, "..", "..", ".."))
DOCS = os.path.join(ROOT, "docs", "learning", "expansao")
CACHE = os.path.join(HERE, "questoes_por_no.json")
MIN_Q_ESTUDAVEL = 10  # no-agrupador com >= N questoes proprias conta como estudavel

AREAS = {
    "Exatas": "matematica matematica_financeira estatistica raciocinio_logico",
    "Naturezas": "fisica quimica biologia",
    "Humanas": "historia geografia filosofia sociologia atualidades politica_comparada psicologia",
    "Linguagens": "portugues literatura redacao redacao_oficial ingles espanhol artes educacao_fisica",
    "Direito": "dir_administrativo dir_ambiental dir_civil dir_constitucional dir_consumidor dir_eleitoral "
               "dir_empresarial dir_financeiro dir_internacional_publico dir_militar dir_penal dir_previdenciario "
               "dir_proc_civil dir_proc_penal dir_proc_trabalho dir_trabalho dir_tributario direitos_humanos "
               "criminologia licitacoes_contratos",
    "Administracao/Contabilidade/Economia": "adm_geral adm_materiais adm_publica afo arquivologia auditoria "
               "conhecimentos_bancarios contabilidade_custos contabilidade_geral contabilidade_publica economia "
               "educacao_financeira etica_empresarial etica_servico_publico gestao_pessoas gestao_processos_qualidade "
               "gestao_projetos governanca_controle logistica marketing politicas_publicas",
    "TI": "arquitetura_computadores banco_dados ciencia_dados_ia computacao_nuvem engenharia_software governanca_ti "
          "informatica logica_programacao redes seguranca_informacao sistemas_operacionais",
    "Educacao": "didatica pedagogia psicologia_educacao gestao_escolar legislacao_educacional educacao_inclusiva",
    "Saude": "saude_publica_sus",
    "Seguranca/Outros": "legislacao_especifica",
}
AREA_OF = {s: a for a, v in AREAS.items() for s in v.split()}
CAT_NOME = {"enem": "ENEM", "vestibular": "Vestibulares", "concurso": "Concursos"}


def jload(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def write_csv(name, header, rows):
    with open(os.path.join(DOCS, name), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


def fetch_db():
    sys.path.insert(0, os.path.join(L, "..", "frente5"))
    import db  # connect(readonly=True); credenciais nunca impressas
    c = db.connect(readonly=True)
    nodes = c.execute("select id::text, subject from catalog_nodes").fetchall()
    serv = dict(c.execute("select catalog_node_id::text, count(*) from servable_questions group by 1").fetchall())
    tot = dict(c.execute("select catalog_node_id::text, count(*) from questions group by 1").fetchall())
    apo = dict(c.execute("select q.catalog_node_id::text, count(*) from questions q join question_provenance p "
                         "on p.question_id=q.id where p.review_state='aposentada' group by 1").fetchall())
    cats = defaultdict(list)
    for nid, cat in c.execute("select catalog_node_id::text, category from catalog_node_categories order by 1,2"):
        cats[nid].append(cat)
    c.close()
    per_node = {n: {"servivel": serv.get(n, 0), "total": tot.get(n, 0), "aposentada": apo.get(n, 0)} for n, _ in nodes}
    sub = {n: s for n, s in nodes}
    per_subject = defaultdict(lambda: {"servivel": 0, "total": 0, "aposentada": 0})
    for n, v in per_node.items():
        for k in v:
            per_subject[sub[n]][k] += v[k]
    out = {"gerado_em": datetime.date.today().isoformat(),
           "nota": "contagens agregadas por no/materia; sem dados de usuarios; ocultas = total - servivel",
           "sem_no": {"servivel": serv.get(None, 0), "total": tot.get(None, 0)},
           "totais": {"servivel": sum(serv.values()), "total": sum(tot.values())},
           "por_no": per_node, "por_materia": per_subject, "categorias_por_no": cats}
    with open(CACHE, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    return out


def parse_retencao():
    """source_id -> (estado, razoes) a partir de FICHAS_RETENCAO.md (190 nao-finais)."""
    d = {}
    p = os.path.join(ROOT, "docs", "learning", "FICHAS_RETENCAO.md")
    for ln in open(p, encoding="utf-8"):
        m = re.match(r"\|\s*(\w+)\s*\|\s*(\w+)\s*\|\s*`([^`]+)`\s*\|(.*)\|(.*)\|\s*$", ln)
        if m:
            d[m.group(3)] = (m.group(1), m.group(5).strip())
    return d


def main():
    offline = "--offline" in sys.argv
    os.makedirs(DOCS, exist_ok=True)
    qd = jload(CACHE) if offline else fetch_db()
    qn = qd["por_no"]

    nodes = jload(os.path.join(L, "out", "catalog_nodes_cache.json"))
    seed = jload(os.path.join(L, "out", "theory_seed.json"))
    final = {x["source_id"] for x in jload(os.path.join(L, "out", "theory_seed_final.json"))}
    retidas_ref = {a for a, _ in jload(os.path.join(L, "out", "retidas_referencias.json"))}
    tracks = jload(os.path.join(L, "trails", "out", "tracks_seed.json"))["tracks"]
    ret = parse_retencao()
    refs_rev, ia_rev = {}, {}
    for f in glob.glob(os.path.join(L, "review", "refs_out_*.json")):
        for x in jload(f):
            refs_rev[x["source_id"]] = x
    for f in glob.glob(os.path.join(L, "review", "out_*.json")):
        for x in jload(f):
            ia_rev[x["source_id"]] = x

    # ---------------- nos ----------------
    N = {n["id"]: n for n in nodes}
    kids = defaultdict(list)
    for n in nodes:
        if n["parent_id"]:
            kids[n["parent_id"]].append(n["id"])
    subjects = sorted({n["subject"] for n in nodes})
    assert len(nodes) == 998 and len(N) == 998, "998 nos"
    assert len(subjects) == 82, "82 materias"
    assert all(s in AREA_OF for s in subjects), [s for s in subjects if s not in AREA_OF]
    assert set(qn) == set(N), "questoes_por_no deve cobrir exatamente os nos do catalogo"

    def path(i):
        p = []
        while i:
            p.append(N[i]["title"]); i = N[i]["parent_id"]
        return " > ".join(reversed(p))

    def subtree(i):
        r = [i]
        for k in kids[i]:
            r += subtree(k)
        return r
    qsub = {i: sum(qn[j]["servivel"] for j in subtree(i)) for i in N}

    # ---------------- fichas ----------------
    assert len(seed) == 260 and len({x["source_id"] for x in seed}) == 260
    S = {x["source_id"]: x for x in seed}
    assert final <= set(S)

    def estado(x):
        sid = x["source_id"]
        if sid in final: return "publicavel_seed_final"
        if sid in retidas_ref: return "retida_referencias"
        if x["publishability"] == "elegivel_publicar": return "retida_ia"
        return {"revisao_humana_pendente": "revisao_humana", "rascunho": "rascunho"}[x["publishability"]]
    for x in seed:
        x["_estado"] = estado(x)
    ECOL = ["publicavel_seed_final", "revisao_humana", "rascunho", "retida"]
    def egrp(e): return "retida" if e.startswith("retida") else e
    cnt = Counter(egrp(x["_estado"]) for x in seed)
    assert sum(cnt.values()) == 260 and cnt["publicavel_seed_final"] == 70, cnt
    assert cnt["retida"] == 7 and cnt["revisao_humana"] == 89 and cnt["rascunho"] == 94, cnt

    by_node = defaultdict(list)
    for x in seed:
        if x["catalog_node_id"]:
            assert x["catalog_node_id"] in N, "ficha aponta no inexistente"
            by_node[x["catalog_node_id"]].append(x)

    # duplicidade: mesma (no, tipo) -> a de melhor estado fica; as outras = merge/descartar
    rank = {"publicavel_seed_final": 0, "retida_ia": 1, "retida_referencias": 2, "revisao_humana": 3, "rascunho": 4}
    merge = {}
    for nid, fs in by_node.items():
        for kind in {f["kind"] for f in fs}:
            g = sorted([f for f in fs if f["kind"] == kind], key=lambda f: (rank[f["_estado"]], f["source_id"]))
            for o in g[1:]:
                sim = difflib.SequenceMatcher(None, g[0]["title"].lower(), o["title"].lower()).ratio()
                if o["_estado"] != "publicavel_seed_final":  # nunca mexer em ficha do seed final
                    merge[o["source_id"]] = (g[0]["source_id"], sim)

    def reasons(x):
        return x.get("publishability_reasons") or []

    def caminho(x):
        sid, e, rs = x["source_id"], x["_estado"], reasons(x)
        c = []
        if e == "publicavel_seed_final": return ["pronta p/ revisao humana"], "R0"
        if not x["catalog_node_id"]: c.append("mapear no")
        if sid in merge:
            o, sim = merge[sid]
            c.append(f"descartar por duplicidade (titulo {sim:.0%} igual a {o}, mesmo no e tipo)" if sim >= .85
                     else f"merge com ficha {o} (mesmo no e tipo, titulo distinto)")
        if e == "retida_ia": c.append("aplicar ajustes IA (reescrever trecho juridico e re-revisar)")
        if e == "retida_referencias" or "sem_referencia" in rs or not x["references"]:
            c.append("completar referencias")
        if "parecer_ia_ajustar" in rs: c.append("aplicar ajustes IA")
        if any(r.startswith("curta_") for r in rs): c.append("expandir (curta)")
        if e == "revisao_humana" and not c:
            c.append("pronta p/ revisao humana (verificar fonte)" if any(r.startswith("verificar_fonte") for r in rs)
                     else "pronta p/ revisao humana")
        if not c: c.append("pronta p/ revisao humana")
        first = c[0]
        lote = ("R5" if first.startswith(("mapear", "merge", "descartar")) else
                "R1" if first.startswith("aplicar") else "R2" if first.startswith("completar") else
                "R3" if first.startswith("expandir") else "R4")
        return c, lote
    LOTES = {"R0": "revisao humana do seed final", "R1": "ajustes IA", "R2": "completar referencias",
             "R3": "expandir fichas curtas", "R4": "revisao humana (fontes a verificar)", "R5": "estrutura: no/merge/duplicidade"}

    # ---------------- trilhas ----------------
    node_tracks = defaultdict(list)
    step_rows, tr_stats, inconsist = [], {}, []
    subj_tracks = defaultdict(dict)  # subject -> slug -> {steps, mixed}
    for t in tracks:
        slug, sts = t["slug"], t["steps"]
        topic = [s for s in sts if s["kind"] in ("mixed", "practice")]
        withpub = 0
        blockers = Counter()
        for s in sts:
            fs = []
            for sid in s["sheet_source_ids"]:
                if sid not in S:
                    inconsist.append(f"trilha {slug} etapa {s['position']}: ficha {sid} inexistente no seed")
                    continue
                fs.append(S[sid])
                if S[sid]["catalog_node_id"] not in s["node_ids"]:
                    inconsist.append(f"trilha {slug} etapa {s['position']}: ficha {sid} mapeada a no fora de node_ids da etapa")
            for nid in s["node_ids"]:
                assert nid in N, f"trilha {slug}: no {nid} inexistente"
                node_tracks[nid].append(f"{slug}#{s['position']}({s['kind']})")
            q = sum(qsub[n] for n in s["node_ids"])
            suf = q >= s["practice_target"]
            est = [f"{f['source_id']}={f['_estado']}" for f in fs]
            pubs = [f for f in fs if f["_estado"] == "publicavel_seed_final"]
            if s["kind"] in ("mixed", "practice"):
                if pubs: withpub += 1
                if s["kind"] == "mixed" and not pubs:
                    blockers["etapa com ficha mapeada que nao esta no seed final (" + ",".join(
                        sorted({f["_estado"] for f in fs})) + ")"] += 1
                if s["kind"] == "practice":
                    blockers["sem ficha mapeada (so pratica)"] += 1
            if not suf: blockers["questoes servíveis insuficientes"] += 1
            for sj in {N[n]["subject"] for n in s["node_ids"]} if s["kind"] in ("mixed", "practice") else []:
                d = subj_tracks[sj].setdefault(slug, {"steps": 0, "mixed": 0})
                d["steps"] += 1; d["mixed"] += s["kind"] == "mixed"
            step_rows.append([slug, s["position"], s["kind"], s["title"], len(s["node_ids"]),
                              "; ".join(path(n) for n in s["node_ids"][:3]) + ("..." if len(s["node_ids"]) > 3 else ""),
                              ";".join(s["node_ids"]), ";".join(f["source_id"] for f in fs), ";".join(est),
                              s["practice_target"], q, "sim" if suf else "nao",
                              s.get("config", {}).get("reason", "")])
        tr_stats[slug] = dict(t=t, n_steps=len(sts), n_topic=len(topic), withpub=withpub, blockers=blockers,
                              n_sheet_steps=sum(1 for s in topic if s["sheet_source_ids"]),
                              n_insuf=sum(1 for s in sts if sum(qsub[n] for n in s["node_ids"]) < s["practice_target"]))
    assert len(tracks) == 14 and len(step_rows) == sum(len(t["steps"]) for t in tracks)

    # ---------------- topicos ----------------
    est_nodes, lac_nodes, top_rows = set(), set(), []
    for n in nodes:
        i = n["id"]; nk = len(kids[i]); fs = by_node.get(i, [])
        q = qn[i]["servivel"]
        leaf = nk == 0
        if leaf: cl = "estudavel"
        elif q >= MIN_Q_ESTUDAVEL or fs: cl = "estudavel (agregador com conteudo proprio)"
        else: cl = "agrupador"
        if cl != "agrupador": est_nodes.add(i)
        lac = cl != "agrupador" and not fs
        if lac: lac_nodes.add(i)
        ec = Counter(egrp(f["_estado"]) for f in fs)
        top_rows.append([i, n["subject"], path(i), n["title"], n["parent_id"] or "", "sim" if leaf else "nao", nk,
                         q, qsub[i], len(fs), *[ec[e] for e in ECOL],
                         ";".join(f["source_id"] for f in fs), ";".join(f["slug"] for f in fs),
                         ";".join(node_tracks.get(i, [])), cl, "sim" if lac else "nao"])
    write_csv("INVENTARIO_TOPICOS.csv",
              ["id", "materia", "caminho", "titulo", "pai", "folha", "n_filhos", "questoes_servíveis_proprias",
               "questoes_servíveis_subarvore", "n_fichas", "f_publicavel_seed_final", "f_revisao_humana", "f_rascunho",
               "f_retida", "source_ids", "slugs", "trilhas(slug#etapa)", "classificacao", "lacuna"], top_rows)
    assert len(top_rows) == 998

    # ---------------- fichas CSV ----------------
    fr, lotes = [], Counter()
    for x in sorted(seed, key=lambda x: (x["subject"], x["source_id"])):
        sid = x["source_id"]; c, lote = caminho(x)
        e = x["_estado"]
        if e == "publicavel_seed_final": razao = "(nenhuma; aprovada por IA, aguarda revisao humana)"
        elif sid in ret: razao = ret[sid][1]
        else: razao = "; ".join(reasons(x)) or "?"
        assert e == "publicavel_seed_final" or sid in ret, f"ficha {sid} sem linha em FICHAS_RETENCAO"
        nid = x["catalog_node_id"]
        used = sorted({t["slug"] for t in tracks for s in t["steps"] if sid in s["sheet_source_ids"]})
        lotes[lote] += 1
        fr.append([sid, x["slug"], x["subject"], nid or "", path(nid) if nid else "(sem no; derivado do slug)", x["title"],
                   x["kind"], x["level"], e, razao, len(x["references"]),
                   (ia_rev.get(sid) or {}).get("decisao", ""), (refs_rev.get(sid) or {}).get("ficha_ok", ""),
                   x["word_count"], " + ".join(c), lote + " " + LOTES[lote], ";".join(used)])
    write_csv("INVENTARIO_FICHAS.csv",
              ["source_id", "slug", "materia", "no_id", "no_caminho", "titulo", "tipo", "nivel", "estado",
               "razao_retencao", "n_referencias", "parecer_ia_decisao", "refs_ficha_ok", "palavras",
               "caminho_recuperacao", "lote_sugerido", "usada_em_trilhas"], fr)

    # ---------------- materias ----------------
    q_sub = {s: qd["por_materia"][s]["servivel"] for s in subjects}
    assert sum(q_sub.values()) == sum(v["servivel"] for v in qn.values()), "soma materias != soma nos"
    rec_rows, mat = [], []
    for s in subjects:
        ns = [n["id"] for n in nodes if n["subject"] == s]
        fs = [x for x in seed if x["subject"] == s]
        ec = Counter(egrp(x["_estado"]) for x in fs)
        estud = [i for i in ns if i in est_nodes]
        cob = {i for i in estud if i in by_node}
        cobp = {i for i in estud if any(f["_estado"] == "publicavel_seed_final" for f in by_node.get(i, []))}
        lac = [i for i in estud if i in lac_nodes]
        recup = sum(1 for x in fs if x["_estado"] != "publicavel_seed_final" and x["_estado"] != "revisao_humana"
                    and not caminho(x)[0][0].startswith("descartar"))
        cats = sorted({CAT_NOME[c] for i in ns for c in qd["categorias_por_no"].get(i, [])})
        trs = [(sl, d) for sl, d in subj_tracks.get(s, {}).items()]
        so_pr = [sl for sl, d in trs if d["mixed"] == 0]
        gap = len(lac) / len(estud) if estud else 0
        score = round(q_sub[s] * gap)
        mat.append(dict(s=s, score=score))
        rec_rows.append([s, AREA_OF[s], "; ".join(cats) or "n/d", len(ns), sum(1 for i in ns if not kids[i]), len(estud),
                         q_sub[s], qd["por_materia"][s]["total"] - q_sub[s], qd["por_materia"][s]["aposentada"],
                         len(fs), ec["publicavel_seed_final"], ec["revisao_humana"], ec["rascunho"], ec["retida"], recup,
                         len(cob), f"{len(cob)/len(estud):.0%}" if estud else "n/a", len(cobp),
                         f"{len(cobp)/len(estud):.0%}" if estud else "n/a", len(lac),
                         "; ".join(f"{sl}({d['steps']} etapas)" for sl, d in trs) or "-", "; ".join(so_pr) or "-", score])
    pos = sorted(r[-1] for r in rec_rows if r[-1] > 0)
    p33, p67 = pos[len(pos) // 3], pos[2 * len(pos) // 3]
    for r in rec_rows:
        r.append("sem questoes/lacuna" if r[-1] == 0 else "alta" if r[-1] >= p67 else "media" if r[-1] >= p33 else "baixa")
    rec_rows.sort(key=lambda r: -r[-2])
    MH = ["materia", "area", "categorias", "n_topicos_nos", "n_folhas", "n_estudaveis", "questoes_servíveis",
          "questoes_ocultas", "das_quais_aposentadas", "fichas_total", "f_publicavel_seed_final", "f_revisao_humana",
          "f_rascunho", "f_retida", "f_recuperaveis(retida+rascunho)", "topicos_cobertos(qualquer ficha)", "pct_cobertura",
          "topicos_cobertos(seed final)", "pct_cobertura_publicavel", "lacunas(estudavel sem ficha)",
          "trilhas(slug, etapas de topico)", "trilhas_so_pratica", "score(q x lacuna%)", "prioridade"]
    write_csv("INVENTARIO_MATERIAS.csv", MH, rec_rows)
    assert len(rec_rows) == 82
    assert sum(r[9] for r in rec_rows) == 260 and sum(r[3] for r in rec_rows) == 998
    assert sum(r[10] + r[11] + r[12] + r[13] for r in rec_rows) == 260
    assert sum(r[6] for r in rec_rows) == qd["totais"]["servivel"] - qd["sem_no"]["servivel"]

    def md_table(h, rows):
        return "\n".join(["| " + " | ".join(h) + " |", "|" + "---|" * len(h)] +
                         ["| " + " | ".join(str(c).replace("|", "/") for c in r) + " |" for r in rows])
    cols = [0, 1, 3, 5, 6, 9, 10, 11, 12, 13, 15, 16, 19, 21, 23]
    with open(os.path.join(DOCS, "INVENTARIO_MATERIAS.md"), "w", encoding="utf-8") as f:
        f.write(f"# Inventario por materia (82)\n\nGerado por `tool/content/learning/expansao/build_inventory.py`. Colunas completas no CSV. "
                f"`estudaveis` = folhas + agregadores com >= {MIN_Q_ESTUDAVEL} questoes proprias ou ficha. "
                "`pct` = nos estudaveis com ao menos uma ficha (qualquer estado) / estudaveis. Prioridade = questoes x % de lacuna (alta >= P67, media >= P33).\n\n")
        f.write(md_table([MH[i] for i in cols], [[r[i] for i in cols] for r in rec_rows]) + "\n")

    # ---------------- trilhas ----------------
    write_csv("INVENTARIO_TRILHAS.csv",
              ["trilha", "posicao", "tipo", "titulo", "n_nos", "nos(caminho)", "no_ids", "fichas", "fichas_estado",
               "pratica_alvo", "questoes_servíveis_no(subarvore)", "suficientes", "motivo_so_pratica"], step_rows)
    tmd = ["# Inventario de trilhas (14)\n\nGerado por `build_inventory.py` a partir de `trails/out/tracks_seed.json`. "
           "Nenhuma trilha esta publicada. Completude = etapas de topico (mixed+practice) com ao menos uma ficha do seed final / etapas de topico. "
           "Questoes = servíveis do no e descendentes (como em `TRILHAS_MATRIZ.md`); suficiente = >= `practice_target`.\n"]
    for slug, d in tr_stats.items():
        t = d["t"]; pct = d["withpub"] / d["n_topic"]
        tmd.append(f"\n## `{slug}` ({t.get('category') or 'sem categoria'}; readiness seed: {t['readiness']})\n")
        tmd.append(f"- Etapas: {d['n_steps']} ({d['n_topic']} de topico). Teoria publicavel (seed final): **{d['withpub']}/{d['n_topic']} = {pct:.0%}**; "
                   f"com qualquer ficha mapeada: {d['n_sheet_steps']}/{d['n_topic']}.")
        tmd.append(f"- Etapas com questoes insuficientes: {d['n_insuf']}.")
        tmd.append("- Bloqueios: " + ("; ".join(f"{k} x{v}" for k, v in d["blockers"].items()) or "nenhum"))
        falta = []
        if d["n_topic"] - d["withpub"]:
            falta.append(f"teoria publicavel para {d['n_topic']-d['withpub']} etapa(s) de topico (recuperar fichas retidas/rascunho ou escrever novas)")
        falta.append("revisao humana das fichas (nenhuma aprovada por humano)")
        falta.append("revisao da trilha e publicacao (status rascunho)")
        tmd.append("- Falta para publicar: " + "; ".join(falta) + ".")
    with open(os.path.join(DOCS, "INVENTARIO_TRILHAS.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(tmd) + "\n")

    # ---------------- inconsistencias ----------------
    for x in seed:
        nid = x["catalog_node_id"]
        if nid and N[nid]["subject"] != x["subject"]:
            inconsist.append(f"ficha {x['source_id']}: materia {x['subject']} != materia do no {N[nid]['subject']}")
    miss = sorted(set(ia_rev) - set(refs_rev))
    if miss: inconsist.append(f"pareceres IA ({len(ia_rev)}) vs verificacao de referencias ({len(refs_rev)}): sem refs_out: {miss}")
    nonode = [x["source_id"] for x in seed if not x["catalog_node_id"]]
    inconsist.append(f"{len(nonode)} fichas sem catalog_node_id: {nonode}")
    zero_ref = sum(1 for x in seed if x["_estado"] == "publicavel_seed_final" and not x["references"])
    if zero_ref: inconsist.append(f"{zero_ref} fichas do seed final sem referencia")
    final_ret = [sid for sid in final if S[sid]["_estado"] != "publicavel_seed_final"]
    assert not final_ret
    retida_em_trilha = sorted({sid for t in tracks for s in t["steps"] for sid in s["sheet_source_ids"]
                               if sid in S and S[sid]["_estado"] != "publicavel_seed_final"})
    ficha_trilha = Counter(S[sid]["_estado"] for t in tracks for s in t["steps"] for sid in s["sheet_source_ids"] if sid in S)

    # ---------------- RESUMO ----------------
    sem_ficha = [r[0] for r in rec_rows if r[9] == 0]
    sem_pub = [r[0] for r in rec_rows if r[10] == 0]
    sem_trilha = [r[0] for r in rec_rows if r[20] == "-"]
    top = sorted(rec_rows, key=lambda r: -r[-2])[:15]
    nlac = len(lac_nodes); nest = len(est_nodes)
    nfolha = sum(1 for n in nodes if not kids[n["id"]])
    cob_est = sum(1 for i in est_nodes if i in by_node)
    areas = defaultdict(lambda: [0, 0, 0, 0, 0])
    for r in rec_rows:
        a = areas[r[1]]; a[0] += 1; a[1] += r[6]; a[2] += r[9]; a[3] += r[10]; a[4] += r[19]
    R = [f"# Resumo do inventario editorial (Teoria e Trilhas) - {datetime.date.today().isoformat()}\n",
         "Gerado por `tool/content/learning/expansao/build_inventory.py` (`--offline` reaproveita `questoes_por_no.json`). Nada foi alterado no banco ou no app.\n",
         "## Numeros-chave\n",
         f"- Materias: **82**; nos: **998** ({nfolha} folhas, {998-nfolha} nao-folhas); nos estudaveis: **{nest}** (agrupadores: {998-nest}); estudaveis sem ficha (lacunas): **{nlac}**; cobertura de estudaveis por qualquer ficha: {cob_est}/{nest} = {cob_est/nest:.0%}.",
         f"- Questoes servíveis: **{qd['totais']['servivel']}** (total na tabela `questions`: {qd['totais']['total']}; ocultas = {qd['totais']['total']-qd['totais']['servivel']}; sem no: {qd['sem_no']['servivel']}).",
         f"- Fichas: **260** = {cnt['publicavel_seed_final']} publicaveis (seed final, aprovadas por IA, nenhuma por humano) + {cnt['revisao_humana']} revisao humana + {cnt['rascunho']} rascunho + {cnt['retida']} retidas (6 por referencias, 1 por revisao IA). Tipos: {dict(Counter(x['kind'] for x in seed))}.",
         f"- Materias com alguma ficha: {82-len(sem_ficha)}; sem nenhuma ficha ({len(sem_ficha)}): {', '.join(sem_ficha) or '-'}.",
         f"- Materias sem ficha do seed final ({len(sem_pub)}): {', '.join(sem_pub)}.",
         f"- Materias sem trilha ({len(sem_trilha)} de 82): {', '.join(sem_trilha)}.",
         f"- Trilhas: 14, {len(step_rows)} etapas ({Counter(r[2] for r in step_rows)}). Etapas de topico com teoria publicavel: {sum(d['withpub'] for d in tr_stats.values())}/{sum(d['n_topic'] for d in tr_stats.values())}.",
         f"- Lotes de recuperacao sugeridos (fichas): " + ", ".join(f"{k} {LOTES[k]}: {v}" for k, v in sorted(lotes.items())) + ".",
         "\n## Topo de lacunas por questoes (score = questoes x % lacuna)\n",
         md_table(["materia", "area", "questoes", "estudaveis", "lacunas", "fichas", "score"],
                  [[r[0], r[1], r[6], r[5], r[19], r[9], r[-2]] for r in top]),
         "\n## Por area\n",
         md_table(["area", "materias", "questoes", "fichas", "fichas seed final", "lacunas"],
                  [[a, *v] for a, v in sorted(areas.items())]),
         "\n## Inconsistencias e achados nos dados de entrada\n"]
    R += [f"- {m}" for m in inconsist[:40]]
    R += [f"- Fichas usadas em trilhas por estado: {dict(ficha_trilha)}; fichas mapeadas em etapas que nao estao no seed final: {len(retida_em_trilha)} ({', '.join(retida_em_trilha[:12])}{'...' if len(retida_em_trilha)>12 else ''}).",
          "- `COBERTURA.md`/`TRILHAS_MATRIZ.md` contam 77 fichas 'elegiveis'; o seed final tem 70 (7 retidas depois). "
          f"As trilhas mapeiam fichas de todos os estados ({dict(ficha_trilha)} ocorrencias em etapas), inclusive 2 retidas por referencias; a completude daqui conta so as 70 do seed final, mais severa que a prontidao da matriz.",
          "- `FICHAS_RETENCAO.md` e as contagens de `theory_seed.json` conferem (190 nao-finais), mas `published=false` em todas as 260 (nada publicado).",
          "\n## Hipoteses e limitacoes\n",
          f"- Estudavel: folha, ou agregador com >= {MIN_Q_ESTUDAVEL} questoes servíveis proprias ou ficha mapeada; agrupador = nao-folha sem essas condicoes. Heuristica; nao ha campo no banco.",
          "- Categoria (ENEM/Vestibulares/Concursos) vem de `catalog_node_categories` (cobre apenas parte dos nos; materia sem nos categorizados = n/d).",
          "- Area (Exatas, Naturezas etc.) e uma tabela fixa do script; psicologia -> Humanas, licitacoes -> Direito, politicas_publicas/etica_servico_publico -> Administracao.",
          "- Questoes por no = `servable_questions`; ocultas = `questions` - servíveis (inclui aposentadas, em revisao, quarentena, expiradas e 5 alternativas para clientes antigos); aposentadas = `question_provenance.review_state='aposentada'`. Sem dados de usuarios.",
          "- Caminho de recuperacao e uma regra por razao registrada (sem_referencia -> completar referencias; curta -> expandir; parecer_ia_ajustar -> ajustes IA; sem no -> mapear; mesmo no+tipo -> merge/descartar). Duplicidade e deteccao automatica por no+tipo e similaridade de titulo (>=85% = descartar); validar manualmente antes de agir.",
          "- Fichas de tipo diferente no mesmo no (ficha, resumo, erros comuns, exemplo) sao complementares, nao duplicadas.",
          "- `questoes servíveis` de etapa = subarvore do no (como na matriz); trilhas ainda nao existem no banco (status rascunho).",
          "- Prioridade e relativa (tercis de score), nao leva em conta demanda de usuarios."]
    with open(os.path.join(DOCS, "RESUMO.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(R) + "\n")
    print("OK", dict(cnt), "nos", len(top_rows), "materias", len(rec_rows), "lacunas", nlac, "lotes", dict(lotes))
    print("\n".join(inconsist[:20]))


if __name__ == "__main__":
    main()
