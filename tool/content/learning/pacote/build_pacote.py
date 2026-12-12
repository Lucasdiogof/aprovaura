#!/usr/bin/env python3
"""Pacote de trabalho de conteudo (teoria, flashcards, traducoes, trilhas) para sessoes independentes.

Uso: python build_pacote.py [--catalogo ARQ] [--saida DIR] [--base DIR] [--docs DIR|none] [--repo DIR|none]
                            [--congelar-lotes]
Antes: rodar export_catalog_snapshot.py (leitura de producao; NAO e chamado aqui) para atualizar o catalogo.
Este script so le arquivos locais (sem rede, sem banco, sem credenciais) e nao le o conteudo pedagogico das fichas:
so conta, compara e aplica regex de meta-texto. Mesma entrada -> mesma saida (gerado_em fica em out/_meta.json).

Fonte canonica das fichas (regra documentada, ver README_PACOTE.md):
  1. out/theory_seed_recuperado.json (= seed original 260 + recuperacao R0..R5, menos 37 aposentadas por fusao);
  2. + fichas 'nova' de recuperacao/R*/ (R6 e seguintes) cujo source_id nao esta no recuperado (corpo vem do .md ao lado);
  3. out/rec_aposentadas.json so serve para redirecionar etapas de trilha (aposentada -> alvo);
  4. out/theory_seed.json (260) e theory_seed_final.json (70) entram apenas na RECONCILIACAO com os documentos antigos.
Definicoes espelhadas de expansao/build_inventory.py (AREAS, MIN_Q_ESTUDAVEL: importadas) e de
expansao/plano_dados.py (META, nfichas, similaridade 0,85) e PLANO_EXPANSAO 3.1 (estudavel efetivo): ver constantes abaixo.
Diferenca documentada: build_inventory conta 917 estudaveis (toda folha); aqui vale o PLANO 3.1 (folha com >=1 questao
e fora de 'Questoes complementares', ou nao-folha com >= MIN_Q_ESTUDAVEL proprias, ou com ficha) = 895 com o seed de 260.
"""
import argparse, csv, difflib, glob, json, math, os, re, sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)  # tool/content/learning
sys.path.insert(0, os.path.join(L, "expansao"))
from build_inventory import AREAS, AREA_OF, MIN_Q_ESTUDAVEL  # noqa: E402  (nao duplicar a definicao)

# ----------------------------------------------------------------------------- parametros (todos ajustaveis)
SIM_TITULO = 0.85                    # espelho de plano_dados/PLANO 5 (Gate 0): similaridade de titulo = duplicata provavel
REFS_MIN = 1                         # referencias minimas para "referencias ok" (PLANO Gate 0 pede 2; ver metrica refs_lt2)
BATCH_MAX = 25                       # topicos por lote (maximo); subgrupos maiores sao divididos em partes iguais
BATCH_AGRUPA = True                  # materias pequenas da mesma area sao empacotadas num lote (ate BATCH_MAX)
PRIORIDADE_PCT = (1 / 3, 2 / 3)      # tercis do score (alta >= P67, media >= P33), como INVENTARIO_MATERIAS
CARDS_K, CARDS_MIN, CARDS_MAX = 8, 5, 40   # alvo de cards = clamp(round(questoes / K), MIN, MAX); regra explicita, nao dado medido
FRENTES = {"teoria": "T", "flashcards": "F"}
META = re.compile(r"REVIS[ÃA]O HUMANA|revisão por IA|conferir antes|WebFetch|Progressão:|## Conexões", re.I)  # = plano_dados.META; aplicada so a titulo+corpo (nas referencias "WebFetch" e metodo de verificacao)
CONTRATOS = ["schema_ficha_teorica.json", "schema_flashcard.json", "schema_traducao.json", "schema_trilha.json"]
# tipos sugeridos de flashcard: por materia (prioridade) ou por area. Sugestao, nao verdade pedagogica.
CARDS_KINDS_AREA = {
    "Exatas": ["formula", "aplicacao", "conceito"], "Naturezas": ["formula", "aplicacao", "conceito"],
    "Humanas": ["conceito", "causa_consequencia", "autor_obra"], "Linguagens": ["conceito", "regra", "exemplo"],
    "Direito": ["regra_dispositivo", "conceito", "excecao"], "Administracao/Contabilidade/Economia": ["conceito", "formula_ou_regra", "comparacao"],
    "TI": ["conceito", "sigla_protocolo", "comparacao"], "Educacao": ["conceito", "autor_teoria", "legislacao"],
    "Saude": ["conceito", "principio_diretriz", "sigla"], "Seguranca/Outros": ["conceito", "regra_dispositivo", "sigla"]}
CARDS_KINDS_SUBJECT = {
    "historia": ["data_fato", "causa_consequencia", "personagem_conceito"], "geografia": ["conceito", "localizacao", "dados"],
    "ingles": ["vocabulario", "regra_gramatical", "falso_cognato"], "espanhol": ["vocabulario", "regra_gramatical", "falso_cognato"],
    "portugues": ["regra", "exemplo", "excecao"], "literatura": ["autor_obra", "periodo_caracteristica", "conceito"]}
SUBJ_ORDER = {s: i for i, s in enumerate(s for v in AREAS.values() for s in v.split())}
AREA_ORDER = {a: i for i, a in enumerate(AREAS)}


def jload(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def jdump(p, o):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(o, f, ensure_ascii=False, indent=1, sort_keys=False)
        f.write("\n")


def nfichas(q):  # = plano_dados.nfichas (alvo de fichas por faixa de questoes)
    return 1 if q < 60 else 2 if q < 150 else 3 if q < 300 else 4 if q < 500 else 5


def cards_alvo(q):
    return max(CARDS_MIN, min(CARDS_MAX, round(q / CARDS_K)))


def tercis(scores):
    pos = sorted(s for s in scores if s > 0)
    if not pos:
        return 0, 0
    return pos[int(len(pos) * PRIORIDADE_PCT[0])], pos[min(len(pos) - 1, int(len(pos) * PRIORIDADE_PCT[1]))]


def prio(score, p33, p67):
    return "alta" if score > 0 and score >= p67 else "media" if score > 0 and score >= p33 else "baixa"


# ----------------------------------------------------------------------------- catalogo
class Catalogo:
    def __init__(self, path):
        d = jload(path)
        self.meta = {k: v for k, v in d.items() if k != "nodes"}
        self.nodes = d["nodes"]
        self.N = {n["id"]: n for n in self.nodes}
        self.kids = defaultdict(list)
        for n in self.nodes:
            if n["parent_id"]:
                self.kids[n["parent_id"]].append(n["id"])
        self.subjects = sorted({n["subject"] for n in self.nodes}, key=lambda s: (SUBJ_ORDER.get(s, 10 ** 6), s))
        self.sub_titles = d.get("subject_titles") or {}
        self._sub = {}

    def area(self, s):
        return AREA_OF.get(s, "Outros")

    def path_ids(self, i):
        p = []
        while i:
            p.append(i); i = self.N[i]["parent_id"]
        return p[::-1]

    def caminho(self, i):
        return " > ".join(self.N[j]["title"] for j in self.path_ids(i))

    def ordem(self, i):  # chave de ordem curricular: ordem_index/titulo/id de cada ancestral
        return tuple((self.N[j]["order_index"], self.N[j]["title"], j) for j in self.path_ids(i))

    def subarvore_q(self, i):
        if i not in self._sub:
            self._sub[i] = self.N[i]["questions_total"] + sum(self.subarvore_q(k) for k in self.kids[i])
        return self._sub[i]

    def estudavel(self, i, tem_ficha):
        n = self.N[i]
        folha = not self.kids[i]
        q = n["questions_total"]
        deposito = n["title"].startswith("Questões complementares") and n["parent_id"]
        return (folha and q >= 1 and not deposito) or (not folha and q >= MIN_Q_ESTUDAVEL) or tem_ficha


# ----------------------------------------------------------------------------- fichas
def ler_md(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def carregar_fichas(base):
    """Devolve (fichas{id:dict normalizado}, aposentadas{id:alvo}, info). Regra canonica no docstring."""
    out = os.path.join(base, "out")
    rec_p = os.path.join(out, "theory_seed_recuperado.json")
    info = {"fonte_base": "out/theory_seed_recuperado.json" if os.path.exists(rec_p) else "out/theory_seed.json (recuperado ausente)"}
    base_list = jload(rec_p if os.path.exists(rec_p) else os.path.join(out, "theory_seed.json"))
    F = {}
    for x in base_list:
        F[x["source_id"]] = {
            "source_id": x["source_id"], "slug": x.get("slug"), "subject": x.get("subject"), "kind": x.get("kind"),
            "level": x.get("level"), "title": x.get("title", ""), "catalog_node_id": x.get("catalog_node_id"),
            "review_state": x.get("review_state"), "requires_human_review": bool(x.get("requires_human_review")),
            "publishability": x.get("publishability"), "published": bool(x.get("published")),
            "publishability_reasons": list(x.get("publishability_reasons") or []),
            "verificar_fonte": list((x.get("review") or {}).get("verificar_fonte") or []),
            "human": bool((x.get("review") or {}).get("reviewed_by_human")),
            "references": x.get("references") or [], "word_count": x.get("word_count") or 0,
            "translations": x.get("translations") or x.get("i18n") or {},
            "meta_texto": bool(META.search(x.get("title", "") + x.get("body_md", ""))),
            "origem": "recuperado" if "recuperado" in info["fonte_base"] else "seed_original"}
    novas, por_id = 0, defaultdict(list)
    for f in sorted(glob.glob(os.path.join(base, "recuperacao", "R*", "*.json"))):
        r = jload(f)
        if not isinstance(r, dict) or r.get("schema") != "rec/1":
            continue
        por_id[r["source_id"]].append(os.path.basename(os.path.dirname(f)))
        if r.get("acao") != "nova" or r["source_id"] in F:
            continue
        fi, rv = r["ficha"], r.get("revisao") or {}
        body = ler_md(os.path.join(os.path.dirname(f), fi.get("body_md_arquivo", "")))
        F[r["source_id"]] = {
            "source_id": r["source_id"], "slug": fi.get("slug"), "subject": fi.get("subject"), "kind": fi.get("kind"),
            "level": fi.get("level"), "title": fi.get("title", ""), "catalog_node_id": fi.get("catalog_node_id"),
            "review_state": rv.get("estado"), "requires_human_review": not rv.get("humana"), "publishability": "revisao_humana_pendente",
            "published": False, "publishability_reasons": list(rv.get("pendencias") or []), "verificar_fonte": [],
            "human": bool(rv.get("humana")), "references": fi.get("references") or [],
            "word_count": len(re.findall(r"\w+", body)), "translations": fi.get("translations") or {},
            "meta_texto": bool(META.search(fi.get("title", "") + body)),
            "origem": "recuperacao/" + os.path.basename(os.path.dirname(f))}
        novas += 1
    info["fichas_novas_de_recuperacao"] = novas
    info["source_id_em_varios_arquivos_R"] = {k: v for k, v in sorted(por_id.items()) if len(v) > 1}
    ap_p = os.path.join(out, "rec_aposentadas.json")
    apos = {a["source_id"]: a.get("alvo") for a in jload(ap_p)} if os.path.exists(ap_p) else {}
    info["aposentadas"] = len(apos)
    info["aposentadas_ainda_no_canonico"] = sorted(set(apos) & set(F))
    return F, apos, info


def refs_ok(f):
    r = f["references"]
    return len(r) >= REFS_MIN and any(x.get("url") or x.get("isbn") for x in r)


def elegivel(f):
    return (f["review_state"] in ("revisada_ia", "aprovada") and not f["requires_human_review"]
            and not f["verificar_fonte"] and refs_ok(f))


def faltas(f):
    m = []
    if f["review_state"] not in ("revisada_ia", "aprovada"): m.append(f"estado {f['review_state']}: falta revisao IA/aprovacao")
    if f["requires_human_review"] or not f["human"]: m.append("revisao humana pendente")
    if f["verificar_fonte"]: m.append(f"verificar_fonte aberto ({len(f['verificar_fonte'])})")
    if not f["references"]: m.append("sem referencias")
    elif not any(x.get("url") or x.get("isbn") for x in f["references"]): m.append("referencias sem URL/ISBN")
    elif len(f["references"]) < REFS_MIN: m.append("referencias insuficientes")
    if f["meta_texto"]: m.append("texto-meta no corpo/titulo/referencias")
    if not f["catalog_node_id"]: m.append("sem catalog_node_id")
    return m


def duplicadas(F):
    pares, vistos = [], set()
    por = defaultdict(list)
    for sid in sorted(F):
        f = F[sid]
        if f["catalog_node_id"]:
            por[(f["catalog_node_id"], f["kind"])].append(sid)
    for (nid, kind), ids in sorted(por.items()):
        for i, a in enumerate(ids):
            for b in ids[i + 1:]:
                r = difflib.SequenceMatcher(None, F[a]["title"].lower(), F[b]["title"].lower()).ratio()
                pares.append({"a": a, "b": b, "motivo": "mesmo_no_e_tipo", "no": nid, "tipo": kind, "similaridade_titulo": round(r, 3)})
                vistos.add((a, b))
    sub = defaultdict(list)
    for sid in sorted(F):
        sub[F[sid]["subject"]].append(sid)
    for s, ids in sorted(sub.items(), key=lambda kv: str(kv[0])):
        for i, a in enumerate(ids):
            for b in ids[i + 1:]:
                if (a, b) in vistos: continue
                r = difflib.SequenceMatcher(None, F[a]["title"].lower(), F[b]["title"].lower()).ratio()
                if r >= SIM_TITULO:
                    pares.append({"a": a, "b": b, "motivo": "titulo_similar", "materia": s, "similaridade_titulo": round(r, 3)})
    return pares


# ----------------------------------------------------------------------------- trilhas
def analisar_trilhas(tracks, F, apos, cat):
    def resolve(sid):
        if sid in F: return sid, None
        if apos.get(sid) in F: return apos[sid], sid
        return None, sid
    res, subj_trilha = [], defaultdict(set)
    por_tipo = Counter()
    for t in tracks:
        mixed_falta, so_pratica, sem_q, insuf = [], [], [], []
        for s in t["steps"]:
            por_tipo[s["kind"]] += 1
            if s["kind"] in ("mixed", "practice"):
                for n in s["node_ids"]:
                    if n in cat.N: subj_trilha[cat.N[n]["subject"]].add(t["slug"])
            qs = sum(cat.subarvore_q(n) for n in s["node_ids"] if n in cat.N)
            base = {"position": s["position"], "title": s["title"], "node_ids": s["node_ids"]}
            if s["kind"] in ("mixed", "practice") and qs == 0: sem_q.append(base)
            elif s["kind"] in ("mixed", "practice") and qs < s.get("practice_target", 0):
                insuf.append(dict(base, questoes=qs, practice_target=s["practice_target"]))
            if s["kind"] == "practice":
                so_pratica.append(dict(base, motivo=(s.get("config") or {}).get("reason", "sem_ficha_mapeada")))
            if s["kind"] == "mixed":
                fs = []
                for sid in s["sheet_source_ids"]:
                    cid, orig = resolve(sid)
                    f = F.get(cid)
                    fs.append({"source_id": sid, "resolvida_para": cid if cid != sid else None,
                               "estado": f["review_state"] if f else "inexistente", "publicada": bool(f and f["published"])})
                ok = any(x["estado"] == "aprovada" and x["publicada"] for x in fs)
                if not ok:
                    mixed_falta.append(dict(base, fichas=fs, falta="sem ficha mapeada" if not fs else "nenhuma ficha aprovada e publicada"))
        n_mixed = sum(1 for s in t["steps"] if s["kind"] == "mixed")
        res.append({"slug": t["slug"], "status": t.get("status"), "category": t.get("category"), "subjects": t["subjects"],
                    "etapas": len(t["steps"]), "etapas_mixed": n_mixed,
                    "d3_incompleta": not t["steps"] or bool(mixed_falta),
                    "d3_vacuamente_completa": bool(t["steps"]) and n_mixed == 0,
                    "etapas_mixed_sem_ficha_aprovada": mixed_falta, "etapas_so_pratica": so_pratica,
                    "etapas_sem_questoes": sem_q, "etapas_questoes_insuficientes": insuf,
                    "traducoes": sorted((t.get("translations") or {}).keys())})
    return res, por_tipo, subj_trilha


# ----------------------------------------------------------------------------- lotes
def chunks_area(cat, nos):
    """nos: ids na ordem canonica (area, materia, ordem curricular). Devolve lista de listas (membros de cada lote)."""
    por_sub = defaultdict(list)
    for i in nos:
        por_sub[cat.N[i]["subject"]].append(i)
    out, buf, buf_area = [], [], None
    def flush():
        nonlocal buf
        if buf: out.append(buf); buf = []
    for s in sorted(por_sub, key=lambda s: (AREA_ORDER.get(cat.area(s), 99), SUBJ_ORDER.get(s, 10 ** 6), s)):
        ids, a = por_sub[s], cat.area(s)
        if a != buf_area: flush(); buf_area = a
        k = math.ceil(len(ids) / BATCH_MAX)
        if k > 1:
            flush()
            sz, rem, pos = len(ids) // k, len(ids) % k, 0
            for j in range(k):
                n = sz + (1 if j < rem else 0)
                out.append(ids[pos:pos + n]); pos += n
        elif BATCH_AGRUPA and len(buf) + len(ids) <= BATCH_MAX:
            buf += ids
        else:
            flush(); buf = list(ids) if BATCH_AGRUPA else []
            if not BATCH_AGRUPA: out.append(ids)
    flush()
    return out


def montar_lotes(cat, universo, congelados, P):
    """universo: ids de topicos da frente. Devolve {batch_id: {'membros': [...], 'congelado': bool}} (estavel, ver README)."""
    ordem = sorted(universo, key=lambda i: (AREA_ORDER.get(cat.area(cat.N[i]["subject"]), 99),
                                            SUBJ_ORDER.get(cat.N[i]["subject"], 10 ** 6), cat.N[i]["subject"], cat.ordem(i)))
    lotes, usados = {}, set()
    for bid, d in sorted(congelados.items()):
        m = [i for i in d["membros"] if i in cat.N]
        lotes[bid] = {"membros": m, "congelado": True}; usados |= set(d["membros"])
    resto = [i for i in ordem if i not in usados]
    cont = defaultdict(int)
    for bid in lotes:
        pre, _, nn = bid.rpartition("-")
        cont[pre] = max(cont[pre], int(nn))
    for ch in chunks_area(cat, resto):
        pre = f"{P}-{cat.N[ch[0]]['subject']}"
        cont[pre] += 1
        lotes[f"{pre}-{cont[pre]:02d}"] = {"membros": ch, "congelado": False}
    return lotes


# ----------------------------------------------------------------------------- principal
def construir(a):
    cat = Catalogo(a.catalogo)
    F, apos, info = carregar_fichas(a.base)
    tracks = jload(os.path.join(a.base, "trails", "out", "tracks_seed.json"))["tracks"]
    semnode = sorted(s for s, f in F.items() if not f["catalog_node_id"])
    fora = sorted(s for s, f in F.items() if f["catalog_node_id"] and f["catalog_node_id"] not in cat.N)
    # "Questoes complementares" (deposito) nao e topico: dobra no pai, como plano_dados.unit_of; o pai vira topico
    dep_of = {i: n["parent_id"] for i, n in cat.N.items() if n["title"].startswith("Questões complementares") and n["parent_id"]}
    deps = defaultdict(list)
    for d, p in sorted(dep_of.items()):
        deps[p].append(d)
    por_no = defaultdict(list)
    for sid in sorted(F):
        if F[sid]["catalog_node_id"] in cat.N:
            por_no[dep_of.get(F[sid]["catalog_node_id"], F[sid]["catalog_node_id"])].append(sid)

    est = sorted({i for i in cat.N if i not in dep_of and cat.estudavel(i, i in por_no)} | set(deps),
                 key=lambda i: (cat.area(cat.N[i]["subject"]), cat.N[i]["subject"], cat.ordem(i)))
    qef = {i: cat.N[i]["questions_total"] + sum(cat.N[d]["questions_total"] for d in deps.get(i, [])) for i in est}
    def cats_cont(i):  # categorias REAIS: contagem de questoes servíveis por categoria no no (+ nos complementares dobrados)
        out = Counter()
        for j in [i] + deps.get(i, []):
            out.update(cat.N[j].get("question_categories") or {})
        return dict(sorted(out.items()))
    def cats_q(i): return sorted(cats_cont(i))
    def dif(i):
        out = Counter()
        for j in [i] + deps.get(i, []):
            out.update(cat.N[j]["questions_by_difficulty"])
        return dict(sorted(out.items()))
    lac_t = [i for i in est if i not in por_no]
    flash_univ = [i for i in est if qef[i] >= 1]

    # prioridade (por frente): score = questoes proprias x lacuna(1); topico coberto nao tem prioridade
    score = dict(qef)
    p33, p67 = tercis([score[i] for i in lac_t])
    pf33, pf67 = tercis([score[i] for i in flash_univ])

    def registro(i, frente, batch_id):
        n = cat.N[i]; pai = n["parent_id"]; s = n["subject"]
        rel = list(por_no.get(i, [])) + (list(por_no.get(pai, [])) if pai else [])
        qd = dif(i)
        dom = max((k for k in qd if k and qd[k]), key=lambda k: (qd[k], k), default=None)
        r = {"catalog_node_id": i, "subject": s, "subject_title": cat.sub_titles.get(s), "area": cat.area(s),
             "node_title": n["title"], "parent_id": pai, "parent_title": cat.N[pai]["title"] if pai else None,
             "curricular_path": cat.caminho(i), "categories": cats_q(i), "categories_questoes": cats_cont(i), "categories_catalogo": n["categories"],
             "questions_total": qef[i],
             "questions_total_proprio": n["questions_total"], "nos_complementares": deps.get(i, []),
             "questions_by_difficulty": qd, "difficulty_dominante": dom, "related_sheet_ids": rel,
             "priority": prio(score[i], p33, p67) if frente == "teoria" else prio(score[i], pf33, pf67),
             "priority_score": score[i], "batch_id": batch_id}
        if frente == "teoria":
            r["alvo_fichas"] = nfichas(qef[i])
        else:
            r.update(alvo_cards=cards_alvo(qef[i]), flashcards_existentes=0,
                     kinds_sugeridos=CARDS_KINDS_SUBJECT.get(s) or CARDS_KINDS_AREA.get(cat.area(s), ["conceito", "definicao", "comparacao"]))
        return r

    # lotes (congelados opcionais)
    cong_p = os.path.join(a.saida, "work", "lotes", "_congelados.json")
    cong = jload(cong_p) if os.path.exists(cong_p) else {}
    lotes_f, indice, regs_f = {}, [], {}
    for frente, P in FRENTES.items():
        univ = est if frente == "teoria" else flash_univ
        L_ = montar_lotes(cat, univ, cong.get(frente) or {}, P)
        lac = set(lac_t) if frente == "teoria" else set(flash_univ)  # flashcards_existentes = 0 em todos
        lotes_f[frente] = {}
        for bid, d in L_.items():
            nos = [i for i in d["membros"] if i in lac]
            if nos:
                lotes_f[frente][bid] = {"nos": nos, "membros": d["membros"], "congelado": d["congelado"]}
    flat = {f: {i for d in lotes_f[f].values() for i in d["nos"]} for f in lotes_f}
    # prioridade por lote: soma dos scores, tercis entre lotes
    bscore = {(f, b): sum(score[i] for i in d["nos"]) for f in lotes_f for b, d in lotes_f[f].items()}
    for f in lotes_f:
        b33, b67 = tercis([v for (ff, _), v in bscore.items() if ff == f])
        for b, d in sorted(lotes_f[f].items(), key=lambda kv: (-bscore[(f, kv[0])], kv[0])):
            regs = [registro(i, f, b) for i in d["nos"]]
            subs = sorted({r["subject"] for r in regs}, key=lambda s: (SUBJ_ORDER.get(s, 10 ** 6), s))
            un = sum(r["alvo_fichas" if f == "teoria" else "alvo_cards"] for r in regs)
            ent = {"batch_id": b, "frente": f, "materias": subs, "areas": sorted({cat.area(s) for s in subs}),
                   "n_topicos": len(regs), "no_ids": d["nos"], "prioridade": prio(bscore[(f, b)], b33, b67),
                   "prioridade_score": bscore[(f, b)], "unidades_estimadas": un,
                   "unidade": "fichas" if f == "teoria" else "cards", "congelado": d["congelado"],
                   "arquivo": f"lotes/{f}_{b}.json"}
            indice.append(ent)
            regs_f.setdefault(f, {})[b] = (ent, regs)
    indice.sort(key=lambda e: (e["frente"], -e["prioridade_score"], e["batch_id"]))
    return dict(qef=qef, dep_of=dep_of, cat=cat, F=F, apos=apos, info=info, tracks=tracks, semnode=semnode, fora=fora, por_no=por_no, est=est,
                lac_t=lac_t, flash_univ=flash_univ, score=score, indice=indice, regs_f=regs_f, registro=registro,
                p=(p33, p67), cong=cong, lotes_f=lotes_f)


def detectar_flashcards(repo):
    hits = []
    if repo:
        for sub in ("lib", "supabase"):
            for dp, _, fs in os.walk(os.path.join(repo, sub)):
                for fn in sorted(fs):
                    if fn.endswith((".dart", ".sql", ".ts", ".json", ".py")):
                        p = os.path.join(dp, fn)
                        try:
                            if os.path.getsize(p) < 3_000_000 and re.search("flash_?card", ler_md(p), re.I):
                                hits.append(os.path.relpath(p, repo).replace(os.sep, "/"))
                        except OSError:
                            pass
    return sorted(hits)


def doc_claims(docs, M):
    """Compara numeros citados nos documentos antigos com os medidos. (doc, afirmacao, regex, medido, explicacao)."""
    if not docs or not os.path.isdir(docs):
        return []
    D = [("learning/COBERTURA.md", "fichas (seed recuperado)", r"^(\d+) fichas;", M["fichas_total"], "inclui R6 (+27 novas) ao canonico; o doc cobre so o recuperado"),
         ("learning/COBERTURA.md", "materias com ficha", r"(\d+)/82 mat", M["materias_com_ficha"], "as fichas novas R6 cobrem as materias que antes ficavam sem ficha"),
         ("learning/COBERTURA.md", "nos com ficha", r"nós com ficha: (\d+)/998", M["nos_com_ficha"], "R6 adiciona nos; doc anterior a R6"),
         ("learning/expansao/PAINEL.md", "fichas no seed recuperado", r"^(\d+) fichas em", M["fichas_total"], "idem: canonico = recuperado + R6"),
         ("learning/expansao/PAINEL.md", "fichas revisada_ia", r"revisada_ia: (\d+)", M["estado_revisada_ia"], "R6 entra como rascunho; estado vem do campo review_state"),
         ("learning/expansao/RESUMO.md", "fichas (seed original)", r"Fichas: \*\*(\d+)\*\*", M["fichas_total"], "RESUMO e anterior a recuperacao: 260 originais; 37 aposentadas por fusao; +27 R6"),
         ("learning/expansao/RESUMO.md", "nos estudaveis", r"nos estudaveis: \*\*(\d+)\*\*", M["estudaveis"], "RESUMO conta toda folha (917); PLANO 3.1 chega a 895 contando os 23 depositos 'Questoes complementares' como topicos; aqui eles sao dobrados no pai (ver regra_estudavel)"),
         ("learning/expansao/RESUMO.md", "questoes servíveis", r"Questoes servíveis: \*\*(\d+)\*\*", M["questoes_total"], "soma de questions_total do snapshot atual do catalogo"),
         ("learning/expansao/RESUMO.md", "materias sem trilha", r"Materias sem trilha \((\d+) de 82\)", M["materias_sem_trilha"], "mesma regra (etapas mixed/practice); diferenca = catalogo/trilhas novos"),
         ("learning/TRILHAS_STATUS.md", "trilhas definidas", r"\*\*(\d+) trilhas definidas\*\*", M["trilhas"], "confere se igual"),
         ("learning/TRILHAS_STATUS.md", "etapas", r"\*\*(\d+) etapas\*\*", M["etapas"], "confere se igual"),
         ("learning/TRILHAS_STATUS.md", "etapas de teoria (mixed)", r"Etapas de teoria: (\d+)", M["etapas_mixed"], "confere se igual"),
         ("learning/DEPENDENCIAS_TRILHAS.md", "trilhas publicaveis pela D3", r"publicáveis pela D3: (\d+)", M["trilhas_d3_vacuas"], "o doc conta a trilha sem etapa mixed (vacuamente completa); inventario trata so as de fato incompletas"),
         ("learning/PENDENCIAS.md", "materias sem nenhuma ficha", r"(\d+) sem nenhuma ficha", M["materias_sem_ficha"], "doc anterior a R6: as 27 fichas novas cobrem as 7 materias que estavam sem ficha"),
         ("learning/PENDENCIAS.md", "topicos-folha", r"(\d+) tópicos-folha", M["folhas"], "contagem de nos sem filhos no snapshot"),
         ("learning/expansao/PLANO_EXPANSAO.md", "estudaveis efetivos", r"= \*\*(\d+) efetivos\*\*", M["estudaveis"], "o PLANO conta os 23 depositos 'Questoes complementares' como topicos; aqui sao dobrados no pai e os nos com ficha mudaram (recuperacao + R6)"),
         ("content/TEORIA_STATUS.md", "fichas (pipeline antigo)", r"Fichas: \*\*(\d+)\*\*", M["fichas_total"], "pipeline paralelo antigo em docs/content (260, 15 trilhas); nao e a fonte canonica atual"),
         ("content/TEORIA_STATUS.md", "trilhas (pipeline antigo)", r"Trilhas: \*\*(\d+)\*\*", M["trilhas"], "idem: 15 trilhas la, 14 em tracks_seed.json")]
    out = []
    for doc, claim, rx, med, expl in D:
        p = os.path.join(docs, *doc.split("/"))
        val = None
        if os.path.exists(p):
            m = re.search(rx, ler_md(p), re.M)
            val = int(m.group(1)) if m else None
        out.append({"documento": doc, "afirmacao": claim, "valor_documentado": val, "valor_medido": med,
                    "confere": val == med, "explicacao": "confere" if val == med else expl})
    return out


def escrever(a, R):
    cat, F, tracks = R["cat"], R["F"], R["tracks"]
    O, W = a.saida, os.path.join(a.saida, "work")
    ests = Counter(f["review_state"] for f in F.values())
    tipos = Counter(f["kind"] for f in F.values())
    por_materia = Counter(f["subject"] for f in F.values())
    elegiveis = sorted(s for s, f in F.items() if elegivel(f))
    pend_ed = sorted(s for s, f in F.items() if f["verificar_fonte"] or f["meta_texto"] or f["publishability_reasons"])
    dup = duplicadas(F)
    tr, por_tipo_et, subj_trilha = analisar_trilhas(tracks, F, R["apos"], cat)
    sem_trilha = [s for s in cat.subjects if s not in subj_trilha]
    mat_sem_ficha = [s for s in cat.subjects if not por_materia.get(s)]
    est_sem_teoria = R["lac_t"]
    trad = {l: sum(1 for f in F.values() if (f["translations"] or {}).get(l)) for l in ("en", "es")}
    flash_hits = detectar_flashcards(a.repo)
    n_folhas = sum(1 for i in cat.N if not cat.kids[i])
    d3_inc = [t for t in tr if t["d3_incompleta"]]
    M = dict(fichas_total=len(F), materias_com_ficha=len(cat.subjects) - len(mat_sem_ficha), nos_com_ficha=len(R["por_no"]),
             estado_revisada_ia=ests.get("revisada_ia", 0), estudaveis=len(R["est"]), questoes_total=sum(n["questions_total"] for n in cat.nodes),
             materias_sem_trilha=len(sem_trilha), trilhas=len(tr), etapas=sum(t["etapas"] for t in tr), etapas_mixed=sum(t["etapas_mixed"] for t in tr),
             trilhas_d3_vacuas=sum(1 for t in tr if t["d3_vacuamente_completa"]), materias_sem_ficha=len(mat_sem_ficha), folhas=n_folhas)
    recon = doc_claims(a.docs, M)
    # ---- inventario.json
    inv = {
        "catalogo": {"gerado_em_snapshot": cat.meta.get("gerado_em"), "materias": len(cat.subjects), "nos": len(cat.nodes), "folhas": n_folhas,
                     "questoes_servíveis_total": M["questoes_total"], "topicos_estudaveis": len(R["est"]),
                     "regra_estudavel": f"PLANO 3.1: folha com >=1 questao fora de 'Questoes complementares'; nao-folha com >={MIN_Q_ESTUDAVEL} proprias; ou com ficha; mais o pai de cada 'Questoes complementares' (dobradas nele)",
                     "questoes_em_topicos": sum(R["qef"].values()), "questoes_fora_de_topicos": M["questoes_total"] - sum(R["qef"].values()),
                     "nos_complementares_dobrados": len(R["dep_of"])},
        "fichas": {"fonte_canonica": R["info"], "total": len(F), "por_estado": dict(sorted(ests.items(), key=lambda kv: str(kv[0]))),
                   "por_tipo": dict(sorted(tipos.items())), "por_materia": dict(sorted(por_materia.items())),
                   "por_topico": {k: v for k, v in sorted(R["por_no"].items())},
                   "publicadas": sum(1 for f in F.values() if f["published"]), "aprovadas_por_humano": sum(1 for f in F.values() if f["human"]),
                   "sem_catalog_node_id": R["semnode"], "com_no_inexistente_no_catalogo": R["fora"],
                   "sem_referencias": sorted(s for s, f in F.items() if not f["references"]),
                   "refs_sem_url": sorted(s for s, f in F.items() if f["references"] and not any(x.get("url") for x in f["references"])),
                   "refs_menos_de_2": sum(1 for f in F.values() if len(f["references"]) < 2),
                   "aguardando_revisao_humana": sum(1 for f in F.values() if f["requires_human_review"]),
                   "com_verificar_fonte_aberto": sorted(s for s, f in F.items() if f["verificar_fonte"]),
                   "com_texto_meta": sorted(s for s, f in F.items() if f["meta_texto"]),
                   "com_pendencia_editorial": len(pend_ed),
                   "elegiveis_para_publicacao": len(elegiveis), "elegiveis_ids": elegiveis,
                   "regra_elegivel": f"review_state in (revisada_ia, aprovada) e requires_human_review=false e sem verificar_fonte e >={REFS_MIN} referencia(s) com url/isbn",
                   "duplicadas": {"pares": dup, "n_mesmo_no_tipo": sum(1 for d in dup if d["motivo"] == "mesmo_no_e_tipo"),
                                  "n_titulo_similar": sum(1 for d in dup if d["motivo"] == "titulo_similar"), "limiar_similaridade": SIM_TITULO}},
        "teoria": {"topicos_estudaveis": len(R["est"]), "topicos_sem_teoria": len(est_sem_teoria), "materias_sem_ficha": mat_sem_ficha,
                   "topicos_com_ficha": len(R["est"]) - len(est_sem_teoria), "questoes_nos_topicos_sem_teoria": sum(R["score"][i] for i in est_sem_teoria)},
        "traducoes": {"fichas_com_en": trad["en"], "fichas_com_es": trad["es"],
                      "fichas_elegiveis_sem_en": sum(1 for s in elegiveis if not F[s]["translations"].get("en")),
                      "fichas_elegiveis_sem_es": sum(1 for s in elegiveis if not F[s]["translations"].get("es")),
                      "nota": "nenhum arquivo de ficha traz traducao (campos translations/i18n ausentes); a tabela theory_sheet_translations existe so como migration",
                      "trilhas_com_traducao": {l: sum(1 for t in tr if l in t["traducoes"]) for l in ("en", "es")},
                      "catalogo_com_i18n": {l: sum(1 for n in cat.nodes if (n.get("i18n") or {}).get(l)) for l in ("en", "es")}},
        "trilhas": {"total": len(tr), "etapas": M["etapas"], "etapas_por_tipo": dict(sorted(por_tipo_et.items())),
                    "d3_incompletas": [t["slug"] for t in d3_inc], "d3_vacuamente_completas": [t["slug"] for t in tr if t["d3_vacuamente_completa"]],
                    "etapas_mixed_sem_ficha_aprovada": sum(len(t["etapas_mixed_sem_ficha_aprovada"]) for t in tr),
                    "etapas_so_pratica": sum(len(t["etapas_so_pratica"]) for t in tr),
                    "materias_sem_trilha": sem_trilha, "regra_d3": "docs/learning/CONTRATOS.md: cada etapa mixed precisa de >=1 ficha aprovada E publicada; trilha sem etapas e incompleta"},
        "flashcards": {"estrutura": "inexistente" if not flash_hits else "indicios", "existentes": 0, "arquivos_com_indicio": flash_hits,
                       "topicos_com_questoes_alvo_de_deck": len(R["flash_univ"]),
                       "regra_alvo_cards": f"clamp(round(questoes/{CARDS_K}), {CARDS_MIN}, {CARDS_MAX})",
                       "cards_alvo_total": sum(cards_alvo(R["score"][i]) for i in R["flash_univ"])},
        "lotes": {f: sum(1 for e in R["indice"] if e["frente"] == f) for f in FRENTES},
        "reconciliacao": recon}
    jdump(os.path.join(O, "inventario.json"), inv)
    jdump(os.path.join(O, "_meta.json"), {"gerado_em": a.agora, "catalogo": cat.meta, "script": "build_pacote.py"})
    # ---- INVENTARIO.md
    def tab(h, rows):
        return "\n".join(["| " + " | ".join(h) + " |", "|" + "---|" * len(h)] + ["| " + " | ".join(str(c).replace("|", "/") for c in r) + " |" for r in rows])
    X = inv
    md = ["# Inventario do pacote de conteudo", "",
          "Gerado por `tool/content/learning/pacote/build_pacote.py` a partir dos arquivos existentes (sem banco/rede). Data de geracao em `_meta.json`.", "",
          "## Catalogo e topicos", "",
          f"- Materias: **{X['catalogo']['materias']}**; nos: **{X['catalogo']['nos']}** ({X['catalogo']['folhas']} folhas); questoes servíveis: **{X['catalogo']['questoes_servíveis_total']}**.",
          f"- Topicos estudaveis (regra: {X['catalogo']['regra_estudavel']}): **{X['catalogo']['topicos_estudaveis']}**; sem nenhuma ficha: **{X['teoria']['topicos_sem_teoria']}** ({X['teoria']['questoes_nos_topicos_sem_teoria']} questoes).",
          f"- Materias sem nenhuma ficha ({len(mat_sem_ficha)}): {', '.join(mat_sem_ficha) or '-'}.", "",
          "## Fichas", "",
          f"- Fonte canonica: `{R['info']['fonte_base']}` + {R['info']['fichas_novas_de_recuperacao']} fichas novas de `recuperacao/R*` (R6); aposentadas por fusao: {R['info']['aposentadas']} (ainda no canonico: {len(R['info']['aposentadas_ainda_no_canonico'])}).",
          f"- Total: **{len(F)}**; publicadas: {X['fichas']['publicadas']}; aprovadas por humano: {X['fichas']['aprovadas_por_humano']}; aguardando revisao humana: {X['fichas']['aguardando_revisao_humana']}.",
          f"- Elegiveis para publicacao ({X['fichas']['regra_elegivel']}): **{len(elegiveis)}** (nao altera estados).",
          f"- Sem referencias: {len(X['fichas']['sem_referencias'])}; refs sem URL: {len(X['fichas']['refs_sem_url'])}; < 2 refs: {X['fichas']['refs_menos_de_2']}; verificar_fonte aberto: {len(X['fichas']['com_verificar_fonte_aberto'])}; texto-meta: {len(X['fichas']['com_texto_meta'])}; com pendencia editorial (qualquer): {len(pend_ed)}.",
          f"- Sem catalog_node_id: {len(R['semnode'])}; com no inexistente: {len(R['fora'])}.",
          f"- Duplicadas: {X['fichas']['duplicadas']['n_mesmo_no_tipo']} pares (mesmo no+tipo), {X['fichas']['duplicadas']['n_titulo_similar']} pares (titulo >= {SIM_TITULO}); lista em `inventario.json`.",
          f"- source_id presente em varios arquivos R* (conflito de lote, o ultimo vence no build): {len(R['info']['source_id_em_varios_arquivos_R'])}.", "",
          "Por estado: " + ", ".join(f"{k}: {v}" for k, v in sorted(ests.items(), key=lambda kv: str(kv[0]))) + ".",
          "Por tipo: " + ", ".join(f"{k}: {v}" for k, v in sorted(tipos.items())) + ".", "",
          "### Por materia", "", tab(["materia", "fichas", "estudaveis", "sem teoria"],
                                      [[s, por_materia.get(s, 0), sum(1 for i in R["est"] if cat.N[i]["subject"] == s),
                                        sum(1 for i in est_sem_teoria if cat.N[i]["subject"] == s)] for s in cat.subjects]), "",
          "## Traducoes", "",
          f"- Fichas com en: {trad['en']}; com es: {trad['es']} (de {len(F)}). Elegiveis sem en: {X['traducoes']['fichas_elegiveis_sem_en']}; sem es: {X['traducoes']['fichas_elegiveis_sem_es']}.",
          f"- Trilhas com traducao: {X['traducoes']['trilhas_com_traducao']}; nos do catalogo com i18n: {X['traducoes']['catalogo_com_i18n']}.", "",
          "## Trilhas", "",
          f"- Trilhas: **{len(tr)}**; etapas: **{M['etapas']}** ({dict(sorted(por_tipo_et.items()))}); incompletas pela D3: **{len(d3_inc)}**; vacuamente completas: {X['trilhas']['d3_vacuamente_completas']}.",
          f"- Etapas mixed sem ficha aprovada+publicada: {X['trilhas']['etapas_mixed_sem_ficha_aprovada']}; etapas so pratica: {X['trilhas']['etapas_so_pratica']}.",
          f"- Materias sem trilha ({len(sem_trilha)}): {', '.join(sem_trilha) or '-'}.", "",
          "## Flashcards", "",
          f"- Estrutura **{X['flashcards']['estrutura']}** (busca em lib/ e supabase/: {len(flash_hits)} arquivo(s)); existentes: 0. Alvo de deck para {len(R['flash_univ'])} topicos com questoes; regra `{X['flashcards']['regra_alvo_cards']}` = {X['flashcards']['cards_alvo_total']} cards (parametro, nao medicao).", "",
          "## Lotes", "", "- " + ", ".join(f"{f}: {n} lotes" for f, n in X["lotes"].items()) + ". Ver `work/lotes/INDICE_LOTES.json`.", "",
          "## RECONCILIACAO com documentos antigos", ""]
    md.append(tab(["documento", "afirmacao", "documentado", "medido", "explicacao provavel"],
                  [[r["documento"], r["afirmacao"], r["valor_documentado"], r["valor_medido"], r["explicacao"]] for r in recon]) if recon else "_(documentos nao informados/encontrados)_")
    md += ["", "Regra de reconciliacao: o seed original (260) e o seed final (70) sao historicos; vale o recuperado (260 - 37 aposentadas = 223) mais as fichas novas R6; "
           "os docs gerados antes de R6 ou antes da recuperacao divergem por isso."]
    with open(os.path.join(O, "INVENTARIO.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(md) + "\n")

    # ---- work/
    sub_q = Counter()
    for i in cat.N: sub_q[cat.N[i]["subject"]] += cat.N[i]["questions_total"]
    # cobertura_teoria.csv
    bt = {i: b for b, d in R["lotes_f"]["teoria"].items() for i in d["nos"]}
    bf = {i: b for b, d in R["lotes_f"]["flashcards"].items() for i in d["nos"]}
    rows = []
    for i in R["est"]:
        n = cat.N[i]; fs = R["por_no"].get(i, [])
        rows.append([i, n["subject"], cat.area(n["subject"]), cat.caminho(i), n["questions_total"], len(fs),
                     sum(1 for s in fs if F[s]["review_state"] == "revisada_ia"), sum(1 for s in fs if F[s]["review_state"] == "aprovada"),
                     sum(1 for s in fs if elegivel(F[s])), "sim" if not fs else "nao", ";".join(fs), bt.get(i, ""), bf.get(i, "")])
    os.makedirs(W, exist_ok=True)
    with open(os.path.join(W, "cobertura_teoria.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["catalog_node_id", "subject", "area", "curricular_path", "questions_total", "n_fichas", "n_revisada_ia", "n_aprovada",
                    "n_elegiveis", "lacuna_teoria", "ficha_ids", "batch_teoria", "batch_flashcards"])
        w.writerows(rows)
    # registros de lacuna (sem batch -> batch_id ja sai de lotes)
    reg_t = [R["registro"](i, "teoria", bt.get(i)) for i in R["lac_t"]]
    jdump(os.path.join(W, "topicos_sem_teoria.json"), reg_t)
    ms = []
    for s in mat_sem_ficha:
        ns = [i for i in cat.N if cat.N[i]["subject"] == s]
        ms.append({"subject": s, "subject_title": cat.sub_titles.get(s), "area": cat.area(s), "n_nos": len(ns),
                   "topicos_estudaveis": sum(1 for i in ns if i in set(R["est"])), "questions_total": sub_q[s],
                   "batch_ids_teoria": sorted({bt[i] for i in ns if i in bt})})
    jdump(os.path.join(W, "materias_sem_teoria.json"), ms)
    pend = []
    for s in sorted(F):
        f = F[s]
        if f["review_state"] == "aprovada" and f["published"]: continue
        pend.append({"id": s, "catalog_node_id": f["catalog_node_id"], "subject": f["subject"], "kind": f["kind"], "title": f["title"],
                     "review_state": f["review_state"], "motivo": f["publishability_reasons"], "o_que_falta": faltas(f), "elegivel_publicacao": elegivel(f),
                     "origem": f["origem"]})
    jdump(os.path.join(W, "fichas_pendentes_revisao.json"), pend)
    jdump(os.path.join(W, "traducoes_pendentes.json"),
          [{"id": s, "catalog_node_id": F[s]["catalog_node_id"], "subject": F[s]["subject"], "title": F[s]["title"], "kind": F[s]["kind"],
            "faltam": [l for l in ("en", "es") if not F[s]["translations"].get(l)], "word_count": F[s]["word_count"]} for s in elegiveis])
    jdump(os.path.join(W, "materias_sem_trilhas.json"),
          [{"subject": s, "area": cat.area(s), "topicos_estudaveis": sum(1 for i in R["est"] if cat.N[i]["subject"] == s), "questions_total": sub_q[s]} for s in sem_trilha])
    jdump(os.path.join(W, "trilhas_incompletas.json"), [t for t in tr if t["d3_incompleta"]])
    reg_f = [R["registro"](i, "flashcards", bf.get(i)) for i in R["flash_univ"]]
    jdump(os.path.join(W, "flashcards_pendentes.json"), reg_f)
    # lotes
    LD = os.path.join(W, "lotes")
    os.makedirs(LD, exist_ok=True)
    for fn in glob.glob(os.path.join(LD, "*_*-*.json")):  # so arquivos de lote gerados por este script (nunca _congelados.json)
        os.remove(fn)
    instr = {"teoria": ["Produzir as fichas dos topicos listados (alvo_fichas por topico) conforme contratos/schema_ficha_teorica.json; usar catalog_node_id exato.",
                        "Nao tocar em topicos fora deste lote nem reescrever fichas de related_sheet_ids; registrar duvidas em vez de inventar fonte.",
                        "Traducoes seguem contratos/schema_traducao.json (outra frente)."],
             "flashcards": ["Produzir o deck de cada topico (alvo_cards; kinds_sugeridos sao sugestao) conforme contratos/schema_flashcard.json; usar catalog_node_id exato.",
                            "Nao tocar em topicos fora deste lote; sem duplicar cards entre topicos."]}
    for f in FRENTES:
        for b, (ent, regs) in sorted(R["regs_f"].get(f, {}).items()):
            jdump(os.path.join(LD, f"{f}_{b}.json"), {"batch_id": b, "frente": f, "prioridade": ent["prioridade"], "unidades_estimadas": ent["unidades_estimadas"],
                                                      "unidade": ent["unidade"], "contratos": [f"tool/content/learning/contratos/{c}" for c in CONTRATOS],
                                                      "instrucoes": instr[f], "registros": regs})
    jdump(os.path.join(LD, "INDICE_LOTES.json"), R["indice"])
    if a.congelar:
        jdump(os.path.join(LD, "_congelados.json"),
              {f: {b: {"membros": d["membros"]} for b, d in sorted(R["lotes_f"][f].items())} for f in FRENTES})
    return inv


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--catalogo", default=os.path.join(HERE, "out", "catalogo_snapshot.json"))
    ap.add_argument("--saida", default=os.path.join(HERE, "out"))
    ap.add_argument("--base", default=L, help="raiz com recuperacao/, out/ e trails/out/ (padrao: tool/content/learning)")
    ap.add_argument("--docs", default=os.path.abspath(os.path.join(L, "..", "..", "..", "docs")), help="pasta docs para a reconciliacao ('none' desliga)")
    ap.add_argument("--repo", default=os.path.abspath(os.path.join(L, "..", "..", "..")), help="raiz do repo para detectar flashcards ('none' desliga)")
    ap.add_argument("--congelar-lotes", dest="congelar", action="store_true", help="grava lotes/_congelados.json com os lotes atuais (use ao distribuir)")
    a = ap.parse_args(argv)
    a.docs = None if a.docs == "none" else a.docs
    a.repo = None if a.repo == "none" else a.repo
    import datetime
    a.agora = datetime.datetime.now().isoformat(timespec="seconds")
    R = construir(a)
    inv = escrever(a, R)
    print("OK fichas", inv["fichas"]["total"], "estudaveis", inv["teoria"]["topicos_estudaveis"], "sem_teoria", inv["teoria"]["topicos_sem_teoria"],
          "trilhas_incompletas", len(inv["trilhas"]["d3_incompletas"]), "lotes", inv["lotes"])
    return inv


if __name__ == "__main__":
    main()
