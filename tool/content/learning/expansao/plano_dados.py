"""Dados do plano de expansao editorial (Teoria e Trilhas). Somente leitura das entradas; sem banco.

Uso: python plano_dados.py [--lotes]   (--lotes regrava lotes/*.csv; sem ele, so grava se ainda nao existirem)
Entradas: docs/learning/expansao/INVENTARIO_*.csv, out/theory_seed.json, out/theory_seed_final.json, trails/out/tracks_seed.json.
Saidas (so arquivos novos/regeraveis):
  tool/content/learning/expansao/lotes/R0..R5.csv   lotes de recuperacao das 260 fichas (R0 = seed final)
  tool/content/learning/expansao/unidades_editoriais.csv   unidades editoriais (no ou grupo de nos) e fichas previstas
  tool/content/learning/expansao/trilhas_propostas.csv     esboco de etapas das trilhas novas (por materia e multidisciplinares)
  tool/content/learning/expansao/plano_numeros.json        numeros citados em PLANO_EXPANSAO/RECUPERACAO_190/PLANO_TRILHAS
"""
import csv, json, math, os, re, sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)
ROOT = os.path.abspath(os.path.join(L, "..", "..", ".."))
DOCS = os.path.join(ROOT, "docs", "learning", "expansao")
MIN_Q_ETAPA = 9          # mesmo piso de trails/build.py
MIN_Q_PROPRIO = 9        # folha com menos questoes proprias que isto e agrupada no pai (se o pai tiver 2+ filhos)
MATH = {"matematica", "matematica_financeira", "fisica", "quimica", "estatistica", "raciocinio_logico", "economia",
        "educacao_financeira", "contabilidade_custos", "adm_materiais", "contabilidade_geral", "biologia"}


def jload(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def rcsv(name):
    with open(os.path.join(DOCS, name), encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def wcsv(path, header, rows):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


seed = {x["source_id"]: x for x in jload(os.path.join(L, "out", "theory_seed.json"))}
FINREC = {x["source_id"]: x for x in jload(os.path.join(L, "out", "theory_seed_final.json"))}
final = set(FINREC)
inv = {r["source_id"]: r for r in rcsv("INVENTARIO_FICHAS.csv")}
topics = rcsv("INVENTARIO_TOPICOS.csv")
T = {t["id"]: t for t in topics}
tracks = jload(os.path.join(L, "trails", "out", "tracks_seed.json"))["tracks"]
assert len(seed) == 260 and len(final) == 70 and len(inv) == 260 and len(T) == 998

# ------------------------------------------------------------------ decisoes estruturais (lidas ficha a ficha)
# (acao, alvo, nota). descartar/fundir: a ficha deixa de existir como ficha propria; o alvo ganha nova versao.
STRUCT = {
    "L5-0005-arquitetura_computadores-prod-T01": ("descartar", "L1-teo-008", "80 palavras, repete a L1-teo-008 (seed final); levar so o trecho de IEEE 754 como secao nova da L1-teo-008"),
    "L2-gestao_lic-teo-03": ("descartar", "L6-0006-gestao_projetos-teoria-T02", "caminho critico + EVM ja cobertos pela T02 (seed final, 475 palavras); o exemplo numerico A-E vai para a secao 'Exemplos resolvidos' da T02"),
    "L6-T-gestao_projetos-compl-02": ("fundir", "L6-0006-gestao_projetos-teoria-T02", "exemplo curto (116 palavras); junto com a compl-01 (EVM, 103 palavras) vira a secao 'Exemplos resolvidos' da T02 (caminho critico + EVM)"),
    "L1-teo-006": ("fundir", "L6-0006-educacao_financeira-teoria-T02", "mesmo tema (credito e custo da divida); levar os calculos conferidos pela IA (1,157625; 1,796) para a T02"),
    "L2-gestao_lic-teo-02": ("fundir", "L6-0006-governanca_controle-teoria-T02", "mesmo no (Gestao de riscos), linhas de defesa nas duas; levar a secao do art. 169 da Lei 14.133/2021 para a T02"),
    "L1-teo-007": ("reclassificar", "L5-0005-sistemas_operacionais-teoria-T02", "sobrepoe a T02 (seed final) como ficha, mas o calculo FCFS/SJF/RR e bom: virar exemplo_resolvido (nivel intermediario, ressalva do SJF, sem 'memoria' no titulo)"),
    "L5-0005-redacao-prod-T01": ("mapear", "645dfc70", "sem no: mapear em Redacao > Competencias do ENEM e reescrever (89 palavras; conferir cartilha do participante vigente)"),
    "L5-0005-redacao-prod-T02": ("mapear", "bf8d06ff", "sem no: mapear em Redacao > Proposta de intervencao e reescrever (84 palavras)"),
}
# sugestoes de merge do inventario que NAO se confirmam na leitura (temas distintos no mesmo no): manter separadas
NAO_FUNDIR = {
    "L5-0005-computacao_nuvem-teoria-T02": "modelos de implantacao (NIST SP 800-145) complementa IaaS/PaaS/SaaS da L1-teo-005; o no e 'servico E implantacao'",
    "L2-estat_econ-teo-03": "oferta/demanda/equilibrio e base; a T01 trata so elasticidade",
    "L5-0005-educacao_inclusiva-teoria-T02": "LDB (educacao especial) x LBI (T01): leis distintas",
    "L5-0005-gestao_escolar-teoria-T02": "PPP (LDB art. 12-14) x gestao democratica (T01): complementares",
    "L5-0005-legislacao_especifica-teoria-T03": "LGPD x LAI (T02): leis distintas; o no agrupa as duas",
}
# no mapeado para fichas sem catalog_node_id (prefixo -> id completo)
NODE_FIX = {sid: next(i for i in T if i.startswith(a[1])) for sid, a in STRUCT.items() if a[0] == "mapear"}


def node_of(sid):
    return seed[sid]["catalog_node_id"] or NODE_FIX.get(sid)


META = re.compile(r"REVIS[ÃA]O HUMANA|revisão por IA|conferir antes de aprovar|WebFetch|Progressão:|## Conexões", re.I)
WEAK = lambda r: "banca" in (r.get("source", "") + r.get("citation", "")).lower() or "programas" in r.get("source", "").lower()
PLAIN_FORMULA = re.compile(r"raiz\(|√|\^\d|\b[A-Za-z]{1,4}\s*=\s*[\w(]+\s*[×·*/÷]\s*[\w(]+")
NORM_AREAS = {"Direito"}
area = {r["materia"]: r["area"] for r in rcsv("INVENTARIO_MATERIAS.csv")}


def flags(x):
    x = FINREC.get(x["source_id"], x)  # seed final: versao corrigida pela revisao IA e pela verificacao bibliografica
    b = x["body_md"]
    f = []
    if META.search(x["title"] + b + json.dumps(x["references"], ensure_ascii=False)): f.append("meta_texto")
    if not x["references"]: f.append("sem_referencia")
    elif all(WEAK(r) for r in x["references"]): f.append("so_ref_de_banca")
    if x["references"] and not any(r.get("url") for r in x["references"]): f.append("ref_sem_url")
    if PLAIN_FORMULA.search(re.sub(r"\$\$?[^$]+\$\$?", "", b)): f.append("formula_texto_plano")
    if x.get("expiry_policy") == "norma" or area[x["subject"]] in NORM_AREAS: f.append("normativa")
    if (x["review"].get("verificar_fonte") or []): f.append(f"verificar_fonte_{len(x['review']['verificar_fonte'])}")
    return f


# irmas do tipo 'ficha' no mesmo no (sobreviventes)
by_node = defaultdict(list)
for sid, x in seed.items():
    by_node[node_of(sid)].append(sid)
gone = {s for s, a in STRUCT.items() if a[0] in ("descartar", "fundir")}


def ficha_irma(sid):
    return [o for o in by_node[node_of(sid)] if o != sid and o not in gone and seed[o]["kind"] == "ficha"]


def curta_compl(x):
    lim = 140 if x["kind"] == "exemplo_resolvido" else 160
    return x["kind"] != "ficha" and x["word_count"] < lim


lote, acao, alvo = {}, {}, {}
for sid, x in seed.items():
    st, rs, fl = inv[sid]["estado"], x.get("publishability_reasons") or [], flags(x)
    pre = []
    if "meta_texto" in fl: pre.append("remover meta-texto")
    if "formula_texto_plano" in fl: pre.append("converter formulas para LaTeX")
    if sid in final:
        lote[sid] = "R0"
        a = ["revisao humana (checklist ficha)"]
        if x["word_count"] < 200: a.append("marcar p/ enriquecimento v2 (<200 palavras)")
        if "ref_sem_url" in fl: a.append("adicionar URL/ISBN as referencias")
        acao[sid] = pre + a
    elif sid in STRUCT:
        lote[sid] = "R5"; k, t, nota = STRUCT[sid]; alvo[sid] = t
        acao[sid] = [f"{k}: {nota}"]
    elif curta_compl(x) and ficha_irma(sid):
        lote[sid] = "R5"; alvo[sid] = ficha_irma(sid)[0]
        acao[sid] = [f"fundir como secao ('{ {'resumo': 'Em resumo', 'erros_comuns': 'Erros comuns', 'exemplo_resolvido': 'Exemplo resolvido'}[x['kind']] }') na ficha {alvo[sid]}; aposentar como ficha separada"]
        if st == "retida_ia" or "parecer_ia_ajustar" in rs:
            acao[sid].append("antes, aplicar a retencao da revisao IA: " + "; ".join(x["review"].get("ia_problemas") or ["ver FICHAS_RETENCAO.md"])[:200])
    elif any(r.startswith("curta_") for r in rs) or curta_compl(x):
        lote[sid] = "R3"
        acao[sid] = pre + (["reescrever como ficha completa do no usando o rascunho como roteiro"] if x["kind"] == "ficha" else
                           ["promover a ficha do no (nao ha ficha 'ficha' no no): expandir, absorvendo outros complementos curtos do mesmo no"]) + \
            ["referencias primarias/didaticas (nao so programa de banca)", "revisao IA r2 + verificacao bibliografica"]
    elif st == "retida_ia" or "parecer_ia_ajustar" in rs:
        lote[sid] = "R1"
        p = (x["review"].get("ia_problemas") or [])
        acao[sid] = pre + ["aplicar parecer IA: " + "; ".join(p)[:240], "revisao IA r2 + verificacao bibliografica"]
        if sid in NAO_FUNDIR: acao[sid].append("manter separada: " + NAO_FUNDIR[sid])
    elif st in ("rascunho", "retida_referencias"):
        lote[sid] = "R2"
        acao[sid] = pre + ["completar referencias (fonte primaria ou manual didatico com edicao/capitulo)", "revisao IA r2 + verificacao bibliografica"]
        if sid in NAO_FUNDIR: acao[sid].append("manter separada: " + NAO_FUNDIR[sid])
    else:
        assert st == "revisao_humana", (sid, st)
        lote[sid] = "R4"
        acao[sid] = pre + ["revisao IA r2 (nunca passou)", "verificacao bibliografica com web (nunca passou)" +
                           (" + resolver " + [f for f in fl if f.startswith("verificar_fonte")][0] if any(f.startswith("verificar_fonte") for f in fl) else ""),
                           "revisao humana" + (" juridica (vigencia)" if "normativa" in fl else "")]
        if sid in NAO_FUNDIR: acao[sid].append("manter separada: " + NAO_FUNDIR[sid])
# alvo de fusao que muda de conteudo volta a revisao (anotar)
for sid, t in list(alvo.items()):
    if t in seed:
        acao[t] = acao[t] + [f"receber conteudo de {sid} (nova versao)"]

LOTES = {"R0": "Seed final: revisao humana", "R1": "Ajustes pontuais do parecer IA",
         "R2": "Completar referencias e revisao IA", "R3": "Reescrever/expandir fichas curtas",
         "R4": "Paridade de revisao (IA r2 + bibliografia) e revisao humana", "R5": "Estrutura: fusao, descarte, reclassificacao, mapeamento"}
cnt = Counter(lote.values())
assert sum(cnt.values()) == 260 and cnt["R0"] == 70

H = ["source_id", "materia", "area", "no_caminho", "tipo", "nivel", "palavras", "estado_atual", "lote_inventario", "lote",
     "acoes", "alvo", "flags", "trilhas", "perfil_revisor"]
ESCREVER_LOTES = "--lotes" in sys.argv or not os.path.exists(os.path.join(HERE, "lotes", "R0.csv"))
for k in LOTES if ESCREVER_LOTES else []:  # lotes sao um plano congelado; regerar so com --lotes (o painel acompanha o andamento)
    rows = []
    for sid in sorted((s for s in seed if lote[s] == k), key=lambda s: (seed[s]["subject"], s)):
        x, r = seed[sid], inv[sid]
        fl = flags(x)
        perfil = "juridico" if "normativa" in fl else area[x["subject"]].lower()
        rows.append([sid, x["subject"], area[x["subject"]], r["no_caminho"], x["kind"], x["level"], x["word_count"], r["estado"],
                     r["lote_sugerido"][:2], k, " | ".join(acao[sid]), alvo.get(sid, ""), ";".join(fl), r["usada_em_trilhas"], perfil])
    wcsv(os.path.join(HERE, "lotes", f"{k}.csv"), H, rows)

# ------------------------------------------------------------------ desbloqueio cumulativo
ORDEM = ["R0", "R4", "R1", "R2", "R5", "R3"]
folded = {s for s in seed if lote[s] == "R5" and s not in STRUCT}
SOBREVIVE = {s for s in seed if s not in gone and s not in folded}  # descartadas/fundidas nao viram ficha propria
redirect = {s: STRUCT[s][1] for s in gone} | {s: alvo[s] for s in folded}
estud = {i for i, t in T.items() if t["classificacao"] != "agrupador"}


def step_sheets(st_):
    return {redirect.get(s, s) for s in st_["sheet_source_ids"]}


desb, pub = [], set()
for k in ORDEM:
    novas = {s for s in seed if lote[s] == k and s in SOBREVIVE}
    pub |= novas
    nos = {node_of(s) for s in pub}
    topic_steps = [(t["slug"], s) for t in tracks for s in t["steps"] if s["kind"] in ("mixed", "practice")]
    com = sum(1 for _, s in topic_steps if step_sheets(s) & pub)
    # criterio minimo = TRILHAS_STATUS (toda etapa mixed com ficha publicada) + piso da matriz (>= 50% das etapas de topico com teoria)
    def frac(t):
        ts = [s for s in t["steps"] if s["kind"] in ("mixed", "practice")]
        return sum(1 for s in ts if step_sheets(s) & pub) / len(ts)
    pub_min = [t["slug"] for t in tracks if frac(t) >= .5 and all(step_sheets(s) & pub for s in t["steps"] if s["kind"] == "mixed")]
    completa = [t["slug"] for t in tracks if all(step_sheets(s) & pub for s in t["steps"] if s["kind"] in ("mixed", "practice"))]
    desb.append(dict(lote=k, fichas_lote=cnt[k], fichas_sobreviventes_lote=len(novas), fichas_publicaveis_acum=len(pub),
                     nos_estudaveis_com_ficha=len(nos & estud), materias_com_ficha=len({seed[s]["subject"] for s in pub}),
                     etapas_topico_com_teoria=com, etapas_topico=len(topic_steps),
                     trilhas_publicaveis_criterio_minimo=pub_min, trilhas_completas=completa))
# por lote isolado (o que cada um sozinho acrescenta em nos)
so_lote = {}
base_nos = {node_of(s) for s in seed if lote[s] == "R0"}
for k in ORDEM[1:]:
    nn = {node_of(s) for s in seed if lote[s] == k and s in SOBREVIVE} - base_nos
    so_lote[k] = dict(nos_novos_vs_R0=len(nn & estud), materias=sorted({seed[s]["subject"] for s in seed if lote[s] == k}))

# ------------------------------------------------------------------ unidades editoriais
kids = defaultdict(list)
for i, t in T.items():
    if t["pai"]: kids[t["pai"]].append(i)
qown = {i: int(t["questoes_servíveis_proprias"]) for i, t in T.items()}


def unit_of(i):
    t = T[i]
    if t["titulo"].startswith("Questões complementares") and t["pai"]:
        return t["pai"], "complementar"
    if t["folha"] == "sim" and qown[i] == 0:
        return None, "sem_questoes"
    if t["folha"] == "sim" and qown[i] < MIN_Q_PROPRIO and t["pai"] and len(kids[t["pai"]]) >= 2:
        return t["pai"], "agrupada_no_pai"
    return i, "propria"


units = defaultdict(lambda: dict(membros=[], motivos=Counter()))
excluidos = Counter()
for i in estud:
    u, why = unit_of(i)
    if u is None:
        excluidos[why] += 1; continue
    units[u]["membros"].append(i); units[u]["motivos"][why] += 1
# no agregador estudavel que tambem e unidade de filhos agrupados: um so registro (chave = o proprio no)


def nfichas(q):
    return 1 if q < 60 else 2 if q < 150 else 3 if q < 300 else 4 if q < 500 else 5


urows, per_subj = [], defaultdict(Counter)
for u, d in units.items():
    t = T[u]; mem = set(d["membros"]) | {u}
    q = sum(qown[m] for m in mem)
    existentes = sorted({s for m in mem for s in by_node.get(m, []) if s in SOBREVIVE and seed[s]["kind"] == "ficha"})
    compl_exist = sorted({s for m in mem for s in by_node.get(m, []) if s in SOBREVIVE and seed[s]["kind"] != "ficha"})
    alvo_f = nfichas(q)
    novas = max(0, alvo_f - len(existentes))
    compl = 1 if (t["materia"] in MATH and q >= 40 and not any(seed[s]["kind"] == "exemplo_resolvido" for s in compl_exist)) else 0
    status = "lacuna" if not existentes and not compl_exist else "parcial" if novas else "coberta"
    urows.append([t["materia"], u, t["caminho"], len(mem), q, len(existentes), len(compl_exist), alvo_f, novas, compl, status,
                  ";".join(existentes + compl_exist)])
    ps = per_subj[t["materia"]]
    ps["unidades"] += 1; ps["q"] += q; ps["fichas_novas"] += novas; ps["compl_novos"] += compl; ps[status] += 1
    ps["fichas_existentes"] += len(existentes)
urows.sort(key=lambda r: (r[0], r[2]))
wcsv(os.path.join(HERE, "unidades_editoriais.csv"),
     ["materia", "unidade_no_id", "unidade_caminho", "n_nos", "questoes", "fichas_existentes(sobreviventes)", "complementos_existentes",
      "fichas_alvo", "fichas_novas", "exemplo_resolvido_novo", "status", "source_ids"], urows)

# ------------------------------------------------------------------ trilhas propostas
# cobertura das unidades de cada materia pelas trilhas existentes (no da etapa contem a unidade ou esta dentro dela)
def subtree(i):
    r = [i]
    for k in kids[i]: r += subtree(k)
    return r


u_nodes = {r[1]: set(subtree(r[1])) for r in urows}
cob_tr = defaultdict(set)
for t in tracks:
    for st_ in t["steps"]:
        if st_["kind"] not in ("mixed", "practice"): continue
        for n in st_["node_ids"]:
            sn = set(subtree(n))
            for u, ns in u_nodes.items():
                if n in ns or u in sn: cob_tr[T[u]["materia"]].add(u)
n_units = Counter(r[0] for r in urows)
cobertura_trilhas = {m: round(len(v) / n_units[m], 2) for m, v in cob_tr.items()}
tem_trilha = {m for m, f in cobertura_trilhas.items() if f >= .7}  # materia "com trilha" = >= 70% das unidades em trilha existente
slugs_existentes = {t["slug"] for t in tracks}
subjects = sorted({t["materia"] for t in topics})
U_by_subj = defaultdict(list)
for r in urows:
    U_by_subj[r[0]].append(r)
order = {i: n for n, i in enumerate(T)}  # ordem do catalogo (cache do banco)


def target(q): return 15 if q >= 40 else 10 if q >= 20 else 8


def agrupar(rs):
    """Unidades pequenas (< MIN_Q_ETAPA questoes) consecutivas da mesma materia viram uma etapa multi-no (learning_track_step_nodes)."""
    rs = sorted(rs, key=lambda r: (r[0], order[r[1]]))
    out, buf = [], []
    for r in rs:
        if r[4] >= MIN_Q_ETAPA:
            out.append(r); continue
        buf.append(r)
        if sum(x[4] for x in buf) >= MIN_Q_ETAPA or (buf and buf[0][0] != r[0]):
            out.append(juntar(buf)); buf = []
    if buf and sum(x[4] for x in buf) >= MIN_Q_ETAPA:
        out.append(juntar(buf))
    elif buf and out and out[-1][0] == buf[0][0]:
        out[-1] = juntar([out[-1]] + buf)
    return out


def juntar(b):
    if len(b) == 1: return b[0]
    return [b[0][0], ";".join(x[1] for x in b), " + ".join(x[2].split(" > ")[-1] for x in b), sum(x[3] for x in b), sum(x[4] for x in b),
            sum(x[5] for x in b), sum(x[6] for x in b), sum(x[7] for x in b), sum(x[8] for x in b), sum(x[9] for x in b),
            "lacuna" if all(x[10] == "lacuna" for x in b) else "parcial", ";".join(x[11] for x in b if x[11])]


def montar(slug, cat, sel, publico):
    sel = [r for r in sel if r[4] >= MIN_Q_ETAPA]
    sel.sort(key=lambda r: (r[0], order[r[1].split(";")[0]]))
    steps, pos, blk = [], 0, []
    g = 4
    for r in sel:
        pos += 1; nf = r[7]
        steps.append([slug, cat, publico, pos, "mixed", r[0], r[2], r[1], r[4], target(r[4]), nf, 8 * nf + math.ceil(target(r[4]) * 1.5)])
        blk.append(pos)
        if len(sel) > 5 and len(blk) == g:
            pos += 1; steps.append([slug, cat, publico, pos, "review", "", f"Revisao: etapas {blk[0]} a {blk[-1]}", "", "", 10, 0, 12]); blk = []
    if len(sel) <= 5 or len(blk) >= 2:
        a = blk[0] if blk else 1
        pos += 1; steps.append([slug, cat, publico, pos, "review", "", f"Revisao: etapas {a} a {pos-1}", "", "", 10, 0, 12])
    nq = 30 if len(sel) >= 12 else 20
    pos += 1; steps.append([slug, cat, publico, pos, "assessment", "", "Avaliacao final", "", "", nq, 0, 45 if nq == 30 else 30])
    return steps


PUB = {"Naturezas": "ENEM e vestibulares", "Exatas": "ENEM, vestibulares e concursos", "Humanas": "ENEM e vestibulares",
       "Linguagens": "ENEM e vestibulares", "Direito": "concursos", "TI": "concursos de TI",
       "Administracao/Contabilidade/Economia": "concursos", "Educacao": "concursos da educacao", "Saude": "concursos da saude",
       "Seguranca/Outros": "concursos"}
cats = {r["materia"]: r["categorias"] for r in rcsv("INVENTARIO_MATERIAS.csv")}


def cat_of(s):
    c = cats[s]
    if c == "n/d": return "enem" if area[s] in ("Naturezas", "Humanas", "Linguagens", "Exatas") else "concurso"
    return "concurso" if "Concursos" in c else "vestibular" if "Vestibulares" in c else "enem"


EXTENDER = {"dir_constitucional": "direito-constitucional-fundamentos"}  # trilha existente de materia unica com < 70% das unidades
MAX_TOPICOS = 14  # materias maiores ganham segunda trilha em onda posterior (unidades restantes)
trows, prop = [], {}
for s in subjects:
    if s in tem_trilha: continue
    allu = agrupar(U_by_subj[s])
    us = sorted(allu, key=lambda r: -r[4])[:MAX_TOPICOS]
    slug = s.replace("_", "-") + ("-enem" if cat_of(s) == "enem" else "-fundamentos")
    if slug in slugs_existentes: slug = s.replace("_", "-") + "-completa"
    if s in EXTENDER: slug = EXTENDER[s]  # extensao da trilha existente (mesmo slug, nova versao)
    st_ = montar(slug, cat_of(s), us, PUB[area[s]])
    trows += st_
    prop[slug] = dict(materia=s, etapas=len(st_), topicos=sum(1 for x in st_ if x[4] == "mixed"),
                      fichas=sum(x[10] for x in st_), minutos=sum(x[11] for x in st_),
                      fichas_novas=sum(r[8] for r in us if r[4] >= MIN_Q_ETAPA), questoes=sum(r[4] for r in us if r[4] >= MIN_Q_ETAPA),
                      categoria=cat_of(s), unidades_fora=len(allu) - len(us), etapas_multi_no=sum(1 for r in us if ";" in r[1]),
                      cobertura_trilhas_existentes=cobertura_trilhas.get(s, 0), extensao=s in EXTENDER)

# multidisciplinares: selecao inicial = k unidades de maior volume por materia (revisar pedagogicamente antes de publicar)
MULTI = [
    ("enem-ciencias-natureza", "enem", "ENEM - Ciencias da Natureza", [("fisica", 4), ("quimica", 4), ("biologia", 4)]),
    ("enem-matematica", "enem", "ENEM - Matematica e suas Tecnologias", [("matematica", 8), ("estatistica", 3), ("matematica_financeira", 1)]),
    ("enem-ciencias-humanas", "enem", "ENEM - Ciencias Humanas", [("historia", 4), ("geografia", 4), ("filosofia", 2), ("sociologia", 2)]),
    ("enem-linguagens", "enem", "ENEM - Linguagens e Codigos", [("portugues", 4), ("literatura", 3), ("ingles", 2), ("espanhol", 1), ("artes", 1), ("educacao_fisica", 1)]),
    ("enem-redacao", "enem", "ENEM - Redacao nota 1000 (base)", [("redacao", 8), ("portugues", 2)]),
    ("vestibular-tradicional-exatas", "vestibular", "Vestibular tradicional (Fuvest/Unicamp-tipo) - Exatas e Natureza", [("matematica", 5), ("fisica", 4), ("quimica", 3)]),
    ("vestibular-tradicional-humanas", "vestibular", "Vestibular tradicional - Humanas e Linguagens", [("historia", 4), ("geografia", 3), ("literatura", 4), ("portugues", 2)]),
    ("vestibular-federal-seriado", "vestibular", "Vestibular de federal (UFG/UnB-tipo) - revisao geral", [("matematica", 3), ("fisica", 2), ("quimica", 2), ("biologia", 2), ("historia", 2), ("geografia", 2)]),
    ("concurso-tribunais-tecnico", "concurso", "Concursos de tribunais - Tecnico/Analista judiciario", [("portugues", 3), ("dir_constitucional", 3), ("dir_administrativo", 3), ("dir_civil", 2), ("dir_proc_civil", 2), ("raciocinio_logico", 1), ("legislacao_especifica", 1)]),
    ("concurso-policial", "concurso", "Concursos policiais (PF/PRF/PC/PM)", [("portugues", 2), ("dir_penal", 3), ("dir_proc_penal", 3), ("dir_constitucional", 2), ("direitos_humanos", 2), ("criminologia", 2), ("legislacao_especifica", 1), ("informatica", 1)]),
    ("concurso-fiscal-controle", "concurso", "Concursos fiscais e de controle (Receita, TCs, CGU)", [("dir_tributario", 3), ("contabilidade_geral", 3), ("contabilidade_publica", 2), ("afo", 2), ("auditoria", 2), ("dir_financeiro", 2), ("governanca_controle", 1)]),
    ("concurso-bancario", "concurso", "Concursos bancarios (BB, CEF, BNB)", [("conhecimentos_bancarios", 4), ("matematica_financeira", 3), ("portugues", 2), ("informatica", 2), ("marketing", 2), ("etica_empresarial", 1)]),
    ("concurso-ti", "concurso", "Concursos de TI (analista/tecnico)", [("banco_dados", 3), ("redes", 2), ("engenharia_software", 2), ("logica_programacao", 2), ("seguranca_informacao", 2), ("governanca_ti", 2), ("sistemas_operacionais", 1)]),
    ("concurso-educacao-professor", "concurso", "Concursos da educacao (professor/pedagogo)", [("didatica", 2), ("pedagogia", 2), ("legislacao_educacional", 2), ("psicologia_educacao", 2), ("educacao_inclusiva", 2), ("gestao_escolar", 1)]),
    ("concurso-saude-sus", "concurso", "Concursos da saude (SUS) - base comum", [("saude_publica_sus", 3), ("portugues", 2), ("etica_servico_publico", 1), ("legislacao_especifica", 1)]),
    ("concurso-militar-carreiras", "concurso", "Carreiras militares (direito militar e base)", [("dir_militar", 4), ("dir_constitucional", 2), ("portugues", 2), ("dir_penal", 2)]),
]
multi = {}
for slug, cat, titulo, picks in MULTI:
    sel = []
    for s, k in picks:
        sel += sorted([r for r in agrupar(U_by_subj[s]) if r[4] >= MIN_Q_ETAPA], key=lambda r: -r[4])[:k]
    st_ = montar(slug, cat, sel, titulo)
    trows += st_
    multi[slug] = dict(titulo=titulo, categoria=cat, materias=[p[0] for p in picks], etapas=len(st_),
                       topicos=sum(1 for x in st_ if x[4] == "mixed"), fichas=sum(x[10] for x in st_),
                       fichas_novas=sum(r[8] for r in sel), minutos=sum(x[11] for x in st_), questoes=sum(r[4] for r in sel),
                       unidades_lacuna=sum(1 for r in sel if r[10] == "lacuna"))
wcsv(os.path.join(HERE, "trilhas_propostas.csv"),
     ["trilha", "categoria", "publico/titulo", "posicao", "tipo", "materia", "titulo_etapa(unidade)", "no_id", "questoes", "pratica_alvo",
      "fichas_alvo", "minutos"], trows)

# ------------------------------------------------------------------ numeros
tot_novas = sum(v["fichas_novas"] for v in per_subj.values())
tot_compl = sum(v["compl_novos"] for v in per_subj.values())
nums = dict(
    lotes={k: cnt[k] for k in LOTES}, lotes_nome=LOTES,
    divergencias_inventario=sum(1 for s in seed if lote[s] != inv[s]["lote_sugerido"][:2]),
    matriz_divergencia=dict(Counter(f"{inv[s]['lote_sugerido'][:2]}->{lote[s]}" for s in seed if lote[s] != inv[s]["lote_sugerido"][:2])),
    flags_190=dict(Counter(f.split("_")[0] if f.startswith("verificar_fonte") else f for s in seed if s not in final for f in flags(seed[s]))),
    flags_r0=dict(Counter(f.split("_")[0] if f.startswith("verificar_fonte") else f for s in final for f in flags(seed[s]))),
    sobreviventes=len(SOBREVIVE), descartadas_ou_fundidas=260 - len(SOBREVIVE) + sum(1 for s in seed if lote[s] == "R5" and s not in STRUCT),
    desbloqueio_cumulativo=desb, por_lote_isolado=so_lote,
    unidades=dict(total=len(units), excluidos=dict(excluidos), por_status=dict(Counter(r[10] for r in urows)),
                  fichas_novas=tot_novas, exemplos_novos=tot_compl,
                  fichas_existentes=sum(r[5] for r in urows)),
    por_materia={s: dict(v) for s, v in sorted(per_subj.items())},
    trilhas_por_materia=prop, trilhas_multi=multi, cobertura_trilhas_existentes=cobertura_trilhas,
)
# fundidas como secao (R5 nao-STRUCT) tambem deixam de ser ficha propria
nums["descartadas_ou_fundidas"] = len(gone) + sum(1 for s in seed if lote[s] == "R5" and s not in STRUCT)
with open(os.path.join(HERE, "plano_numeros.json"), "w", encoding="utf-8") as f:
    json.dump(nums, f, ensure_ascii=False, indent=1)

# auto-checagem
assert all(sum(1 for s in seed if lote[s] == k) == cnt[k] for k in LOTES)
assert all(T[node_of(s)]["materia"] == seed[s]["subject"] for s in seed), "no de outra materia"
assert sum(r[3] for r in urows) + sum(excluidos.values()) >= len(estud)
print(json.dumps({k: nums[k] for k in ("lotes", "divergencias_inventario", "matriz_divergencia", "flags_190", "flags_r0", "unidades")}, ensure_ascii=False))
for d in desb:
    print(d["lote"], d["fichas_publicaveis_acum"], "nos", d["nos_estudaveis_com_ficha"], "mat", d["materias_com_ficha"], "etapas", d["etapas_topico_com_teoria"], "/", d["etapas_topico"],
          "pub_min", len(d["trilhas_publicaveis_criterio_minimo"]), "completas", len(d["trilhas_completas"]))
