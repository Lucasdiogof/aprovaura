"""Detectores DETERMINÍSTICOS de defeitos de CONTEÚDO (não de formatação) de uma questão. Zero rede, zero custo.
Usados (1) pela auditoria do acervo (tool/content/qualidade/auditoria_acervo.py) e (2) pelo pipeline de novas questões (qc.conteudo -> run.py).
Entrada: dict com enunciado, alternativas (list[str]), gabarito (int), explicacao, materia. Saída: list[dict(tipo, severidade, evidencia, opcao_sugerida?)].
Severidade: alta (bloqueia na geração), media (revisão obrigatória), baixa (aviso/telemetria). Detectores NÃO decidem gabarito: sugerem.
Tipos: alternativas_repetidas, alternativas_quase_repetidas, alternativa_contida_em_outra, explicacao_contradiz_gabarito, gabarito_suspeito,
explicacao_superficial, enunciado_truncado, dependente_de_imagem, dependente_de_texto, placeholder, desatualizada, pista_de_formato, todas_as_anteriores."""
import difflib, re, unicodedata

VERSAO = "qc-conteudo-1"
TIPOS = ("alternativas_repetidas", "alternativas_quase_repetidas", "alternativa_contida_em_outra", "explicacao_contradiz_gabarito", "gabarito_suspeito",
         "explicacao_superficial", "enunciado_truncado", "dependente_de_imagem", "dependente_de_texto", "placeholder", "desatualizada",
         "pista_de_formato", "todas_as_anteriores", "ambiguidade_possivel")
LETRAS = "ABCDE"  # 4 ou 5 alternativas; letras além do total da questão são ignoradas
LINGUA = {"portugues", "redacao", "literatura", "ingles", "espanhol", "redacao_oficial"}  # pares mínimos de pontuação/crase/acentuação são o conteúdo
STOP = {"de", "da", "do", "das", "dos", "a", "o", "as", "os", "e", "ou", "que", "com", "para", "por", "em", "no", "na", "nos", "nas", "um", "uma", "ao", "à",
        "se", "é", "são", "foi", "ser", "como", "entre", "sobre", "pelo", "pela", "seu", "sua", "qual", "quais", "of", "the", "to", "in", "and", "el", "la", "los", "las", "y"}


def norm(s):
    s = unicodedata.normalize("NFD", (s or "").lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", " ", s)).strip()


def _f(tipo, sev, ev, op=None):
    d = {"tipo": tipo, "severidade": sev, "evidencia": ev[:400]}
    if op is not None: d["opcao_sugerida"] = op
    return d


def _nums(s): return sorted(re.findall(r"\d+(?:[.,]\d+)?", s or ""))
def _toks(s): return {t for t in norm(s).split() if len(t) > 2}


# ---- (a) repetição -----------------------------------------------------------------------------------------------------------------
def exato(s):
    """Forma de comparação que PRESERVA acento, sinal e dígito (+76 != -76; 'à' != 'a'): só caixa, espaços e ponto final."""
    return re.sub(r"\s+", " ", unicodedata.normalize("NFC", s or "").casefold()).strip().rstrip(".;").strip()


def _tokacc(s): return re.findall(r"\w+", unicodedata.normalize("NFC", s or "").casefold())
def _simbolos(s): return re.sub(r"[\w\s.,;:!?'\"“”()\[\]-]", "", s or "") + "".join(re.findall(r"(?<!\w)[-+−](?=\d)", s or ""))


def alternativas_repetidas(q):
    alts = q["alternativas"]; out = []
    for i in range(len(alts)):
        for j in range(i + 1, len(alts)):
            if exato(alts[i]) and exato(alts[i]) == exato(alts[j]):
                out.append(_f("alternativas_repetidas", "alta", f"{LETRAS[i]} e {LETRAS[j]} idênticas: {alts[i][:90]!r}")); continue
            ti, tj = _tokacc(alts[i]), _tokacc(alts[j])
            if len(alts[i]) >= 20 and ti and ti == tj and _simbolos(alts[i]) == _simbolos(alts[j]):  # só pontuação/espaçamento difere
                out.append(_f("alternativas_quase_repetidas", "baixa" if q.get("materia") in LINGUA else "media", f"{LETRAS[i]} e {LETRAS[j]} diferem só em pontuação/caixa: {alts[i][:70]!r} | {alts[j][:70]!r}")); continue
            si, sj = set(ti), set(tj)
            if len(si) >= 8 and len(sj) >= 8 and _nums(alts[i]) == _nums(alts[j]) and len(si & sj) / len(si | sj) >= 0.9:
                out.append(_f("alternativas_quase_repetidas", "baixa", f"{LETRAS[i]} e {LETRAS[j]} com >=90% das palavras iguais: confirmar que a diferença é decisiva: {alts[i][:60]!r} | {alts[j][:60]!r}"))
    return out


# ---- (b)/(c) gabarito x explicação ---------------------------------------------------------------------------------------------------
_REF_OK = re.compile(r"(?:alternativa|letra|op[cç][aã]o|item|gabarito)\s*(?:correta\s*)?(?:[ée]\s*)?(?:a\s+)?(?:letra\s+)?\(?([A-E])\)?\b(?:\s*[ée]\s*a?\s*(?:correta|certa|verdadeira))", re.I)
_CORRETA_LETRA = re.compile(r"(?:resposta|gabarito|alternativa|op[cç][aã]o)\s+(?:correta|certa)\s*(?:[ée]|:)?\s*(?:a\s+)?(?:alternativa\s+|letra\s+)?\(?([A-E])\)?(?![A-Za-zÀ-ÿ])", re.I)
_LETRA_INCORRETA = re.compile(r"(?:alternativa|letra|op[cç][aã]o|item)\s+\(?([A-E])\)?\s+(?:[ée]|est[aá]|fica|seria)?\s*(?:a\s+)?(?:incorreta|errada|falsa|inv[aá]lida)", re.I)
_LETRA_CORRETA = re.compile(r"(?:alternativa|letra|op[cç][aã]o|item)\s+\(?([A-E])\)?\s+(?:[ée]|est[aá])\s*(?:a\s+)?(?:correta|certa|verdadeira)", re.I)
_PAREN_INC = re.compile(r"(?<![A-Za-z])\(([A-E])\)\s*(?:[ée]|est[aá])?\s*(?:incorreta|errada|falsa)", re.I)


def gabarito_vs_explicacao(q):
    out = []; e = q.get("explicacao") or ""; g = q["gabarito"]; L = LETRAS[g]
    ok = set(LETRAS[:len(q.get("alternativas") or LETRAS[:4])])
    inc = {m.upper() for m in _LETRA_INCORRETA.findall(e)} | {m.upper() for m in _PAREN_INC.findall(e)}
    cor = {m.upper() for m in _LETRA_CORRETA.findall(e)} | {m.upper() for m in _CORRETA_LETRA.findall(e)}
    inc &= ok; cor &= ok
    if L in inc and L not in cor:
        out.append(_f("explicacao_contradiz_gabarito", "alta", f"a explicação chama a alternativa {L} (gabarito) de incorreta"))
    outras = cor - {L}
    if outras and L not in cor:
        o = sorted(outras)[0]
        out.append(_f("explicacao_contradiz_gabarito", "alta", f"a explicação declara correta a alternativa {o}, mas o gabarito é {L}", LETRAS.index(o)))
    elif outras:
        out.append(_f("explicacao_contradiz_gabarito", "media", f"a explicação declara corretas {sorted(cor)} (gabarito {L})"))
    return out


_VALOR_CORRETO = re.compile(r"(?:valor|resposta|resultado|gabarito|alternativa|op[cç][aã]o)\s+(?:correto|correta|certo|certa)\s*(?:[ée]|:|=)\s*(?:de\s+|igual a\s+)?([+\-−]?\s?\d[\d.,]*\s?%?)", re.I)


def _num(s):
    s = re.sub(r"[\s%]", "", s.replace("−", "-"))
    s = s.replace(".", "").replace(",", ".") if "," in s else (s.replace(".", "") if re.fullmatch(r"[+-]?\d{1,3}(\.\d{3})+", s) else s)
    try: return float(s)
    except ValueError: return None


def valor_correto_diverge(q):
    """A explicação diz 'o valor correto é X' e X é (numericamente) OUTRA alternativa que não a marcada."""
    m = _VALOR_CORRETO.search(q.get("explicacao") or "")
    if not m: return []
    x = _num(m.group(1)); alts = q["alternativas"]; g = q["gabarito"]
    if x is None: return []
    pos = [i for i, a in enumerate(alts) if any(_num(t) == x for t in re.findall(r"[+\-−]?\d[\d.,]*", a))]
    if pos and g not in pos and len(pos) == 1:
        return [_f("explicacao_contradiz_gabarito", "alta", f"a explicação afirma 'valor correto é {m.group(1).strip()}', que só aparece na alternativa {LETRAS[pos[0]]} (gabarito {LETRAS[g]})", pos[0])]
    return []


def gabarito_lexical(q):
    """Sinal fraco: a explicação 'fala' muito mais de outra alternativa do que da marcada (só prioriza revisão cega; nunca decide)."""
    alts = q["alternativas"]; e = _toks(q.get("explicacao"))
    if len(e) < 12: return []
    ov = [len(_toks(a) & e) / (len(_toks(a)) or 1) for a in alts]; g = q["gabarito"]
    melhor = max(range(len(alts)), key=lambda i: ov[i])
    if melhor != g and ov[melhor] >= 0.8 and ov[g] <= 0.35 and len(_toks(alts[g])) >= 4:
        return [_f("gabarito_suspeito", "baixa", f"sobreposição lexical com a explicação: marcada {LETRAS[g]}={ov[g]:.2f}, {LETRAS[melhor]}={ov[melhor]:.2f}", melhor)]
    return []


_SUPERF = re.compile(r"\b(incorret|errad|falsa|n[aã]o (?:est[aá]|[ée]|procede|corresponde)|descart|distrator|equivoc|inadequad)", re.I)


def explicacao_superficial(q):
    e = (q.get("explicacao") or "").strip(); alts = q["alternativas"]; g = q["gabarito"]; sev = None; why = []
    if len(e) < 60: return [_f("explicacao_superficial", "media", f"explicação com {len(e)} caracteres")]
    ne, nc = norm(e), norm(alts[g])
    if len(e) < 1.6 * len(alts[g]) + 60 and (nc in ne or difflib.SequenceMatcher(None, nc, ne[:len(nc) + 20]).ratio() > 0.8):
        why.append("apenas repete a alternativa correta")
    if len(e) < 110 and not _SUPERF.search(e) and not re.search(r"\b(porque|pois|j[aá] que|uma vez que|ou seja|portanto|logo|assim|visto que|devido|por isso|resulta|ocorre|equivale)\b", e, re.I):
        why.append("sem justificativa causal nem descarte das demais")
    if why: return [_f("explicacao_superficial", "baixa", "; ".join(why))]
    return []


# ---- (f) enunciado incompleto / dependente de algo ausente ---------------------------------------------------------------------------
_IMG = re.compile(r"\b(figura|imagem|gr[aá]fico|charge|tirinha|foto(?:grafia)?|mapa|ilustra[cç][aã]o|diagrama|esquema|cartaz|infogr[aá]fico|banner|captura de tela)\s+(abaixo|a seguir|acima|ao lado|anexa|seguinte)\b|\b(abaixo|a seguir|acima|seguinte)\s+(figura|imagem|gr[aá]fico|charge|tirinha|mapa|ilustra[cç][aã]o|diagrama|esquema|cartaz)\b|\b(observe|analise|veja|considere|com base n)[oa]?s?\s+(a|o|na|no)\s+(figura|imagem|gr[aá]fico|charge|tirinha|foto|ilustra[cç][aã]o|mapa|diagrama|esquema|cartaz)\b|\b(na|pela) (figura|charge|tirinha|foto)\b", re.I)
_TXT = re.compile(r"\b(texto|trecho|poema|fragmento|cr[oô]nica|artigo|reportagem|manchete|an[uú]ncio|par[aá]grafo|excerto|letra da m[uú]sica|can[cç][aã]o|soneto|conto|f[aá]bula|not[ií]cia|carta|tabela|quadro)\s+(abaixo|a seguir|acima|seguinte)\b|\b(abaixo|a seguir|acima)\s+(o\s+)?(texto|trecho|poema|fragmento|cr[oô]nica|reportagem|excerto|soneto|conto|tabela|quadro)\b|\b(leia|observe)\s+(o|a|os|as)\s+(texto|trecho|poema)\b|\b(no|do|pelo)\s+mesmo\s+(texto|trecho|poema|gr[aá]fico)\b", re.I)
_PLACE = re.compile(r"\[\s*\.{2,}\s*\]|\(\s*\.{3}\s*\)|\bXXX+\b|\bTODO\b|\bINSERIR\b|\blorem ipsum\b|\{\{|\}\}|</?(?:script|iframe|img|div|span|br|p|b|i|a)\b[^>]*>|^\s*\.{3}|\.{3}\s*$")


def _tem_conteudo_embutido(e):
    return bool(re.search(r":\s*\S.{50,}", e, re.S)) or e.count("'") >= 2 or "\n" in e or e.count('"') >= 2 or e.count("“") >= 1 or e.count("«") >= 1 or "|" in e or len(e) > 420 or bool(re.search(r"\b[A-Za-z]\)|\bI\s*[-–.)]\s|\b1\s*[-–.)]\s", e))


def enunciado_incompleto(q):
    e = (q.get("enunciado") or "").strip(); out = []
    if _PLACE.search(e): out.append(_f("placeholder", "alta", f"marcador/placeholder no enunciado: {_PLACE.search(e).group(0)!r}"))
    for a in q["alternativas"]:
        if _PLACE.search(a) and not re.search(r"\.{3}", a): out.append(_f("placeholder", "alta", f"placeholder em alternativa: {a[:60]!r}")); break
    if _IMG.search(e) and not _tem_conteudo_embutido(e):
        out.append(_f("dependente_de_imagem", "alta", f"remete a recurso visual ausente: {_IMG.search(e).group(0)!r}"))
    elif _TXT.search(e) and not _tem_conteudo_embutido(e) and len(e) < 330:
        out.append(_f("dependente_de_texto", "media", f"remete a texto/tabela não incluído: {_TXT.search(e).group(0)!r}"))
    fim = re.sub(r"[\s\"”')\]]+$", "", e)
    if fim:
        # Enunciado "aberto" (termina em 'é', 'que', 'de'...) é padrão legítimo quando as alternativas o completam (começam em minúscula).
        # Só é truncamento quando as alternativas são sentenças completas (maiúscula + ponto final) e o enunciado não fecha.
        completas = sum(1 for a in q["alternativas"] if a[:1].isupper() and a.rstrip().endswith(".") and len(a.split()) >= 4)
        ult = norm(fim.split()[-1]) if fim.split() else ""
        if fim[-1] not in ".?!:…)" and (fim[-1] in ",;" or ult in STOP) and completas >= 3:
            out.append(_f("enunciado_truncado", "media", f"enunciado sem fecho ({fim[-25:]!r}) e alternativas são sentenças completas"))
        elif fim[-1] in ",;" and completas == 0 and fim.endswith((",", ";")) and len(fim) < 60:
            out.append(_f("enunciado_truncado", "baixa", f"enunciado curto terminado em vírgula: {fim[-40:]!r}"))
        elif e[:1].islower() and not re.match(r"^[a-z]\)|^\d", e) and not q["alternativas"][0][:1].isupper() is False:
            out.append(_f("enunciado_truncado", "baixa", f"enunciado começa em minúscula: {e[:30]!r}"))
    return out


# ---- (g) pistas de formato -----------------------------------------------------------------------------------------------------------
_ABS = re.compile(r"\b(sempre|nunca|jamais|apenas|somente|exclusivamente|unicamente|invariavelmente|totalmente|em nenhuma hip[oó]tese|necessariamente|absolutamente|todos os casos|em hip[oó]tese alguma)\b", re.I)
_TODAS = re.compile(r"^\W*(todas|nenhuma) (as |das )?(anteriores|alternativas|op[cç][oõ]es|acima)\b|\b(todas|nenhuma) (as |das )?(anteriores|alternativas acima|op[cç][oõ]es acima)\b|^\W*(as )?(alternativas|op[cç][oõ]es|itens) [a-d] e [a-d] (est[aã]o|s[aã]o|corret)|^\W*(ambas|as duas) (as )?(alternativas|afirmativas|assertivas|op[cç][oõ]es|anteriores)|todas (est[aã]o|as afirmativas)\b[^.]{0,15}corret|nenhuma est[aá] correta", re.I)


def pistas_de_formato(q):
    """Conta pistas que apontam a correta; só gera flag com >=2 pistas simultâneas (uma sozinha é ruído estatístico)."""
    alts = q["alternativas"]; g = q["gabarito"]; out = []; pistas = []
    for a in alts:
        if _TODAS.search(a): out.append(_f("todas_as_anteriores", "media", f"alternativa dependente de posição/outras: {a[:70]!r}")); break
    n = len(alts); L = [len(a) for a in alts]; outros = [L[i] for i in range(n) if i != g]; m = sum(outros) / (n - 1)
    if L[g] == max(L) and L.count(max(L)) == 1 and L[g] >= 1.35 * m and L[g] - max(outros) >= 12: pistas.append(f"correta {L[g]/m:.1f}x mais longa que a média das demais")
    ab = [len(_ABS.findall(a)) > 0 for a in alts]
    if not ab[g] and sum(ab[i] for i in range(n) if i != g) >= 2: pistas.append("absolutos em >=2 distratores e na correta não")
    pf = [a.rstrip().endswith(".") for a in alts]
    if pf[g] and not any(pf[i] for i in range(n) if i != g): pistas.append("só a correta termina com ponto final")
    if (not pf[g]) and all(pf[i] for i in range(n) if i != g): pistas.append("só a correta sem ponto final")
    pw = [(norm(a).split() or [""])[0] for a in alts]
    if len({pw[i] for i in range(n) if i != g}) == 1 and pw[g] != pw[(g + 1) % n] and len(pw[(g + 1) % n]) > 2: pistas.append(f"paralelismo quebrado: distratores iniciam com {pw[(g+1)%n]!r}, correta com {pw[g]!r}")
    vg = [a.count(",") + a.count(";") for a in alts]
    if vg[g] >= 2 and vg[g] == max(vg) and vg.count(max(vg)) == 1 and max(vg[i] for i in range(n) if i != g) == 0: pistas.append("só a correta tem vírgulas/enumeração")
    if len(pistas) >= 2: out.append(_f("pista_de_formato", "baixa", "; ".join(pistas)))
    return out


# ---- (e) desatualização ---------------------------------------------------------------------------------------------------------------
# (regex, mensagem, severidade, exceção: se o texto também casar, não sinaliza)
DESATUALIZADO = [
    (r"\bLei\s*(n[ºo.]?\s*)?8\.?666\b", "Lei 8.666/93 revogada pela Lei 14.133/2021 (efeitos plenos desde 30/12/2023)", "media", r"14\.?133|revogad|hist[oó]ric"),
    (r"\bLei\s*(n[ºo.]?\s*)?10\.?520\b|\bpreg[aã]o\b[^.]{0,40}\bLei\s*10", "Lei 10.520/2002 (pregão) revogada pela Lei 14.133/2021", "media", r"14\.?133|revogad"),
    (r"\bRDC\b[^.]{0,60}12\.?462|\bLei\s*(n[ºo.]?\s*)?12\.?462\b", "Lei 12.462/2011 (RDC) revogada pela Lei 14.133/2021", "media", r"14\.?133|revogad"),
    (r"\bLei\s*(n[ºo.]?\s*)?8\.?429\b|\bimprobidade\b[^.]{0,80}\bdolo ou culpa\b", "Lei 8.429/92 alterada pela Lei 14.230/2021 (improbidade só dolosa; fim da modalidade culposa)", "media", r"14\.?230"),
    (r"\bEC\s*95\b|Emenda Constitucional\s*(n[ºo.]?\s*)?95\b|teto de gastos", "Teto de gastos (EC 95/2016) substituído pelo arcabouço fiscal (LC 200/2023)", "media", r"200/2023|arcabou[cç]o|revogad"),
    (r"Minist[eé]rio da Economia", "Ministério da Economia extinto em 2023 (Fazenda, Planejamento, Gestão e Desenvolvimento, Indústria e Comércio)", "media", r"extint|2019|2022|2020"),
    (r"Minist[eé]rio do Trabalho e Emprego\b.*Minist[eé]rio da Previd", "conferir nomes de ministérios (Trabalho e Emprego recriado em 2023)", "baixa", r"$^"),
    (r"CPC\s*/?\s*(de\s*)?1973|C[oó]digo de Processo Civil de 1973|C[oó]digo Civil de 1916", "código revogado (CPC/1973 -> Lei 13.105/2015; CC/1916 -> Lei 10.406/2002)", "media", r"revogad|hist[oó]ric|antigo"),
    (r"\bFundef\b|Lei\s*(n[ºo.]?\s*)?11\.?494", "Fundef/Lei 11.494 substituídos pelo Fundeb permanente (EC 108/2020, Lei 14.113/2020)", "media", r"14\.?113|108/2020|hist[oó]ric"),
    (r"\bPNE\b[^.]{0,40}2014\s*[-–a]\s*2024|Lei\s*(n[ºo.]?\s*)?13\.?005", "PNE 2014-2024 expirou (nova versão em tramitação)", "baixa", r"expir|vigor at[eé]"),
    (r"Novo Ensino M[eé]dio|Lei\s*(n[ºo.]?\s*)?13\.?415", "Lei 13.415/2017 alterada pela Lei 14.945/2024 (reforma do Ensino Médio)", "baixa", r"14\.?945"),
    (r"\bAux[ií]lio Brasil\b", "Auxílio Brasil foi substituído pelo Bolsa Família em 2023", "baixa", r"2021|2022|substitu"),
    (r"\bCenso\b[^.]{0,30}2010|\b2010\b[^.]{0,30}\bCenso\b", "Censo 2010 superado pelo Censo 2022 (conferir dado)", "baixa", r"2022"),
    (r"\bTwitter\b", "Twitter renomeado X (2023)", "baixa", r"\bX\b|antigo Twitter|2023"),
    (r"\bFacebook,? Inc\b", "Facebook Inc. renomeada Meta (2021)", "baixa", r"Meta"),
    (r"ISO\s*/?\s*IEC\s*27001\s*:\s*2013|ISO\s*27001\s*:\s*2013", "ISO/IEC 27001 atualizada em 2022", "baixa", r"2022"),
    (r"\bITIL\s*(v\.?\s*)?3\b", "ITIL v3 superado pelo ITIL 4", "baixa", r"ITIL\s*4"),
    (r"\bCOBIT\s*5\b", "COBIT 5 superado pelo COBIT 2019", "baixa", r"2019"),
    (r"\bPMBOK\b[^.]{0,20}\b(5|6|sexta|quinta)\b|Guia PMBOK\W+(6|sexta)", "PMBOK 6 superado pelo PMBOK 7 (2021)", "baixa", r"PMBOK\W+(7|8|s[eé]tima)"),
    (r"\bPlut[aã]o\b[^.]{0,40}\b(nono|9[ºo]|planeta)\b(?![^.]{0,30}an[aã])", "Plutão é planeta-anão desde 2006", "media", r"an[aã]o|rebaixad|2006"),
    (r"aposentadoria por tempo de contribui[cç][aã]o", "EC 103/2019 extinguiu a regra geral (só transição)", "baixa", r"103|transi[cç][aã]o|extint|antes de 2019"),
    (r"\bsal[aá]rio m[ií]nimo\b[^.]{0,40}R\$\s*\d", "valor de salário mínimo muda todo ano", "baixa", r"hipot[eé]tic|fict[ií]ci|suponha"),
    (r"\b(atualmente|hoje em dia|no momento|at[eé] o momento)\b[^.]{0,80}\b(19[89]\d|20[012]\d)\b|\b(19[89]\d|20[012]\d)\b[^.]{0,80}\b(atualmente|hoje em dia)\b", "afirmação 'atual' ancorada em ano passado", "baixa", r"$^"),
    (r"\bMP\s*(n[ºo.]?\s*)?(927|936)\b|Medida Provis[oó]ria\s*(n[ºo.]?\s*)?(927|936)", "MPs trabalhistas da pandemia perderam eficácia em 2020", "media", r"2020|pandemia|perdeu"),
    (r"\bLei\s*(n[ºo.]?\s*)?9\.?099\b[^.]{0,80}\b(40 sal[aá]rios|20 sal[aá]rios)", "conferir competência dos Juizados (40 SM Lei 9.099)", "baixa", r"$^"),
]


def desatualizada(q):
    t = " ".join([q.get("enunciado") or "", q.get("explicacao") or ""] + list(q["alternativas"])); out = []
    for rx, msg, sev, exc in DESATUALIZADO:
        m = re.search(rx, t, re.I | re.S)
        if m and not re.search(exc, t, re.I | re.S): out.append(_f("desatualizada", sev, f"{msg} (trecho: {m.group(0)[:60]!r})"))
    return out


# ---- ambiguidade (sinais: duas alternativas muito próximas entre si e ambas longas) -----------------------------------------------
def ambiguidade_possivel(q):
    alts = q["alternativas"]; g = q["gabarito"]; out = []
    for i in range(len(alts)):
        if i == g: continue
        a, b = norm(alts[g]), norm(alts[i])
        if len(a) >= 40 and len(b) >= 40 and _nums(alts[g]) == _nums(alts[i]):
            ta, tb = _toks(alts[g]), _toks(alts[i]); jac = len(ta & tb) / (len(ta | tb) or 1)
            if 0.75 <= jac < 0.9 or (jac >= 0.9 and len(ta) < 5):
                out.append(_f("ambiguidade_possivel", "baixa", f"distratora {LETRAS[i]} muito próxima da correta {LETRAS[g]} (jaccard={jac:.2f}): confirmar em revisão cega"))
    return out


def avaliar(q):
    """Todas as flags de conteúdo de uma questão (ordem estável). `q` precisa de enunciado, alternativas (4 ou 5), gabarito, explicacao."""
    alts = q.get("alternativas")
    if not isinstance(alts, list) or len(alts) not in (4, 5) or not isinstance(q.get("gabarito"), int) or not 0 <= q["gabarito"] < len(alts): return []
    f = []
    for fn in (alternativas_repetidas, gabarito_vs_explicacao, valor_correto_diverge, gabarito_lexical, explicacao_superficial, enunciado_incompleto, pistas_de_formato, desatualizada, ambiguidade_possivel):
        f += fn(q)
    return f if f else []


def ordenar(flags):
    r = {"alta": 0, "media": 1, "baixa": 2}
    return sorted(flags, key=lambda x: (r[x["severidade"]], x["tipo"]))
