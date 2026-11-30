"""Fluxo de conteúdo EXTERNO (acervo OpenStax/REAMAT/KS2 do pacote ChatGPT). Local, sem rede, sem escrita no pipeline autoral.
Etapas: `validar` (estrutura+hashes+licença+HTML permitido) -> `contagens` -> `piloto-obj [N]` (seleção estratificada, dedupe, exclusões).
Itens externos NUNCA entram como `autoral`: origem=externa_recurso_aberto, proveniência/licença preservadas, embaralhamento desabilitado."""
import csv, glob, hashlib, json, os, re, sys, collections
D = os.path.dirname(os.path.abspath(__file__)); C = os.path.dirname(D)
PK = os.path.join(D, "pacote_chatgpt", "aprovaura-acervo-externo")
ST = os.path.join(D, "staging"); os.makedirs(ST, exist_ok=True)
sys.path.insert(0, os.path.join(C, "pipeline")); import dedupe as DD, qc
OBRIG = ["id", "hash_conteudo", "enunciado", "alternativas", "gabarito", "licenca", "url_licenca", "atribuicao", "classe_licenca", "fonte_id", "materia", "idioma", "tipo_questao"]
TAGS_OK = {"p", "span", "sub", "sup", "em", "strong", "b", "i", "math", "mrow", "mi", "mn", "mo", "msup", "msub", "msubsup", "mfrac", "msqrt", "mroot", "mtext", "mspace", "mover", "munder", "munderover", "mtable", "mtr", "mtd", "mstyle", "mfenced", "ul", "ol", "li", "br", "table", "tr", "td", "th", "thead", "tbody", "caption", "img", "semantics", "annotation", "mpadded", "menclose", "mphantom", "mmultiscripts", "none", "mprescripts", "a", "div", "tfoot", "colgroup", "col", "cite", "code", "pre", "q", "blockquote", "figure", "figcaption", "dl", "dt", "dd", "hr", "small", "sc", "u", "s"}
POSICAO = re.compile(r"\b(all|none|neither|both) of the (above|following|answers|choices)\b|\b(a|b|c|d) (and|or|&) (a|b|c|d)\b|\bboth \(?[abcd]\)?\b|\b(above|previous|preceding) (answer|choice|statement)s?\b|\ball the above\b|\bnone of these\b", re.I)

def _retidas():
    p = os.path.join(ST, "objetivas_piloto_processado.jsonl")
    return {json.loads(l)["original"]["id"] for l in open(p, encoding="utf-8") if '"retida_para_revisao"' in l} if os.path.exists(p) else set()
RETIDAS = _retidas()

def ler():
    return [json.loads(l) for l in open(os.path.join(PK, "QUESTOES_RECURSOS_ABERTOS.jsonl"), encoding="utf-8") if l.strip()]
def csvids(rel, col):
    p = os.path.join(PK, rel); return {r[col] for r in csv.DictReader(open(p, encoding="utf-8"))} if os.path.exists(p) else set()
def txt(h): return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", h or "")).strip()

def validar(R):
    prob = collections.defaultdict(list); ids = set(); hs = set()
    for r in R:
        for k in OBRIG:
            if k == "alternativas" and r["tipo_questao"] != "multipla_escolha": continue
            if r.get(k) in (None, "", []): prob[r["id"]].append("falta:" + k)
        if r["id"] in ids: prob[r["id"]].append("id_duplicado")
        if r["hash_conteudo"] in hs: prob[r["id"]].append("hash_duplicado")
        ids.add(r["id"]); hs.add(r["hash_conteudo"])
        if r.get("classe_licenca") not in ("A", "B"): prob[r["id"]].append("classe_nao_AB")
        if r.get("estado_integracao") != "aguardando_revisao": prob[r["id"]].append("estado")
        if r["tipo_questao"] == "multipla_escolha":
            al = r["alternativas"] or []; aid = {a["id"] for a in al}
            if r["gabarito"].get("alternativa_id") not in aid: prob[r["id"]].append("gabarito_fora_das_alternativas")
            if len(al) not in (4, 5): prob[r["id"]].append("n_alternativas")
        for campo in [r["enunciado"]] + [a["texto"] for a in (r["alternativas"] or [])]:
            for t in set(re.findall(r"</?([a-zA-Z][\w:-]*)", campo or "")):
                if t.lower() not in TAGS_OK: prob[r["id"]].append("tag:" + t)
        if re.search(r"<(script|iframe|object|embed|style)\b|\son\w+\s*=", json.dumps(r, ensure_ascii=False), re.I): prob[r["id"]].append("html_perigoso")
    return prob

def contagens(R):
    c = dict(coletadas=len(R), por_tipo=collections.Counter(r["tipo_questao"] for r in R), por_materia=collections.Counter(r["materia"] for r in R),
             por_idioma=collections.Counter(r["idioma"] for r in R), por_licenca=collections.Counter(r["licenca"] for r in R),
             candidatas_objetivas=sum(1 for r in R if r.get("piloto_objetivo")), traduzidas=0, adaptadas=0, aprovadas_ia=0, aguardando_humana=len(R), publicaveis=0, publicadas=0)
    return {k: (dict(v) if isinstance(v, collections.Counter) else v) for k, v in c.items()}

def piloto_obj(R, n):
    pend = csvids("PENDENCIAS_VALIDACAO.csv", "id"); dup = csvids("auditoria/POSSIVEIS_DUPLICATAS.csv", "id") | csvids("auditoria/POSSIVEIS_DUPLICATAS.csv", "candidato_anterior")
    cand = [r for r in R if r.get("piloto_objetivo") and r["tipo_questao"] == "multipla_escolha" and len(r["alternativas"]) == 4]
    rej = collections.Counter(); ok = []
    for r in cand:
        al = " ".join(a["texto"] for a in r["alternativas"]); e = txt(r["enunciado"])
        if r["id"] in pend: rej["pendencia_validacao"] += 1; continue
        if r["id"] in dup: rej["possivel_duplicata"] += 1; continue
        if POSICAO.search(txt(al)) or POSICAO.search(e): rej["depende_da_posicao"] += 1; continue
        if r.get("precisa_imagem") or r.get("precisa_texto_apoio"): rej["precisa_imagem_ou_apoio"] += 1; continue
        if len(e) < 25: rej["enunciado_curto"] += 1; continue
        if r["id"] in RETIDAS: rej["retida_no_piloto"] += 1; continue
        if r["materia"] == "estatistica" and len(re.findall(r"\d", e)) < 2: rej["estatistica_sem_dados_no_enunciado"] += 1; continue
        if len({txt(a["texto"]).lower() for a in r["alternativas"]}) < 4: rej["alternativas_repetidas"] += 1; continue
        ok.append(r)
    # dedupe interno por assinatura (apenas aponta; nada é apagado)
    vistos = {}; limpos = []
    for r in ok:
        k = DD.exact_key(txt(r["enunciado"]) + " " + " ".join(txt(a["texto"]) for a in r["alternativas"]))
        if k in vistos: rej["duplicata_exata_interna"] += 1; continue
        vistos[k] = 1; limpos.append(r)
    # dedupe contra legado/staging (idioma distinto: apenas confere exatidão)
    ex = set()
    for f in glob.glob(os.path.join(C, "batches", "*", "estado", "questoes.jsonl")):
        for l in open(f, encoding="utf-8"):
            q = json.loads(l)
            if q.get("enunciado"): ex.add(DD.exact_key(q["enunciado"]))
    limpos = [r for r in limpos if DD.exact_key(txt(r["enunciado"]) + " " + " ".join(txt(a["texto"]) for a in r["alternativas"])) not in ex]
    # estratificação: cotas por matéria e tópicos espalhados (round-robin)
    cota = {"biologia": int(n * .5), "fisica": int(n * .3), "estatistica": n - int(n * .5) - int(n * .3) - 1, "matematica": 1}
    sel = []
    for m, q in cota.items():
        por = collections.defaultdict(list)
        for r in sorted((x for x in limpos if x["materia"] == m), key=lambda x: x["id"]): por[r["topico"]].append(r)
        fila = list(por.values()); i = 0
        while sum(1 for s in sel if s["materia"] == m) < q and any(fila):
            if fila[i % len(fila)]: sel.append(fila[i % len(fila)].pop(0))
            i += 1
            if i > 10000: break
    return sel, rej, len(cand), len(limpos)

def registro(r):
    """Cópia fiel + marcação de origem externa; explicações/traduções entram em campos SEPARADOS depois."""
    return dict(origem_tipo="externa_recurso_aberto", fluxo="externo_objetivo", estado_externo="candidata_piloto", original=r,
                traducoes={"pt": None, "es": None}, explicacao_aprendizado_aprendiz=None, mapeamento=dict(materia=r["materia"], topico=r["topico"], subtopico=r["subtopico"], categorias_estudo=["estudo_recurso_aberto"], dificuldade=None),
                rotulo_exibicao="Exercício de material educacional aberto (adaptação para estudo) — não é questão de ENEM, vestibular ou concurso", embaralhamento="desabilitado_original")

def piloto_disc(R, n):
    """Discursivas -> candidatas a adaptação objetiva: resposta curta e única publicada pela fonte, sem imagem/partes; só CC BY (CC BY-SA fica fora do piloto: exige ShareAlike)."""
    pend = csvids("PENDENCIAS_VALIDACAO.csv", "id"); dup = csvids("auditoria/POSSIVEIS_DUPLICATAS.csv", "id") | csvids("auditoria/POSSIVEIS_DUPLICATAS.csv", "candidato_anterior")
    rej = collections.Counter(); ok = collections.defaultdict(list); vistos = set()
    for r in R:
        if r["tipo_questao"] != "discursiva": continue
        e = txt(r["enunciado"]); a = txt(r["gabarito"].get("resposta_original"))
        if r["licenca"] != "CC-BY-4.0" or not r.get("adaptacao_permitida"): rej["licenca_sem_adaptacao_no_piloto"] += 1; continue
        if r["id"] in pend or r["id"] in dup: rej["pendencia_ou_duplicata"] += 1; continue
        if r.get("precisa_imagem") or r.get("precisa_texto_apoio") or r.get("imagens"): rej["imagem_ou_apoio"] += 1; continue
        if re.search(r"\(\s?[a-d]\s?\)|[a-d]\.\s|figure|graph|table|diagram|shown|explain|describe|discuss|why", e + " " + a, re.I): rej["multiplas_partes_ou_aberta"] += 1; continue
        if not (3 <= len(a) <= 70) or not (40 <= len(e) <= 420): rej["tamanho_fora_da_faixa"] += 1; continue
        if e in vistos: rej["duplicata_interna"] += 1; continue
        vistos.add(e); ok[r["materia"]].append(r)
    cota = {"fisica": 14, "matematica": 10, "quimica": 10, "estatistica": 8, "biologia": 5, "economia": 3}
    sel = []
    for m, q in cota.items():
        por = collections.defaultdict(list)
        for r in sorted(ok[m], key=lambda x: x["id"]): por[r["topico"]].append(r)
        fila = list(por.values()); i = got = 0
        while got < q and any(fila) and i < 20000:
            if fila[i % len(fila)]: sel.append(fila[i % len(fila)].pop(0)); got += 1
            i += 1
    return sel[:n], rej, {m: len(v) for m, v in ok.items()}

def registro_disc(r):
    return dict(origem_tipo="externa_recurso_aberto", fluxo="externo_adaptacao_objetiva", estado_externo="candidata_adaptacao", original=r,
                adaptacao=dict(situacao_problema=None, resposta_correta_fonte=txt(r["gabarito"].get("resposta_original")), alternativas=None, gabarito_adaptado=None, erros_tipicos=None, alteracoes=[], traducoes={"pt": None, "es": None}),
                rotulo_exibicao="Adaptação de exercício de material educacional aberto — não é questão oficial nem autoria integral do AprovaAura", licenca_adaptacao=r["licenca"])

PK2 = os.path.join(D, "pacote_v2", "aprovaura-acervo-externo-v2")
def ler_v2():
    return [json.loads(l) for l in open(os.path.join(PK2, "QUESTOES_CANONICAS.jsonl"), encoding="utf-8") if l.strip()]

def validar_v2(R2, R1):
    prob = collections.defaultdict(list); ids1 = {r["id"] for r in R1}; hs1 = {r["hash_conteudo"] for r in R1}; ids = set(); hs = set()
    for r in R2:
        for k in ("id", "hash_conteudo", "enunciado", "alternativas", "gabarito", "licenca", "atribuicao", "fonte_id", "materia", "idioma", "tipo_questao"):
            if r.get(k) in (None, "", []): prob[r["id"]].append("falta:" + k)
        if r["id"] in ids or r["id"] in ids1: prob[r["id"]].append("id_duplicado")
        if r["hash_conteudo"] in hs or r["hash_conteudo"] in hs1: prob[r["id"]].append("hash_duplicado")
        ids.add(r["id"]); hs.add(r["hash_conteudo"])
        if r.get("estado_integracao") != "aguardando_revisao": prob[r["id"]].append("estado")
        aid = {a["id"] for a in r.get("alternativas") or []}
        g = r["gabarito"].get("alternativa_id") if isinstance(r.get("gabarito"), dict) else None
        if g not in aid: prob[r["id"]].append("gabarito_fora_das_alternativas")
        if r.get("licenca") == "CC-BY-SA-4.0" and not r.get("share_alike"): prob[r["id"]].append("sharealike_nao_marcado")
        if re.search(r"<(script|iframe|object|embed|style)|\son\w+\s*=", json.dumps(r, ensure_ascii=False), re.I): prob[r["id"]].append("html_perigoso")
        for im in r.get("imagens") or []:
            f = im.get("arquivo") if isinstance(im, dict) else None
            if f and not os.path.exists(os.path.join(PK2, f)): prob[r["id"]].append("midia_ausente")
    return prob

def piloto_pt(R2):
    sel = [r for r in R2 if r["idioma"] in ("pt", "pt-BR") and r["tipo_questao"] == "multipla_escolha"]
    sel.sort(key=lambda r: (r["fonte_id"] != "leia-rodrigo-leao", r["id"]))
    return sel

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "validar"; R = ler()
    if cmd == "validar":
        p = validar(R); print("registros", len(R), "com problema", len(p)); print(collections.Counter(x.split(":")[0] for v in p.values() for x in v))
    elif cmd == "contagens":
        c = contagens(R); json.dump(c, open(os.path.join(ST, "contagens_externo.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(json.dumps(c, ensure_ascii=False, indent=1))
    elif cmd == "piloto-obj":
        n = int(sys.argv[2]) if len(sys.argv) > 2 else 48; sel, rej, nc, nl = piloto_obj(R, n)
        with open(os.path.join(ST, "objetivas_piloto.jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for r in sel: f.write(json.dumps(registro(r), ensure_ascii=False) + "\n")
        print(f"candidatas 4alt {nc}; limpas {nl}; piloto {len(sel)}; rejeições {dict(rej)}; por matéria {dict(collections.Counter(r['materia'] for r in sel))}; letras {dict(collections.Counter(r['gabarito']['rotulo'] for r in sel))}")
    elif cmd == "lote-obj":
        n = int(sys.argv[2]); nome = sys.argv[3]; sel, rej, nc, nl = piloto_obj(R, 100000)
        feitos = {json.loads(l)["original"]["id"] for f in ("objetivas_piloto_processado.jsonl",) for l in open(os.path.join(ST, f), encoding="utf-8") if l.strip()}
        for f in glob.glob(os.path.join(ST, "objetivas_lote*.jsonl")): feitos |= {json.loads(l)["original"]["id"] for l in open(f, encoding="utf-8") if l.strip()}
        rest = [r for r in sel if r["id"] not in feitos]; por = collections.defaultdict(list)
        for r in rest: por[r["materia"]].append(r)
        cota = {"biologia": int(n * .5), "fisica": int(n * .35)}; cota["estatistica"] = n - sum(cota.values()); out = []
        if len(sys.argv) > 4: cota = dict(zip(("biologia", "fisica", "estatistica"), map(int, sys.argv[4].split(","))))
        for m, q in cota.items(): out += por[m][:q]
        with open(os.path.join(ST, f"objetivas_{nome}.jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for r in out: f.write(json.dumps(registro(r), ensure_ascii=False) + "\n")
        print(f"limpas {nl}; ja feitas {len(feitos)}; restantes {len(rest)}; lote {len(out)}", dict(collections.Counter(r["materia"] for r in out)), "letras", dict(collections.Counter(r["gabarito"]["rotulo"] for r in out)))
    elif cmd == "piloto-disc":
        n = int(sys.argv[2]) if len(sys.argv) > 2 else 50; sel, rej, disp = piloto_disc(R, n)
        with open(os.path.join(ST, "discursivas_piloto.jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for r in sel: f.write(json.dumps(registro_disc(r), ensure_ascii=False) + "\n")
        print(f"piloto {len(sel)}; disponíveis após filtros {disp}; rejeições {dict(rej)}; por matéria {dict(collections.Counter(r['materia'] for r in sel))}")
    elif cmd == "v2-validar":
        R2 = ler_v2(); p = validar_v2(R2, R); print("v2 registros", len(R2), "com problema", len(p), dict(collections.Counter(x.split(":")[0] for v in p.values() for x in v)))
        print("por matéria", dict(collections.Counter(r["materia"] for r in R2))); print("por fonte", dict(collections.Counter(r["fonte_id"] for r in R2))); print("tipos", dict(collections.Counter(r["tipo_questao"] for r in R2)))
    elif cmd == "v2-piloto-pt":
        sel = piloto_pt(ler_v2())
        with open(os.path.join(ST, "v2_portugues_piloto.jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for r in sel: f.write(json.dumps(registro(r), ensure_ascii=False) + "\n")
        print("piloto pt", len(sel), dict(collections.Counter(r["fonte_id"] for r in sel)), "letras", dict(collections.Counter(r["gabarito"].get("rotulo") for r in sel)))
