"""Gera out/tracks_seed.json e out/cobertura.json a partir de trails_spec + catalogo_contagens (rodar inventario.py antes). Sem acesso ao banco."""
import json, os, math
from trails_spec import SPEC
from trails_meta import META
from traducoes import TOPICOS
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, "out")
MIN_Q = 9  # "~10": aceita 9 (ex.: Conceitos basicos de Economia); abaixo disso o topico fica de fora
INV = json.load(open(os.path.join(OUT, "fichas_inventario.json"), encoding="utf-8"))
# religa fichas aposentadas pelo R5 ao alvo vigente do seed recuperado; sem correspondencia valida a ficha sai da etapa
_REC = os.path.join(H, "..", "out")
APOS = {a["source_id"]: a["alvo"] for a in json.load(open(os.path.join(_REC, "rec_aposentadas.json"), encoding="utf-8"))}
VIVAS = {f["source_id"] for f in json.load(open(os.path.join(_REC, "theory_seed_recuperado.json"), encoding="utf-8"))}
def relink(ids):
    r = []
    for i in ids:
        j = i
        while j in APOS: j = APOS[j]
        if j in VIVAS and j not in r: r.append(j)
        elif i not in VIVAS and j not in VIVAS: r.append(i)  # fora do seed recuperado: mantem para o relatorio de dependencias
    return r
FICHA = {f["id"]: f for f in INV}
CAT = json.load(open(os.path.join(OUT, "catalogo_contagens.json"), encoding="utf-8"))
BYID = {n["id"]: n for n in CAT}
kids = {}
for n in CAT: kids.setdefault(n["parent"], []).append(n["id"])
def sheets(i):
    r = list(BYID[i]["fichas"])
    for k in kids.get(i, []): r += sheets(k)
    return r
def target(q): return 15 if q >= 40 else 10 if q >= 20 else 8
def full(p): return next(n for n in CAT if n["id"].startswith(p))
def ok(f): return f["parecer_ia"] == "aprovado" and not f["requer_revisao_humana"]

T = {  # modelos de titulo/objetivo por idioma
 "pt": dict(mixed=("{t}: teoria e prática", "Ler a teoria de {t} e resolver questões para fixar."), practice=("{t}: prática", "Resolver questões de {t}; a ficha de teoria deste tópico ainda não está disponível."),
   review=("Revisão: etapas {a} a {b}", "Revisar com questões os tópicos das etapas {a} a {b}."), assessment=("Avaliação final", "Verificar o domínio dos tópicos da trilha com questões de todas as etapas.")),
 "en": dict(mixed=("{t}: theory and practice", "Read the theory on {t} and solve questions to consolidate it."), practice=("{t}: practice", "Solve questions on {t}; the theory sheet for this topic is not available yet."),
   review=("Review: steps {a} to {b}", "Review the topics of steps {a} to {b} with questions."), assessment=("Final assessment", "Check your mastery of the track topics with questions from all steps.")),
 "es": dict(mixed=("{t}: teoría y práctica", "Lee la teoría sobre {t} y resuelve preguntas para afianzarla."), practice=("{t}: práctica", "Resuelve preguntas sobre {t}; la ficha de teoría de este tema aún no está disponible."),
   review=("Repaso: etapas {a} a {b}", "Repasa con preguntas los temas de las etapas {a} a {b}."), assessment=("Evaluación final", "Comprueba el dominio de los temas de la ruta con preguntas de todas las etapas.")),
}
def render(lang, kind, t="", a=0, b=0):
    ti, ob = T[lang][kind]; return ti.format(t=t, a=a, b=b), ob.format(t=t, a=a, b=b)

tracks, cov = [], []
for sp in SPEC:
    slug = sp["slug"]; ps = sp["topics"].split(); m = META[slug]
    topics = []
    for p in ps:
        n = full(p); topics.append(n)
    steps, meta_steps = [], []
    pos = 0; block = []; gsize = sp.get("group", 4 if len(ps) > 5 else 99)
    def add(kind, nodes, title_key, tp=0, sh=(), est=0, cfg=None, a=0, b=0):
        global pos
        pos += 1
        tr = {}
        for lg in ("pt", "en", "es"):
            idx = 0 if lg == "en" else 1
            t = (n_title(nodes[0], lg) if kind in ("mixed", "practice") else "")
            tr[lg] = render(lg, title_key, t, a, b)
        steps.append(dict(position=pos, kind=kind, title=tr["pt"][0], objective=tr["pt"][1], node_ids=[x["id"] for x in nodes],
            sheet_source_ids=relink(sh), practice_target=tp, est_minutes=est, prerequisite_positions=[], config=cfg or {},
            _tr={lg: dict(title=tr[lg][0], objective=tr[lg][1]) for lg in ("en", "es")}))
        return pos
    def n_title(n, lg):
        return n["title"] if lg == "pt" else TOPICOS[n["id"][:8]][0 if lg == "en" else 1]
    def flush(block_nodes, first, last):
        add("review", block_nodes, "review", 10, (), 12, {"review_of_positions": list(range(first, last + 1)) }, first, last)
    topic_positions = []; blk = []; blk_first = None
    for n in topics:
        q = n["q_total"]; sh = sorted(set(sheets(n["id"])))
        assert q >= MIN_Q, (slug, n["title"], q)
        kind = "mixed" if sh else "practice"
        est = (8 if sh else 0) + math.ceil(target(q) * 1.5)
        cfg = {} if sh else {"only_practice": True, "reason": "sem_ficha_mapeada"}
        pp = add(kind, [n], kind, target(q), sh, est, cfg)
        topic_positions.append(pp); blk.append(n); blk_first = blk_first or pp
        meta_steps.append(dict(position=pp, node=n["id"], title=n["title"], subject=n["subject"], q=q, sheets=sh,
            sheets_ok=[s for s in sh if ok(FICHA[s])], kind=kind))
        if len(ps) > 5 and len(blk) == gsize:
            flush(blk, blk_first, pp); blk = []; blk_first = None
    if len(ps) <= 5:
        flush(topics, topic_positions[0], topic_positions[-1])
    elif len(blk) >= 2:
        flush(blk, blk_first, topic_positions[-1])
    nq = min(30, 20 if len(ps) < 12 else 30)
    add("assessment", topics, "assessment", nq, (), 30 if nq == 20 else 45, {"positions": topic_positions, "question_count": nq, "pass_pct": 70})
    ntop = len(topic_positions)
    with_sheet = sum(1 for m_ in meta_steps if m_["sheets"]); with_ok = sum(1 for m_ in meta_steps if m_["sheets_ok"])
    pct = with_sheet / ntop; pct_ok = with_ok / ntop
    readiness = "incompleta_poucas_etapas" if len(steps) < 4 else "candidata" if pct_ok >= .5 else "condicional_revisao_humana" if pct >= .5 else "incompleta_sem_teoria"
    subs = sorted({x["subject"] for x in topics}, key=lambda s: [x["subject"] for x in topics].index(s))
    est_total = sum(s["est_minutes"] for s in steps)
    tr = {}
    for lg in ("en", "es"):
        tt, dd, oo = META[slug][lg]
        tr[lg] = dict(title=tt, description=dd, objectives=oo, steps={str(s["position"]): s["_tr"][lg] for s in steps})
    for s in steps: s.pop("_tr")
    tt, dd, oo = META[slug]["pt"]
    tracks.append(dict(slug=slug, title=tt, description=dd, objectives=oo, subjects=subs, category=sp["category"], est_minutes=est_total,
        status="rascunho", published=False, version=1, readiness=readiness, steps=steps, translations=tr))
    cov.append(dict(slug=slug, readiness=readiness, topics=ntop, steps=len(steps), est=est_total, with_sheet=with_sheet, with_sheet_ok=with_ok,
        q_min=min(m_["q"] for m_ in meta_steps), q_sum=sum(m_["q"] for m_ in meta_steps), publico=META[slug]["publico"], topics_detail=meta_steps))
json.dump(dict(version=1, generated_for="learning_tracks", tracks=tracks), open(os.path.join(OUT, "tracks_seed.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
json.dump(cov, open(os.path.join(OUT, "cobertura.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
for c in cov: print(c["slug"], c["readiness"], "etapas", c["steps"], "topicos", c["topics"], "ficha", c["with_sheet"], "ok", c["with_sheet_ok"], "q", c["q_sum"], "min", c["est"])
