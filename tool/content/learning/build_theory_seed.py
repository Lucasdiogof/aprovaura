#!/usr/bin/env python3
"""Normaliza as fichas de Teoria (JSONL em tool/content/batches) para o contrato de docs/learning/CONTRATOS.md.

Somente leitura: nada e escrito no banco (a conexao, quando usada, e readonly e so serve para resolver catalog_nodes).
Saidas em tool/content/learning/out/: theory_seed.json, theory_seed_publicavel.json, pendencias.json,
catalog_nodes_cache.json; e docs/learning/COBERTURA.md.

  python build_theory_seed.py [--offline]      # --offline usa out/catalog_nodes_cache.json em vez do banco
"""
import collections
import datetime as dt
import glob
import json
import math
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
C = os.path.normpath(os.path.join(HERE, ".."))                      # tool/content
OUT = os.path.join(HERE, "out")
DOCS = os.path.normpath(os.path.join(HERE, "..", "..", "..", "docs", "learning"))
DB_DIR = os.environ.get("AURA_DB_DIR", r"C:\Users\lucas\AppData\Local\Temp\claude\s\518213104957\scratchpad")
TODAY = dt.date(2026, 12, 10)
ASSUMED_REF_DATE = "2026-11-27"   # data de autoria de todo o lote que traz o campo; usada so quando falta (flag reference_date_assumed)
MIN_WORDS_FICHA, MIN_WORDS_COMPL = 120, 50
COMPL = {"resumo", "exemplo_resolvido", "erros_comuns"}
KIND_RANK = {"ficha": 0, "resumo": 1, "exemplo_resolvido": 2, "erros_comuns": 3}
WEAK_SOURCES = {"bancas-programas", "vestibulares-programas"}
MATH_SUBJECTS = {"matematica", "matematica_financeira", "fisica", "quimica", "estatistica", "raciocinio_logico",
                 "economia", "educacao_financeira", "contabilidade_custos", "adm_materiais"}

rd = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
norm = lambda s: re.sub(r"[^a-z0-9]+", "", unicodedata.normalize("NFKD", s or "").encode("ascii", "ignore").decode().lower())


def slugify(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")


# ---------------------------------------------------------------- catalogo
def load_catalog(offline):
    cache = os.path.join(OUT, "catalog_nodes_cache.json")
    if not offline:
        try:
            sys.path.insert(0, DB_DIR)
            import db  # noqa: PLC0415
            conn = db.connect()  # readonly
            rows = conn.execute("select id::text, subject, parent_id::text, title, order_index from catalog_nodes").fetchall()
            nodes = [dict(id=r[0], subject=r[1], parent_id=r[2], title=r[3], order_index=r[4]) for r in rows]
            json.dump(nodes, open(cache, "w", encoding="utf-8"), ensure_ascii=False)
            return nodes, "banco (SELECT readonly)"
        except Exception as e:  # noqa: BLE001
            print("aviso: banco indisponivel, usando cache:", type(e).__name__)
    return json.load(open(cache, encoding="utf-8")), "cache out/catalog_nodes_cache.json"


def topic_names():
    cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))
    l1 = json.load(open(os.path.join(C, "state", "inventory_topics_l1.json"), encoding="utf-8"))
    names = {}
    for s, v in cur["existentes"].items():
        for x in v.get("topicos_extra", []):
            names[f"{s}.{x['id']}"] = x.get("nome") or x.get("titulo")
        for t in l1.get(s, {}).get("tops", []):
            names[f"{s}.{t[0]}"] = t[0]
    for m in cur["novas"]:
        for t in m["topicos"]:
            names[t["id"]] = t["nome"]
    return names


# ---------------------------------------------------------------- revisao (parecer IA)
def load_reviews():
    files = (sorted(glob.glob(os.path.join(C, "batches", "*", "revisao_reforcada", "teoria*.jsonl")))
             + [os.path.join(C, "batches", "lote-0006", "revisao_teoria", "teoria_compl_revisao.jsonl")]
             + [os.path.join(C, "revisao_teoria", n) for n in ("revisao_a.jsonl", "revisao_b.jsonl", "rerevisao_corrigidas.jsonl", "rerevisao_2a.jsonl")])
    rev = {}
    for f in files:  # ordem = precedencia; o ultimo vence
        if os.path.exists(f):
            for r in rd(f):
                rev[r["id"]] = dict(parecer=r.get("parecer"), requer_revisao_humana=bool(r.get("requer_revisao_humana")),
                                    problemas=r.get("problemas") or r.get("motivos") or [], verificar=r.get("verificar") or [],
                                    arquivo=os.path.relpath(f, C).replace("\\", "/"))
    return rev


# ---------------------------------------------------------------- limpeza de meta-texto
ID_RE = re.compile(r"`?\b([a-z][a-z0-9]*(?:_[a-z0-9]+)*)\.([a-z][a-z0-9]*(?:_[a-z0-9]+)+|[a-z]{4,})\b`?")
FICHA_RE = [(re.compile(r"\b(n)esta ficha\b", re.I), "neste texto"), (re.compile(r"\b(d)esta ficha\b", re.I), "deste texto"),
            (re.compile(r"\bEsta ficha\b"), "Este texto"), (re.compile(r"\besta ficha\b"), "este texto")]
BAN = re.compile(r"webfetch|dossi[eê]|rascunho|n[ãa]o cadastrad|a conferir|segundo a p[áa]gina|n[ãa]o abri|n[ãa]o aberta|confira no dou|"
                 r"nesta tarefa|revis[ãa]o humana|requer revis|\bficha\b|lote[- ]?\d{4}|(?-i:\bTODO\b)|fonte a (confirmar|verificar)|"
                 r"verificar fonte|conforme (o )?resumo lido|(autoria|revis[ãa]o|rascunho|gerad[oa]|escrit[oa]) (por|de) IA|\bAviso\b|"
                 r"matriz curricular|\b[a-z]+_[a-z_]+\.[a-z_]+\b|\bpendente de revis", re.I)
HEAD_RENAME = [
    (r"conex[õo]es( com a matriz)?", "Temas relacionados"),
    (r"progress[ãa]o( de dificuldade)?( e conex[õo]es)?", "Progressão e temas relacionados"),
    (r"erros|erros comuns do estudante|armadilha comum|armadilhas comuns|armadilhas frequentes|armadilhas|pegadinhas|como n[ãa]o errar", "Erros comuns"),
    (r"dica|por que cai em prova|como cair em prova", "Dica de prova"),
    (r"estrat[ée]gia de resolu[çc][ãa]o|estrat[ée]gia para quest[õo]es|como estudar", "Estratégia"),
    (r"para fixar", "Resumo"),
    (r"compara[çc][õo]es( entre conceitos pr[óo]ximos)?|compara[çc][ãa]o r[áa]pida|compara[çc][ãa]o", "Comparações"),
]


def clean_meta(text, names, log):
    def idsub(m):
        full = f"{m.group(1)}.{m.group(2)}"
        if full in names:
            log.append(f"id interno '{full}' -> '{names[full]}'")
            return names[full]
        return m.group(0)
    text = ID_RE.sub(idsub, text)
    for rx, rep in FICHA_RE:
        text, n = rx.subn(rep, text)
        if n:
            log.append(f"'{rx.pattern}' -> '{rep}' ({n}x)")
    return text


# ---------------------------------------------------------------- estrutura
def norm_headings(text, log):
    lines = text.split("\n")
    heads = [i for i, l in enumerate(lines) if re.match(r"^#{1,6}\s", l)]
    existing = {re.sub(r"^#+\s*", "", lines[i]).strip().lower() for i in heads}
    for i in heads:
        m = re.match(r"^(#+)\s*(.*?)\s*$", lines[i])
        lvl = "##" if len(m.group(1)) <= 2 else "###"
        title = m.group(2)
        for pat, tgt in HEAD_RENAME:
            if re.fullmatch(pat, title, re.I) and title.lower() != tgt.lower() and tgt.lower() not in existing:
                log.append(f"secao '{title}' -> '{tgt}'")
                title = tgt
                existing.add(tgt.lower())
                break
        lines[i] = f"{lvl} {title}"
    return "\n".join(lines)


ABBR = {"art", "arts", "inc", "nº", "n", "nos", "p", "pp", "ex", "cf", "v", "vs", "dr", "dra", "sr", "sra", "obs", "ss", "aprox", "fl", "fls", "ed", "cap", "al", "par", "min", "máx"}
ATENCAO = re.compile(r"^(pontos? de prova|pegadinhas?|armadilhas?|cuidado|atenção|na prova|em prova|erro comum|não confundir|importante)\b", re.I)
EXEMPLO = re.compile(r"^(exemplo|por exemplo)\b", re.I)


def split_sentences(t):
    parts = re.split(r"(?<=[.!?])\s+(?=[A-ZÁÉÍÓÚÂÊÔÃÕÇ(\"'])", t.strip())
    out = []
    for p in parts:
        if out:
            last = out[-1].rstrip()
            m = re.search(r"([\wºª]+)\.$", last)
            if m and m.group(1).lower() in ABBR:
                out[-1] = last + " " + p
                continue
        out.append(p)
    return out


def structure_plain(text, log):
    """Texto corrido -> secoes. Apenas insere titulos e quebras de paragrafo; nenhuma frase e alterada ou reordenada."""
    paras = [p for p in re.split(r"\n\s*\n", text.strip()) if p.strip()]
    sents = [s for p in paras for s in split_sentences(p.replace("\n", " "))]
    sections = []  # (titulo, [frases])
    cur, intro_words = None, 0
    for s in sents:
        if ATENCAO.match(s):
            if not cur or cur[0] != "Pontos de atenção":
                cur = ("Pontos de atenção", [])
                sections.append(cur)
        elif EXEMPLO.match(s):
            if not cur or cur[0] != "Exemplo":
                cur = ("Exemplo", [])
                sections.append(cur)
        elif cur is None:
            cur = ("Ideia central", [])
            sections.append(cur)
            intro_words = 0
        elif cur[0] == "Ideia central" and intro_words >= 35 and len(cur[1]) >= 1:
            cur = ("Desenvolvimento", [])
            sections.append(cur)
        cur[1].append(s)
        if cur[0] == "Ideia central":
            intro_words += len(s.split())
    if len(sections) == 1 and len(sections[0][1]) >= 4:  # tudo na intro: separa a 1a frase
        first, rest = sections[0][1][0], sections[0][1][1:]
        sections = [("Ideia central", [first]), ("Desenvolvimento", rest)]
    out = []
    for title, ss in sections:
        paras_out = [" ".join(ss[i:i + 3]) for i in range(0, len(ss), 3)]
        out.append(f"## {title}\n\n" + "\n\n".join(paras_out))
    body = "\n\n".join(out)
    assert re.sub(r"[#\s]+", " ", re.sub(r"^## (Ideia central|Desenvolvimento|Exemplo|Pontos de atenção)$", "", body, flags=re.M)).split() == \
        re.sub(r"\s+", " ", text).split(), "estrutura alterou o texto"
    log.append(f"texto corrido estruturado em {len(sections)} secao(oes): " + ", ".join(t for t, _ in sections))
    return body


def tidy_blocks(text):
    lines = text.split("\n")
    out = []
    for i, l in enumerate(lines):
        is_list = bool(re.match(r"^\s*([-*]|\d+[.)])\s+", l))
        prev = out[-1] if out else ""
        prev_list = bool(re.match(r"^\s*([-*]|\d+[.)])\s+", prev))
        if is_list and prev.strip() and not prev_list and not prev.startswith("#") and not re.match(r"^\s{2,}", l):
            out.append("")
        if prev.startswith("#") and l.strip():
            out.append("")
        out.append(l)
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip() + "\n"


# ---------------------------------------------------------------- formulas -> LaTeX
SUP = {c: str(i) for i, c in enumerate("⁰¹²³⁴⁵⁶⁷⁸⁹")}
SUB = {c: str(i) for i, c in enumerate("₀₁₂₃₄₅₆₇₈₉")}
SUB.update({"ᵢ": "i", "ⱼ": "j", "ₙ": "n"})
SYM = {"·": r" \cdot ", "×": r" \times ", "÷": r" \div ", "−": "-", "≈": r" \approx ", "≠": r" \neq ", "≤": r" \leq ", "≥": r" \geq ",
       "±": r" \pm ", "∩": r" \cap ", "∪": r" \cup ", "Δ": r"\Delta ", "Σ": r"\sum ", "π": r"\pi ", "σ": r"\sigma ", "θ": r"\theta ",
       "μ": r"\mu ", "→": r" \to "}
FUNCS = {"cos", "sin", "tan", "log", "ln", "max", "min", "exp", "theta"}


class Skip(Exception):
    pass


def to_latex(expr):
    """Converte uma expressao matematica em texto plano para LaTeX sem alterar a estrutura (a barra '/' fica como esta). Levanta Skip se houver prosa."""
    why = []
    s = expr.strip()
    if re.search(r"(?<![\w])(e|ou|de|da|do|em|se|é|na|no|ao|para|com|que)(?![\w])", s):
        raise Skip("conectivo em portugues")
    if re.search(r"[A-Za-zÀ-ÿ]{4,}", re.sub(r"\\[A-Za-z]+", "", s)):
        for w in re.findall(r"[A-Za-zÀ-ÿ]{4,}", s):
            if not re.search(r"[A-Z]", w) and w.lower() not in FUNCS:
                raise Skip("prosa: " + w)
    s = re.sub(r"([A-Za-z])\u0304", r"\\bar{\1}", s)
    s = re.sub(r"[⁰¹²³⁴⁵⁶⁷⁸⁹]+", lambda m: "^{" + "".join(SUP[c] for c in m.group(0)) + "}", s)
    s = re.sub(r"[₀₁₂₃₄₅₆₇₈₉ᵢⱼₙ]+", lambda m: "_{" + "".join(SUB[c] for c in m.group(0)) + "}", s)
    s = re.sub(r"raiz\(([^()]*)\)", r"\\sqrt{\1}", s)
    s = re.sub(r"√\(([^()]*)\)", r"\\sqrt{\1}", s)
    if re.search(r"√\s*[\w.Δ]+", s):
        why.append("sqrt_token")
    s = re.sub(r"√\s*([\w.Δ]+)", r"\\sqrt{\1}", s)
    s = re.sub(r"\^\(([^()]*)\)", r"^{\1}", s)
    s = re.sub(r"\^(?!\{)(-?[\w.]+)", r"^{\1}", s)
    s = re.sub(r"_(?!\{)([A-Za-zçãõéêíóú]{2,})", r"_{\\text{\1}}", s)
    s = re.sub(r"_(?!\{)(\w)", r"_{\1}", s)
    if re.search(r"\s\.\s", s):
        why.append("ponto_como_produto")
        s = re.sub(r"(?<=[\w)])\s\.\s(?=[\w(])", r" \\cdot ", s)
    s = re.sub(r"(?<=\d) x (?=\d)", r" \\times ", s)
    if re.search(r"\s\|\s", s):
        why.append("barra_condicional")
        s = re.sub(r"\s\|\s", r" \\mid ", s)
    s = s.replace("...", r"\ldots ").replace("…", r"\ldots ").replace("->", r" \to ")
    for k, v in SYM.items():
        s = s.replace(k, v)
    s = re.sub(r"(?<!\\)\btheta\b", r"\\theta ", s)
    s = re.sub(r"(?<![\\\w])(cos|sin|tan|log|ln|max|min|exp)\b", r"\\\1", s)
    s = s.replace("%", r"\%")
    s = re.sub(r"(\d),(\d)", r"\1{,}\2", s)
    # identificadores com 2+ letras (CMg, VF, UMg) em romano; nao toca comandos nem o conteudo de \text{}
    def idrep(m):
        return m.group(0)
    parts = re.split(r"(\\text\{[^}]*\}|\\[A-Za-z]+)", s)
    for i in range(0, len(parts), 2):
        # so identificadores com maiuscula (CMg, VF, Ec); minusculas coladas (ax, xv) sao produtos e ficam como estao
        parts[i] = re.sub(r"(?<![\\\w])([A-Z][A-Za-z]+|[a-z]+[A-Z][A-Za-z]*)(?![\w])", lambda m: r"\mathrm{%s}" % m.group(1), parts[i])
        if re.search(r"mathrm\{[A-Z][a-z]\}", parts[i]):
            why.append("identificador_2_letras")
    s = "".join(parts)
    s = re.sub(r"\s+", " ", s).strip()
    if re.search(r"[^\x00-\x7f]", re.sub(r"\\text\{[^}]*\}", "", s)):
        raise Skip("nao-ascii remanescente")
    if s.count("{") != s.count("}") or s.count("(") != s.count(")"):
        raise Skip("delimitadores desbalanceados")
    return s, why


FORMULA_CHARS = re.compile(r"[=≠<>^√ΣΔ≤≥]|[²³]|raiz\(")


def convert_formulas(text, subject, log, formulas):
    if subject not in MATH_SUBJECTS:
        return text
    out_lines = []
    for line in text.split("\n"):
        if line.startswith("#") or "\\$" in line and "**" not in line:
            out_lines.append(line)
            continue
        m_whole = re.fullmatch(r"(\s*(?:[-*]\s+)?)\*\*([^*]+)\*\*\.?", line)

        def conv(m, whole=False):
            inner = m.group(1)
            if "\\$" in inner or not FORMULA_CHARS.search(inner) or len(inner) > 90:
                return m.group(0)
            try:
                lx, why = to_latex(inner)
            except Skip as e:
                formulas.append(dict(original=inner, latex=None, skipped=str(e)))
                return m.group(0)
            formulas.append(dict(original=inner, latex=lx, check=why))
            return f"${lx}$"
        if m_whole and not m_whole.group(1).strip():  # linha so com a formula em negrito -> bloco
            inner = m_whole.group(2)
            if FORMULA_CHARS.search(inner) and "\\$" not in inner and len(inner) <= 90:
                try:
                    lx, why = to_latex(inner)
                    formulas.append(dict(original=inner, latex=lx, check=why, display=True))
                    out_lines.append(f"$${lx}$$")
                    continue
                except Skip as e:
                    formulas.append(dict(original=inner, latex=None, skipped=str(e)))
        out_lines.append(re.sub(r"\*\*([^*]+)\*\*", conv, line))
    n = sum(1 for f in formulas if f.get("latex"))
    if n:
        log.append(f"{n} formula(s) convertida(s) para LaTeX")
    return "\n".join(out_lines)


# ---------------------------------------------------------------- referencias
def load_sources():
    S = json.load(open(os.path.join(C, "curriculum", "sources.json"), encoding="utf-8"))["sources"]
    return {s["id"]: s for s in S}


def norm_refs(refs, sources):
    out, weak_only, official = [], True, 0
    for r in refs:
        fonte, cit = r.get("fonte", ""), r.get("citacao", "")
        sid = fonte if fonte in sources else None
        if not sid:
            m = re.search(r"—\s*([a-z0-9-]+)\s*$", fonte)
            if m and m.group(1) in sources:
                sid = m.group(1)
        item = {"source": sources[sid]["nome"] if sid else fonte, "citation": cit}
        if sid:
            url = sources[sid].get("url") or ""
            if url.startswith("https://"):
                item["url"] = url
        out.append(item)
        if sid not in WEAK_SOURCES:
            weak_only = False
        if sid and sid not in WEAK_SOURCES:
            official += 1
    return out, (weak_only and bool(out)), official


# ---------------------------------------------------------------- utilidades
def plain_words(md):
    t = re.sub(r"\$\$?[^$]+\$\$?", " ", md)
    return len(re.findall(r"[\wÀ-ÿ]+(?:[.,][\wÀ-ÿ]+)*", re.sub(r"[#*>|`\\-]", " ", t)))


NORM_RE = re.compile(r"\b(Lei|Decreto|Resolu[çc][ãa]o|S[úu]mula|EC|LC|CF|CF/88|Constitui[çc][ãa]o|CLT|CDC|CTN|ECA|LDB|CPC|CPP|C[óo]digo)\b|\bart(s)?\.", re.I)


def is_normative(text, refs_raw, subject):
    if subject == "atualidades":
        return "atualidades"
    if any(str(r.get("fonte", "")).startswith(("planalto", "onu-oea", "Lei", "Planalto", "Constitui")) for r in refs_raw):
        return "norma"
    return "norma" if len(NORM_RE.findall(text)) >= 4 else None


def add_days(d, n):
    return (dt.date.fromisoformat(d) + dt.timedelta(days=n)).isoformat()


# ---------------------------------------------------------------- principal
def main():
    offline = "--offline" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    nodes, catalog_origin = load_catalog(offline)
    names, reviews, sources = topic_names(), load_reviews(), load_sources()
    by_id = {n["id"]: n for n in nodes}
    children = collections.defaultdict(list)
    for n in nodes:
        if n["parent_id"]:
            children[n["parent_id"]].append(n["id"])
    bysub = collections.defaultdict(lambda: collections.defaultdict(list))
    for n in nodes:
        bysub[n["subject"]][norm(n["title"])].append(n)

    corr_files = sorted(glob.glob(os.path.join(C, "batches", "*", "revisao_teoria", "fichas_corrigidas*.jsonl")) + glob.glob(os.path.join(C, "revisao_teoria", "fichas_corrigidas*.jsonl")), key=os.path.getmtime)
    corrected = {}
    for f in corr_files:
        for r in rd(f):
            corrected[r["id"]] = (f, r)

    sheets = []
    for f in sorted(glob.glob(os.path.join(C, "batches", "*", "autoria", "*teoria*.jsonl"))):
        lote = f.replace("\\", "/").split("/")[-3]
        for r in rd(f):
            src_note = None
            if r["id"] in corrected and os.path.getmtime(corrected[r["id"]][0]) > os.path.getmtime(f):
                cf, cr = corrected[r["id"]]
                if (cr.get("conteudo") or cr.get("conteudo_md")) != (r.get("conteudo") or r.get("conteudo_md")):
                    r = {**r, **{k: v for k, v in cr.items() if k in r}}
                    src_note = "usada versao de " + os.path.relpath(cf, C).replace("\\", "/") + " (mais recente que a autoria)"
            sheets.append((f, lote, r, src_note))

    seed, slugs = [], {}
    all_formulas, meta_flags, decimals = [], [], []
    for f, lote, r, src_note in sheets:
        kind = r.get("tipo") or "ficha"
        raw = r.get("conteudo") or r.get("conteudo_md") or ""
        mlog, flog, formulas = [], [], []
        text = raw.replace("\r\n", "\n").replace("\r", "\n")
        text = "\n".join(l.rstrip() for l in text.split("\n"))
        text = clean_meta(text, names, mlog)
        had_heads = bool(re.search(r"^#{1,6}\s", text, re.M))
        text = text.replace("$", "\\$")  # moeda (R$, US$) nao pode virar delimitador de formula
        if had_heads:
            text = norm_headings(text, mlog)
            first = next((i for i, l in enumerate(text.split("\n")) if l.strip()), 0)
            if not text.split("\n")[first].startswith("#"):
                text = "## Ideia central\n\n" + text.lstrip("\n")
                mlog.append("paragrafo inicial sem titulo -> '## Ideia central'")
        else:
            text = structure_plain(text, mlog)
        text = convert_formulas(text, r["materia"], flog, formulas)
        body = tidy_blocks(text)
        words = plain_words(body)
        rd_assumed = not r.get("data_referencia")
        ref_date = r.get("data_referencia") or ASSUMED_REF_DATE

        # catalogo
        top = r["topico"]
        nm = names.get(top)
        method = "matriz curricular"
        if not nm:
            nm = top.split(".", 1)[1].replace("_", " ")
            method = "derivado do slug do topico (fora da matriz)"
        hits = bysub.get(r["materia"], {}).get(norm(nm), [])
        node = hits[0] if len(hits) == 1 else None
        node_info = {}
        if node:
            nch = len(children.get(node["id"], []))
            node_info = dict(node_title=node["title"], node_kind=("folha" if not nch else "raiz_com_filhos" if not node["parent_id"] else "intermediario"), node_is_root=not node["parent_id"],
                             node_children=nch, node_match=method)

        # referencias
        refs, weak_only, official = norm_refs(r.get("referencias") or [], sources)
        norm_kind = is_normative(body, r.get("referencias") or [], r["materia"])
        expires = add_days(ref_date, 180 if norm_kind == "atualidades" else 365) if norm_kind else None

        # revisao
        rv = reviews.get(r["id"])
        verify = r.get("verificar_fonte") or []
        pending_rereview = r.get("revisao_status") == "corrigida_ia_pendente_nova_revisao" and not (rv and rv["arquivo"].startswith("revisao_teoria/rerevisao"))
        requires_human = bool(r.get("requer_revisao_humana") or (rv and rv["requer_revisao_humana"]))
        flags = sorted({m.group(0) for m in BAN.finditer(body + " " + r["titulo"])})
        if flags:
            meta_flags.append(dict(source_id=r["id"], termos=flags))
        for m in re.finditer(r"(?<![\d.,])\d+\.\d{1,2}(?![\d.,])|\b\d\.\d{4,}\b", re.sub(r"\\\$|\$[^$]*\$", " ", body)):
            if r["materia"] in MATH_SUBJECTS:
                decimals.append(dict(source_id=r["id"], trecho=body[max(0, m.start() - 25):m.end() + 15].replace("\n", " ")))
                break

        reasons = []
        if not node:
            reasons.append("sem_catalog_node")
        if not rv:
            reasons.append("sem_parecer_ia")
        elif rv["parecer"] != "aprovado":
            reasons.append(f"parecer_ia_{rv['parecer']}")
        if pending_rereview:
            reasons.append("corrigida_aguardando_nova_revisao_ia")
        if not refs:
            reasons.append("sem_referencia")
        if words < (MIN_WORDS_COMPL if kind in COMPL else MIN_WORDS_FICHA):
            reasons.append(f"curta_{words}_palavras")
        human = []
        if requires_human:
            human.append("requer_revisao_humana")
        if verify:
            human.append(f"verificar_fonte_{len(verify)}_afirmacao(oes)")
        if flags:
            human.append("meta_texto_remanescente")
        if norm_kind == "norma" and weak_only:
            human.append("norma_so_com_referencia_de_banca")
        if reasons:
            pub, state = "rascunho", "rascunho"
        elif human:
            pub, state = "revisao_humana_pendente", "revisao_humana_pendente"
        else:
            pub, state = "elegivel_publicar", "revisada_ia"

        slug_base = (r["materia"].replace("_", "-") + "-" + slugify(r["titulo"]))
        if len(slug_base) > 90:
            slug_base = slug_base[:90].rsplit("-", 1)[0]
        seed.append(dict(
            source_id=r["id"], slug=slug_base, subject=r["materia"], kind=kind,
            level=r.get("nivel") or "intermediario", level_assumed=not r.get("nivel"),
            title=r["titulo"].strip(), body_md=body, locale="pt-BR", categories=r.get("categorias") or [],
            references=refs, reference_date=ref_date, reference_date_assumed=rd_assumed, expires_at=expires, expiry_policy=norm_kind,
            read_minutes=max(1, math.ceil(words / 200)), word_count=words,
            catalog_node_id=node["id"] if node else None, **node_info, topic_key=top, lote=lote,
            published=False, review_state=state, requires_human_review=bool(human) or requires_human,
            publishability=pub, publishability_reasons=reasons + human,
            review=dict(ia_parecer=rv["parecer"] if rv else None, ia_problemas=rv["problemas"] if rv else [], ia_verificar=rv["verificar"] if rv else [],
                        ia_arquivo=rv["arquivo"] if rv else None, record_status=r.get("revisao_status"), correcoes=r.get("correcoes"),
                        verificar_fonte=verify, reviewed_by_human=False, human_reviewed_at=None),
            only_weak_references=weak_only, cleaning=mlog, formulas=[x for x in formulas if x.get("latex")],
            source_file=os.path.relpath(f, C).replace("\\", "/"), source_note=src_note, _order=(r["materia"], node["order_index"] if node else 10**6, KIND_RANK.get(kind, 9), r["id"])))
        all_formulas += [dict(source_id=r["id"], **x) for x in formulas]

    # slugs unicos e estaveis
    cnt = collections.Counter(s["slug"] for s in seed)
    for s in sorted(seed, key=lambda x: x["source_id"]):
        if cnt[s["slug"]] > 1:
            s["slug"] = f"{s['slug']}-{s['kind'].replace('_', '-')}" if cnt[s["slug"]] > 1 else s["slug"]
    cnt = collections.Counter(s["slug"] for s in seed)
    for s in sorted(seed, key=lambda x: x["source_id"]):
        if cnt[s["slug"]] > 1:
            s["slug"] = f"{s['slug']}-{slugify(s['source_id'].split('-')[-1])}"
    assert len({s["slug"] for s in seed}) == len(seed), "slug duplicado"
    seed.sort(key=lambda s: s["_order"])
    per_subject = collections.Counter()
    for s in seed:
        per_subject[s["subject"]] += 1
        s["order_index"] = per_subject[s["subject"]]
        del s["_order"]

    pub_list = [s for s in seed if s["publishability"] == "elegivel_publicar" and s["catalog_node_id"]]
    json.dump(seed, open(os.path.join(OUT, "theory_seed.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    json.dump(pub_list, open(os.path.join(OUT, "theory_seed_publicavel.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # pendencias
    brief = lambda s: dict(source_id=s["source_id"], slug=s["slug"], subject=s["subject"], title=s["title"])
    pend = dict(
        gerado_em=TODAY.isoformat(), catalogo=catalog_origin,
        sem_catalog_node=[dict(brief(s), topic_key=s["topic_key"], motivo="nenhum no do catalogo com este titulo na materia") for s in seed if not s["catalog_node_id"]],
        no_nao_folha=[dict(brief(s), node_title=s["node_title"], node_kind=s["node_kind"], node_children=s["node_children"]) for s in seed if s.get("node_kind") in ("raiz_com_filhos", "intermediario")],
        no_fora_da_matriz=[dict(brief(s), topic_key=s["topic_key"], node_title=s.get("node_title"), node_match=s.get("node_match")) for s in seed if s.get("node_match", "").startswith("derivado")],
        revisao_humana_pendente=[dict(brief(s), motivos=s["publishability_reasons"]) for s in seed if s["publishability"] == "revisao_humana_pendente"],
        rascunho=[dict(brief(s), motivos=s["publishability_reasons"]) for s in seed if s["publishability"] == "rascunho"],
        meta_texto_remanescente=meta_flags,
        limpeza_meta_texto_aplicada=[dict(source_id=s["source_id"], itens=[c for c in s["cleaning"] if "id interno" in c or "ficha" in c or "secao" in c]) for s in seed if any(("id interno" in c or "ficha" in c) for c in s["cleaning"])],
        decimais_com_ponto_conferir=decimals,
        formulas_conferir=[x for x in all_formulas if x.get("latex") and x.get("check")],
        formulas_ignoradas_com_prosa=[x for x in all_formulas if not x.get("latex")],
        referencia_so_de_banca=[brief(s) for s in seed if s["only_weak_references"]],
        atualizacao_vigencia=[dict(brief(s), expires_at=s["expires_at"], politica=s["expiry_policy"], verificar=[v.get("afirmacao") for v in s["review"]["verificar_fonte"]]) for s in seed if s["expires_at"]],
        reference_date_assumida=[s["source_id"] for s in seed if s["reference_date_assumed"]],
        nivel_assumido=sum(1 for s in seed if s["level_assumed"]),
    )
    json.dump(pend, open(os.path.join(OUT, "pendencias.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    write_coverage(seed, pub_list, nodes, by_id, children, pend, catalog_origin)
    summary(seed, pub_list, pend, all_formulas)


# ---------------------------------------------------------------- cobertura
def write_coverage(seed, pub_list, nodes, by_id, children, pend, origin):
    leaves = {n["id"] for n in nodes if not children.get(n["id"])}
    ancestors = lambda nid: iter(lambda_chain(by_id, nid))
    def covered(sheet_nodes):
        direct = {x for x in sheet_nodes if x in leaves}
        via = set()
        for sn in sheet_nodes:
            stack = list(children.get(sn, []))
            while stack:
                c = stack.pop()
                if c in leaves and c not in direct:
                    via.add(c)
                stack += children.get(c, [])
        return direct, via
    all_nodes = {s["catalog_node_id"] for s in seed if s["catalog_node_id"]}
    pub_nodes = {s["catalog_node_id"] for s in pub_list}
    d_all, v_all = covered(all_nodes)
    d_pub, v_pub = covered(pub_nodes)
    subjects = sorted({n["subject"] for n in nodes})
    subj_leaves = collections.Counter(by_id[x]["subject"] for x in leaves)
    cnt = lambda k, items: collections.Counter(s[k] for s in items)
    sheets_by_subj, pub_by_subj = cnt("subject", seed), cnt("subject", pub_list)
    sd = lambda ids: collections.Counter(by_id[x]["subject"] for x in ids)
    sd_all, sv_all, sd_pub, sv_pub = sd(d_all), sd(v_all), sd(d_pub), sd(v_pub)
    L = []
    w = L.append
    w("# Cobertura de Teoria (gerado por `tool/content/learning/build_theory_seed.py`)\n")
    w(f"Gerado em {TODAY.isoformat()} a partir de `tool/content/batches/lote-*/autoria/*teoria*.jsonl` (versao corrigida mais recente) e de `catalog_nodes` ({origin}). Nenhuma ficha esta publicada no banco; nenhuma foi aprovada por humano.\n")
    w("## Resumo\n")
    w(f"- Fichas normalizadas: **{len(seed)}** (idioma pt-BR; sem en/es).")
    w(f"- Fichas com `catalog_node_id`: **{sum(1 for s in seed if s['catalog_node_id'])}**; sem no: **{len(pend['sem_catalog_node'])}** (fora do seed publicavel).")
    w(f"- Elegiveis para publicar (parecer IA aprovado, sem revisao humana pendente, com referencia, com no): **{len(pub_list)}**.")
    w(f"- Materias no catalogo: **{len(subjects)}**; com alguma ficha: **{len(sheets_by_subj)}**; com ficha elegivel: **{len(pub_by_subj)}**; sem ficha: **{len(subjects) - len(sheets_by_subj)}**.")
    w(f"- Nos do catalogo: **{len(nodes)}** ({len(leaves)} folhas, {len(nodes) - len(leaves)} intermediarios/raizes).\n")
    w("## Estado de publicabilidade\n")
    w("| publicabilidade | review_state | fichas |\n|---|---|---:|")
    for k, v in collections.Counter((s["publishability"], s["review_state"]) for s in seed).most_common():
        w(f"| {k[0]} | {k[1]} | {v} |")
    w("\nMotivos (uma ficha pode ter varios):\n\n| motivo | fichas |\n|---|---:|")
    for k, v in collections.Counter(re.sub(r"_\d+(_palavras|_afirmacao.*)?$", "", m) for s in seed for m in s["publishability_reasons"]).most_common():
        w(f"| {k} | {v} |")
    w("\n## Por tipo\n\n| tipo | total | elegiveis | revisao humana | rascunho |\n|---|---:|---:|---:|---:|")
    for k in KIND_RANK:
        it = [s for s in seed if s["kind"] == k]
        w(f"| {k} | {len(it)} | {sum(1 for s in it if s['publishability'] == 'elegivel_publicar')} | {sum(1 for s in it if s['publishability'] == 'revisao_humana_pendente')} | {sum(1 for s in it if s['publishability'] == 'rascunho')} |")
    w("\n## Por idioma\n\n| idioma | fichas |\n|---|---:|\n" + f"| pt-BR | {len(seed)} |\n| en | 0 |\n| es | 0 |\n")
    w("Nao existe traducao de ficha (en/es). O fallback pt-BR do contrato cobre a lacuna.\n")
    w("## Por lote\n\n| lote | fichas | elegiveis |\n|---|---:|---:|")
    for k, v in sorted(cnt("lote", seed).items()):
        w(f"| {k} | {v} | {sum(1 for s in pub_list if s['lote'] == k)} |")
    w("\n## Topicos (nos folha) com e sem teoria\n")
    w("`list_theory_sheets` devolve o no e seus descendentes; por isso uma ficha em no intermediario cobre as folhas abaixo dele.\n")
    w("| criterio | todas as fichas | so elegiveis |\n|---|---:|---:|")
    w(f"| folhas com ficha direta | {len(d_all)} | {len(d_pub)} |")
    w(f"| folhas cobertas so por ficha de ancestral | {len(v_all)} | {len(v_pub)} |")
    w(f"| folhas sem teoria | {len(leaves) - len(d_all) - len(v_all)} | {len(leaves) - len(d_pub) - len(v_pub)} |")
    w(f"| total de folhas | {len(leaves)} | {len(leaves)} |\n")
    kinds = collections.Counter(s.get("node_kind") for s in seed if s["catalog_node_id"])
    w("Onde as fichas se ligaram: " + ", ".join(f"{k}: {v}" for k, v in kinds.items()) + ". Lista de fichas ligadas a no nao folha em `out/pendencias.json` (`no_nao_folha`).\n")
    w("## Materias: com e sem teoria\n")
    w("| materia | folhas | fichas | elegiveis | folhas c/ ficha direta | folhas cobertas via ancestral (todas) | folhas cobertas (so elegiveis) |\n|---|---:|---:|---:|---:|---:|---:|")
    for sj in subjects:
        w(f"| {sj} | {subj_leaves[sj]} | {sheets_by_subj[sj]} | {pub_by_subj[sj]} | {sd_all[sj]} | {sv_all[sj]} | {sd_pub[sj] + sv_pub[sj]} |")
    none = [sj for sj in subjects if not sheets_by_subj[sj]]
    w(f"\nMaterias **sem nenhuma ficha** ({len(none)}): {', '.join(none)}.\n")
    nopub = [sj for sj in subjects if sheets_by_subj[sj] and not pub_by_subj[sj]]
    w(f"Materias com fichas mas **nenhuma elegivel** ({len(nopub)}): {', '.join(nopub) or '-'}.\n")
    w("## Fichas que precisam de atualizacao (vigencia)\n")
    w("Politica adotada (convencao deste pipeline, nao do contrato): ficha normativa (referencia a Planalto/ONU-OEA ou 4+ citacoes de lei/art.) vence 365 dias apos `reference_date`; atualidades, 180 dias. Todas tem `reference_date` 2026-11-27, logo nenhuma venceu em 2026-12-10.\n")
    ex = pend["atualizacao_vigencia"]
    w(f"- Fichas com `expires_at`: **{len(ex)}** (normas: {sum(1 for e in ex if e['politica'] == 'norma')}; atualidades: {sum(1 for e in ex if e['politica'] == 'atualidades')}).")
    w(f"- Com afirmacoes de vigencia a conferir (`verificar_fonte` preenchido): **{sum(1 for e in ex if e['verificar'])}**.")
    w(f"- Vencidas hoje: **{sum(1 for e in ex if e['expires_at'] < TODAY.isoformat())}**; primeiro vencimento: **{min((e['expires_at'] for e in ex), default='-')}** (atualidades) / demais a partir de {min((e['expires_at'] for e in ex if e['politica']=='norma'), default='-')}.\n")
    w("Lista nominal em `out/pendencias.json` (`atualizacao_vigencia`).\n")
    open(os.path.join(DOCS, "COBERTURA.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")


def lambda_chain(by_id, nid):
    while nid:
        yield nid
        nid = by_id[nid]["parent_id"]


def summary(seed, pub_list, pend, formulas):
    print("fichas", len(seed), "| elegiveis", len(pub_list))
    print("publicabilidade", dict(collections.Counter(s["publishability"] for s in seed)))
    print("sem no", len(pend["sem_catalog_node"]), "| no nao folha", len(pend["no_nao_folha"]), "| fora matriz", len(pend["no_fora_da_matriz"]))
    print("meta remanescente", len(pend["meta_texto_remanescente"]), "| limpeza aplicada", len(pend["limpeza_meta_texto_aplicada"]))
    print("formulas convertidas", sum(1 for f in formulas if f.get("latex")), "conferir", len(pend["formulas_conferir"]), "ignoradas", len(pend["formulas_ignoradas_com_prosa"]))
    print("fichas com LaTeX", sum(1 for s in seed if s["formulas"]), "| decimais com ponto", len(pend["decimais_com_ponto_conferir"]))
    print("so ref de banca", len(pend["referencia_so_de_banca"]), "| expires", len(pend["atualizacao_vigencia"]), "| ref_date assumida", len(pend["reference_date_assumida"]))


if __name__ == "__main__":
    main()
