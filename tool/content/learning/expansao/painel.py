"""Painel editorial de Teoria e Trilhas: gera docs/learning/expansao/PAINEL.md a partir dos inventarios.

Uso: python painel.py            (rodar depois de build_inventory.py e, se quiser os lotes, plano_dados.py)
Reprodutivel: mesma entrada -> mesmo arquivo (sem data do relogio; a data vem do titulo de RESUMO.md).
Entradas: docs/learning/expansao/INVENTARIO_{MATERIAS,FICHAS,TRILHAS}.csv, RESUMO.md;
          out/theory_seed.json (revisao humana e traducoes); opcionais: expansao/lotes/*.csv, unidades_editoriais.csv,
          trilhas_propostas.csv.
"""
import csv, glob, json, os, re
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)
DOCS = os.path.join(os.path.abspath(os.path.join(L, "..", "..", "..")), "docs", "learning", "expansao")
ESTADOS = ["publicavel_seed_final", "revisao_humana", "rascunho", "retida_referencias", "retida_ia"]


def rcsv(p):
    if not os.path.exists(p): return []
    with open(p, encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def pct(a, b): return f"{a / b:.0%}" if b else "-"


def table(h, rows):
    return "\n".join(["| " + " | ".join(h) + " |", "|" + "---|" * len(h)] +
                     ["| " + " | ".join(str(c).replace("|", "/") for c in r) + " |" for r in rows])


def main():
    mat = rcsv(os.path.join(DOCS, "INVENTARIO_MATERIAS.csv"))
    fic = rcsv(os.path.join(DOCS, "INVENTARIO_FICHAS.csv"))
    tri = rcsv(os.path.join(DOCS, "INVENTARIO_TRILHAS.csv"))
    uni = rcsv(os.path.join(HERE, "unidades_editoriais.csv"))
    prop = rcsv(os.path.join(HERE, "trilhas_propostas.csv"))
    lotes = {os.path.basename(p)[:-4]: rcsv(p) for p in sorted(glob.glob(os.path.join(HERE, "lotes", "R*.csv")))}
    with open(os.path.join(L, "out", "theory_seed.json"), encoding="utf-8") as f:
        seed = {x["source_id"]: x for x in json.load(f)}
    with open(os.path.join(DOCS, "RESUMO.md"), encoding="utf-8") as f:
        m = re.search(r"(\d{4}-\d{2}-\d{2})", f.readline())
    data = m.group(1) if m else "?"
    assert mat and fic and tri, "rode build_inventory.py antes"
    assert len(fic) == len(seed), (len(fic), len(seed))

    def humano(x): return x.get("review_state") == "aprovada" or bool((x.get("review") or {}).get("reviewed_by_human"))

    def trad(x, lg):
        t = (x.get("translations") or {}).get(lg) or {}
        return bool(t.get("title") and t.get("body_md"))  # ficha traduzida pela metade nao conta (CONTRATOS, decisao 9)

    est = Counter(r["estado"] for r in fic)
    by_m = defaultdict(list)
    for r in fic: by_m[r["materia"]].append(r)
    n_h = sum(humano(x) for x in seed.values())
    n_en = sum(trad(x, "en") for x in seed.values()); n_es = sum(trad(x, "es") for x in seed.values())
    n_est = sum(int(r["n_estudaveis"]) for r in mat)
    n_cob = sum(int(r["topicos_cobertos(qualquer ficha)"]) for r in mat)
    n_cobp = sum(int(r["topicos_cobertos(seed final)"]) for r in mat)
    sem_trilha = [r["materia"] for r in mat if r["trilhas(slug, etapas de topico)"] == "-"]

    # trilhas: etapas de topico com ficha do seed final
    tr = defaultdict(lambda: Counter())
    for r in tri:
        t = tr[r["trilha"]]; t["etapas"] += 1
        if r["tipo"] in ("mixed", "practice"):
            t["topico"] += 1
            if "publicavel_seed_final" in r["fichas_estado"]: t["teoria"] += 1
            if r["tipo"] == "mixed" and "publicavel_seed_final" not in r["fichas_estado"]: t["mixed_sem"] += 1
        if r["suficientes"] != "sim": t["insuf"] += 1
    tpub = [s for s, t in tr.items() if t["mixed_sem"] == 0 and t["teoria"] * 2 >= t["topico"] and not t["insuf"]]
    tcomp = [s for s, t in tr.items() if t["teoria"] == t["topico"] and not t["insuf"]]

    recs = json.load(open(os.path.join(L, "out", "theory_seed_recuperado.json"), encoding="utf-8"))
    tr_ = json.load(open(os.path.join(L, "trails", "out", "tracks_seed.json"), encoding="utf-8"))["tracks"]
    st_ = Counter(x["review_state"] for x in recs); sub_ = defaultdict(Counter)
    for x in recs: sub_[x["subject"]][x["review_state"]] += 1
    atual = ["## Estado atual (seed recuperado, `out/theory_seed_recuperado.json`)\n",
             f"{len(recs)} fichas em {len(sub_)} matérias (260 originais; {260 - len(recs)} aposentadas por fusão). Estados: " + ", ".join(f"{k}: {v}" for k, v in sorted(st_.items())) + f". Aprovadas por humano: {sum(humano(x) for x in recs)}. Publicadas: 0. Trilhas: {len(tr_)} (todas em rascunho).\n",
             table(["matéria", "fichas", "revisada_ia", "revisão humana pendente"], [[m, sum(c.values()), c["revisada_ia"], c["revisao_humana_pendente"]] for m, c in sorted(sub_.items())]), "",
             "As seções abaixo vêm do inventário-base (260 fichas, antes da recuperação) e servem de referência de lacunas.\n"]
    out = [f"# Painel editorial - Teoria e Trilhas (dados do inventario de {data})\n",
           "Gerado por `tool/content/learning/expansao/painel.py` a partir dos inventarios (`build_inventory.py`) e dos lotes "
           "(`plano_dados.py`). Nao consulta o banco. 'Publicavel' = seed final (revisada por IA + referencias verificadas); "
           "nada esta publicado nem aprovado por humano enquanto `aprovada por humano` = 0.\n",
           *atual,
           "## Indicadores\n",
           table(["indicador", "valor", "meta"], [
               ["materias com alguma ficha", f"{sum(1 for r in mat if int(r['fichas_total']))}/{len(mat)}", "82/82"],
               ["materias com ficha publicavel", f"{sum(1 for r in mat if int(r['f_publicavel_seed_final']))}/{len(mat)}", "82/82"],
               ["topicos estudaveis com alguma ficha", f"{n_cob}/{n_est} ({pct(n_cob, n_est)})", "progressivo (ver ondas)"],
               ["topicos estudaveis com ficha publicavel", f"{n_cobp}/{n_est} ({pct(n_cobp, n_est)})", "progressivo"],
               ["fichas (total)", len(fic), "-"],
               ["fichas publicaveis (seed final)", f"{est['publicavel_seed_final']} ({pct(est['publicavel_seed_final'], len(fic))})", "-"],
               ["fichas aprovadas por humano", f"{n_h} ({pct(n_h, len(fic))})", "100% das publicadas"],
               ["fichas traduzidas en / es", f"{n_en} / {n_es} ({pct(n_en, len(fic))} / {pct(n_es, len(fic))})", "100% das publicadas"],
               ["trilhas definidas", len(tr), "82+ (1 por materia) + multidisciplinares"],
               ["materias sem trilha", f"{len(sem_trilha)}/{len(mat)}", "0"],
               ["trilhas publicaveis (criterio minimo)", f"{len(tpub)}/{len(tr)}", "-"],
               ["trilhas completas (toda etapa de topico com teoria)", f"{len(tcomp)}/{len(tr)}", "todas"],
           ]),
           "\nCriterio minimo de trilha: toda etapa `mixed` com ficha publicavel, >= 50% das etapas de topico com teoria e questoes suficientes em todas.\n",
           "## Fichas por estado\n",
           table(["estado", "fichas", "%"], [[e, est[e], pct(est[e], len(fic))] for e in ESTADOS if est[e]])]

    if lotes:
        cur = {r["source_id"]: r["estado"] for r in fic}
        rows = []
        for k, rs in lotes.items():
            ids = [r["source_id"] for r in rs]
            pub = sum(1 for i in ids if cur.get(i) == "publicavel_seed_final")
            hum = sum(1 for i in ids if i in seed and humano(seed[i]))
            rows.append([k, len(ids), pub, pct(pub, len(ids)), hum, pct(hum, len(ids)),
                         "; ".join(f"{a} {b}" for a, b in Counter(r["perfil_revisor"] for r in rs).most_common(3))])
        out += ["\n## Lotes de recuperacao (andamento)\n",
                "Lotes de `RECUPERACAO_190.md` (R0 = seed final). 'publicavel' = estado atual no inventario; o lote so fecha com aprovacao humana.\n",
                table(["lote", "fichas", "publicaveis", "%", "aprovadas humano", "%", "perfis de revisao (top 3)"], rows)]
        # colunas resultado_* sao gravadas pelo pipeline de recuperacao (docs/learning/expansao/PIPELINE_RECUPERACAO.md)
        exec_ = {k: rs for k, rs in lotes.items() if rs and "resultado_acao" in rs[0]}
        if exec_:
            out += ["\n## Recuperacao executada (resultado por lote)\n",
                    "Lido das colunas `resultado_*` de `lotes/R*.csv`. 'aposentada' = conteudo levado a outra ficha ou descartado; "
                    "as demais voltam como `revisao_humana_pendente` (nenhuma revisada por humano).\n",
                    table(["lote", "fichas", "acoes executadas", "estado resultante", "alvos distintos"],
                          [[k, len(rs), "; ".join(f"{a} {b}" for a, b in sorted(Counter(r["resultado_acao"].split(" (")[0] for r in rs).items())),
                            "; ".join(f"{a} {b}" for a, b in sorted(Counter(r["resultado_estado"] for r in rs).items())),
                            len({r["resultado_alvo"] for r in rs if r["resultado_alvo"]})] for k, rs in exec_.items()])]

    U = defaultdict(Counter)
    for r in uni:
        U[r["materia"]][r["status"]] += 1; U[r["materia"]]["novas"] += int(r["fichas_novas"])
    P = {}
    for r in prop:
        P.setdefault(r["materia"], r["trilha"]) if r["materia"] else None
    rows = []
    for r in sorted(mat, key=lambda r: -int(r["score(q x lacuna%)"])):
        s = r["materia"]; xs = [seed[f["source_id"]] for f in by_m[s]]
        rows.append([s, r["area"], r["questoes_servíveis"], r["n_estudaveis"], r["lacunas(estudavel sem ficha)"],
                     r["fichas_total"], r["f_publicavel_seed_final"], r["f_revisao_humana"], r["f_rascunho"], r["f_retida"],
                     r["pct_cobertura"], r["pct_cobertura_publicavel"],
                     pct(sum(humano(x) for x in xs), len(xs)), pct(sum(trad(x, "en") and trad(x, "es") for x in xs), len(xs)),
                     r["trilhas(slug, etapas de topico)"].replace("; ", ", "),
                     P.get(s, "-") if r["trilhas(slug, etapas de topico)"] == "-" else "-",
                     f"{U[s]['lacuna']}/{U[s]['novas']}" if s in U else "-", r["prioridade"]])
    out += ["\n## Cobertura por materia\n",
            "Ordenado por score (questoes x % de lacuna). `unid. lacuna/fichas novas` vem de `unidades_editoriais.csv` (fusao de folhas pequenas no pai).\n",
            table(["materia", "area", "questoes", "estudaveis", "lacunas", "fichas", "publ.", "rev.hum.", "rasc.", "retida",
                   "% cob.", "% cob. publ.", "% humano", "% en+es", "trilhas", "trilha proposta", "unid. lacuna/fichas novas", "prioridade"], rows)]

    rows = [[s, t["etapas"], t["topico"], t["teoria"], pct(t["teoria"], t["topico"]), t["insuf"],
             "sim" if s in tpub else "nao", "sim" if s in tcomp else "nao"] for s, t in tr.items()]
    out += ["\n## Trilhas existentes\n", table(["trilha", "etapas", "etapas de topico", "com teoria publicavel", "%", "questoes insuf.",
                                                "publicavel (minimo)", "completa"], rows)]
    if prop:
        pt = defaultdict(Counter)
        for r in prop:
            pt[r["trilha"]]["etapas"] += 1; pt[r["trilha"]]["fichas"] += int(r["fichas_alvo"] or 0); pt[r["trilha"]]["min"] += int(r["minutos"])
            pt[r["trilha"]]["cat:" + r["categoria"]] = 1
        out += ["\n## Trilhas propostas (esboco)\n", f"{len(pt)} trilhas em `trilhas_propostas.csv`; total de etapas {sum(v['etapas'] for v in pt.values())}.\n",
                table(["trilha", "categoria", "etapas", "fichas alvo", "minutos"],
                      [[s, next(k[4:] for k in v if k.startswith("cat:")), v["etapas"], v["fichas"], v["min"]] for s, v in sorted(pt.items())])]

    # auto-checagem
    assert sum(est.values()) == len(fic) == sum(int(r["fichas_total"]) for r in mat)
    assert all(int(r["f_publicavel_seed_final"]) + int(r["f_revisao_humana"]) + int(r["f_rascunho"]) + int(r["f_retida"]) == int(r["fichas_total"]) for r in mat)
    if lotes: assert sum(len(v) for v in lotes.values()) == len(fic), "lotes devem cobrir as fichas uma vez"
    with open(os.path.join(DOCS, "PAINEL.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("PAINEL.md ok:", len(mat), "materias,", len(fic), "fichas,", len(tr), "trilhas,", len(prop), "etapas propostas")


if __name__ == "__main__":
    main()
