"""Padrão editorial do acervo (pt-BR, en, es): normalizador DETERMINÍSTICO e CONSERVADOR + auditor. Zero rede, zero custo.
Regras e exceções: docs/content/PADRAO_EDITORIAL.md. Nunca altera significado, gabarito, ordem das alternativas, números nem ids.

API (por questão):  normalizar(prompt, options, explanation, locale, qid="") -> dict(prompt, options, explanation, regras=[(campo, regra)])
                    auditar(...) -> lista de códigos de regra que AINDA se aplicariam (vazia = já no padrão)
                    invariantes(antes, depois) -> lista de violações (vazia = seguro)
                    avaliar(q) -> (erros, avisos) para o dict do pipeline (enunciado/alternativas/explicacao/idioma)
CLI: python padrao_editorial.py normalizar <entrada.jsonl> <saida.jsonl>   (jsonl do pipeline: enunciado/alternativas/explicacao/idioma)"""
import json, os, re, sys, unicodedata

VERSAO = "editorial-1"
LOCALES = ("pt-BR", "pt", "en", "es")

# ---------------------------------------------------------------------------------------------------------- correções pontuais
# (prefixo do id, antigo, novo): ortografia verificada à mão (palavra inteira, só pt). O acervo tem erros ortográficos INTENCIONAIS
# (questões de grafia); por isso não há corretor automático de acentos: só esta lista revisada e fechada.
PONTUAIS = [
    ("fb21410f", "metropole", "metrópole"), ("ff9b7d15", "ingremes", "íngremes"), ("850d7d46", "eletroeletronicos", "eletroeletrônicos"),
    ("70aa556a", "Helio Gracie", "Hélio Gracie"), ("79513036", "Uruacu", "Uruaçu"), ("2a6b992c", "centróide", "centroide"),
    ("2a6b992c", "centróides", "centroides"), ("43ad8fe0", "cobrida", "coberta"),
]

# ---------------------------------------------------------------------------------------------------------- utilidades
INVIS = re.compile("[     ​‌‍⁠﻿]")
ZW = re.compile("[​‌‍⁠﻿]")
LATIN = lambda c: c.isalpha() and ord(c) < 0x250 and c not in "×÷"
CODE_LC = {"kill", "ps", "top", "df", "du", "tar", "man", "touch", "ifconfig", "ipconfig", "nslookup", "traceroute", "tracert", "netstat", "systemctl", "apt", "yum", "vim", "nano", "head", "tail", "wc", "sort", "find", "awk", "sed", "ph", "pka", "pkb", "mol", "kg", "km", "cm", "mm", "mg", "ml", "kw", "kwh", "bpm", "hab", "git", "ls", "cd", "pwd", "cat", "grep", "chmod", "chown", "chgrp",
           "whoami", "uname", "mkdir", "rm", "mv", "cp", "sudo", "echo", "ping", "curl", "ssh", "npm", "pip", "docker", "kubectl", "sql", "http", "https", "www",
           "pi", "sen", "sin", "cos", "tan", "log", "ln", "exp", "lim", "mdc", "mmc", "sqrt", "raiz", "mod", "div", "dpi", "pdf", "html", "css", "ip", "tcp", "udp", "dns", "url"}
CODE_LC_PT = {"select", "insert", "update", "delete", "from", "where", "join", "print", "def", "int", "var", "let", "const", "for", "while", "if", "else", "return",
              "import", "true", "false", "null", "none", "funcao", "algoritmo", "inicio", "fim", "se", "senao", "enquanto", "escreva", "leia"}
MATH_CHARS = set("=+−-×÷^²³/<>≤≥≈∑∫√")
SKIP_NEXT = set("([{=_/^²³<>+*|\\")
ARTIGOS = {"o", "a", "e", "é", "à"}
VERBOS = {
    "pt": {"é", "são", "foi", "foram", "era", "será", "serão", "está", "estão", "tem", "têm", "há", "pode", "podem", "deve", "devem", "ocorre", "ocorrem", "possui", "possuem",
           "permite", "permitem", "garante", "define", "definem", "representa", "representam", "significa", "consiste", "indica", "indicam", "mostra", "não", "sempre", "nunca",
           "apenas", "só", "sendo", "faz", "fazem", "usa", "usam", "tornou", "ficou", "serve", "servem", "cria", "criou", "tem", "ter", "precisa", "exige", "impede", "resulta"},
    "en": {"is", "are", "was", "were", "has", "have", "had", "can", "could", "does", "do", "did", "not", "will", "would", "should", "must", "may", "because", "means", "shows",
           "makes", "gives", "uses", "causes", "always", "never", "only", "becomes", "remains"},
    "es": {"es", "son", "fue", "fueron", "era", "será", "está", "están", "tiene", "tienen", "hay", "puede", "pueden", "debe", "deben", "no", "siempre", "nunca", "solo", "sólo",
           "porque", "significa", "muestra", "indica", "permite", "ocurre", "ocurren", "sirve", "causa", "usa", "usan", "representa", "consiste", "define"},
}
PROTEGE_PONTO = re.compile(r"(?:\b\w{1,2}\.\w\.|\betc\.|\bS\.A\.|\b[aAdD]\.C\.|\bu\.c\.|\bu\.m\.|\d\.|\b(?:Dr|Dra|Sr|Sra|Prof|Ex|Art|No|Nº|Fig|Cap|Vol|Ltda|Cia|Inc|Ph\.D|St|Mr|Mrs|Ms|vs)\.|\b[A-Z]\.)$")
ABREV_NAO_INICIO = {"prof", "apud", "aprox", "depto", "págs", "pag", "etc", "fig", "cap", "vol", "dept", "approx"}


def _tipo_enunciado(p):
    """ind = alternativas independentes (pergunta/ordem fechada); colon = ':' ; comp = completa a frase/lacuna/indefinido."""
    s = p.rstrip()
    if not s or re.search(r"_{3,}|\.{3}\s*$|…\s*$", s): return "comp"
    return {"?": "ind", ".": "ind", "!": "ind", ":": "colon"}.get(s[-1], "comp")


def _inicial_letra(o): return o[:1] if o[:1].isalpha() else ""


def _palavras(o): return re.findall(r"[^\W\d_]+(?:['’-][^\W\d_]+)*", o)


def _pode_capitalizar(o, loc):
    """True=capitaliza, False=exceção legítima (código, símbolo, unidade, variável, nome com inicial minúscula). None=já maiúscula/sem letra."""
    c = o[:1]
    if not (c and LATIN(c) and c.islower()): return None
    if "`" in o or re.search(r"[=²³⁰-⁹₀-₉∑√≤≥≈±°]", o) or (re.search(r"\d", o[:12]) and re.search(r"[+−×÷^/*]", o[:20])): return False
    m = re.match(r"[^\W\d_]+(?:['’\-][^\W\d_]+)*", o); tok = m.group(0); nxt = o[m.end():m.end() + 1]
    if any(not (LATIN(ch) or ch in "'’-") for ch in tok) or re.search(r"[a-zà-ÿ][A-ZÀ-Ý]", tok): return False       # grego, sub/sobrescrito, mRNA, pH, iPhone
    if nxt and nxt not in " ,;:.!?)\"”": return False                                                                # a(x), x², f_1, a=b, a/b
    if nxt == "." and o[m.end() + 1:m.end() + 2] not in ("", " "): return False
    t = tok.lower()
    if t in CODE_LC or (loc.startswith("pt") and t in CODE_LC_PT): return False
    if re.match(r"(https?:|www\.|@|#)", o): return False
    if len(tok) == 1:
        if t not in ARTIGOS or len(_palavras(o)) < 3 or any(ch in MATH_CHARS for ch in o): return False
    return True


def _normaliza_conjunto(opts, p, loc, regras):
    """Capitalização de inicial (ind; ou colon quando a maioria já é maiúscula) com tudo-ou-nada por conjunto."""
    tipo = _tipo_enunciado(p)
    ini = [_inicial_letra(o) for o in opts]
    baixas = [i for i, c in enumerate(ini) if c and LATIN(c) and c.islower()]
    if not baixas or tipo not in ("ind", "colon"): return opts
    altas = sum(1 for c in ini if c and c.isupper())
    if tipo == "colon" and altas < 0.75 * len(opts): return opts
    dec = [_pode_capitalizar(opts[i], loc) for i in baixas]
    if not all(d is True for d in dec): return opts
    out = list(opts)
    for i in baixas:
        out[i] = out[i][0].upper() + out[i][1:]
        regras.append(("options", "maiuscula_alternativa"))
    return out


def _termina_ponto(o):
    s = o.rstrip()
    return s.endswith(".") and not s.endswith("..") and not PROTEGE_PONTO.search(s)


def _frase(o, loc):
    ws = _palavras(o)
    if len(ws) < 5 or not o[:1].isupper() or re.search(r"\d.*[=+×÷]|[=×÷√∑]", o) or o.rstrip()[-1:] in ";,:?!…": return False
    base = "pt" if loc.startswith("pt") else loc
    return any(w.lower() in VERBOS[base] for w in ws)


def _pode_receber_ponto(o): return o.rstrip()[-1:].isalnum() or o.rstrip()[-1:] in ")\"”'"


def _pontuacao_final(opts, p, loc, regras):
    n = len(opts); tem = [_termina_ponto(o) for o in opts]; k = sum(tem)
    if any(PROTEGE_PONTO.search(o.rstrip()) and o.rstrip().endswith(".") for o in opts): return opts       # abreviação/ordinal: não mexe
    if any(o.rstrip()[-1:] in ";,…?!:" for o in opts): return opts
    if k == 0 and _tipo_enunciado(p) != "ind": return opts
    if k == n: return opts
    frases = all(_frase(o.rstrip().rstrip("."), loc) for o in opts)
    if k == 0:
        if not frases or not all(_pode_receber_ponto(o) for o in opts): return opts
        regras.extend([("options", "ponto_final_frase")] * n); return [o.rstrip() + "." for o in opts]
    if frases:                                                                                               # misto: frases completas -> todas com ponto
        if not all(_pode_receber_ponto(o) or t for o, t in zip(opts, tem)): return opts
        regras.extend([("options", "ponto_final_frase")] * (n - k)); return [o if t else o.rstrip() + "." for o, t in zip(opts, tem)]
    regras.extend([("options", "ponto_final_removido")] * k)                                                 # misto: fragmentos -> nenhuma com ponto
    return [o.rstrip()[:-1].rstrip() if t else o for o, t in zip(opts, tem)]


def _texto(s, loc, regras, campo):
    """Higiene de espaços e símbolos (idempotente)."""
    if not isinstance(s, str): return s
    o = s
    if ZW.search(o): o = ZW.sub("", o); regras.append((campo, "caractere_invisivel"))
    if INVIS.search(o): o = INVIS.sub(" ", o); regras.append((campo, "nbsp_espaco"))
    n = re.sub(r"(?<=\S)[ \t]{2,}(?=\S)", " ", o)
    if n != o: o = n; regras.append((campo, "espaco_duplo"))
    n = o
    if " | " not in o and "`" not in o:                                                                       # linha de comando: não mexe
        n = re.sub(r"(?<=[\w)\]\"”]) +([,;])(?=\s|$)", r"\1", n)
        n = re.sub(r"(?<=[^\W_\)]) +([.?!])(?=\s|$)", r"\1", n)
    if n != o: o = n; regras.append((campo, "espaco_antes_pontuacao"))
    n = re.sub(r"(?<=[\d)]) x (?=[\d(])", " × ", o)
    if n != o: o = n; regras.append((campo, "multiplicacao_x"))
    n = re.sub(r"(?<=[\d)A-Za-z]) - (?=[\d(A-Za-z])", lambda m: " − " if _menos_ok(o, m) else " - ", o)
    if n != o: o = n; regras.append((campo, "menos_tipografico"))
    if loc == "es":
        n = re.sub(r"(?<=\d) %", "%", o)
        if n != o: o = n; regras.append((campo, "percentual_es"))
    n = re.sub(r"(?<=\b[a-zà-ÿ]{4}\.) (?=[a-zà-ÿ]{3})", lambda m: " ", o)
    t = o.strip()
    if t != o: o = t; regras.append((campo, "espaco_borda"))
    return o


def _menos_ok(o, m):
    a, b = o[:m.start()], o[m.end():]
    ta = re.search(r"[\w)]+$", a); tb = re.match(r"[\w(]+", b)
    if not ta or not tb: return False
    x, y = (re.sub(r"[²³⁰-⁹]", "", t) for t in (ta.group(0), tb.group(0)))
    if re.fullmatch(r"(1[5-9]|20)\d\d", x) and re.fullmatch(r"(1[5-9]|20)\d\d", y): return False            # intervalo de anos
    dig = lambda t: bool(re.match(r"\d", t) or t.endswith(")") or t.startswith("("))
    var = lambda t: bool(re.fullmatch(r"[A-Za-z]{1,2}|\d*[A-Za-z]|[A-Z]{2}", t))
    return (dig(x) or var(x)) and (dig(y) or var(y)) and (dig(x) or dig(y) or "=" in o)


def normalizar(prompt, options, explanation, locale="pt-BR", qid=""):
    loc = "pt" if locale in ("pt-BR", "pt") else locale
    regras = []
    p = _texto(prompt, loc, regras, "prompt")
    o = [_texto(a, loc, regras, "options") for a in options]
    e = _texto(explanation, loc, regras, "explanation") if explanation is not None else None
    for pre, antigo, novo in PONTUAIS:
        if loc == "pt" and qid.startswith(pre):
            rx = re.compile(r"(?<![\w])" + re.escape(antigo) + r"(?![\w])")
            if p and rx.search(p): p = rx.sub(novo, p); regras.append(("prompt", "ortografia_pontual"))
            for i, a in enumerate(o):
                if rx.search(a): o[i] = rx.sub(novo, a); regras.append(("options", "ortografia_pontual"))
            if e and rx.search(e): e = rx.sub(novo, e); regras.append(("explanation", "ortografia_pontual"))
    o = _normaliza_conjunto(o, p, loc, regras)
    o = _pontuacao_final(o, p, loc, regras)
    return {"prompt": p, "options": o, "explanation": e, "regras": regras}


def auditar(prompt, options, explanation, locale="pt-BR", qid=""):
    r = normalizar(prompt, options, explanation, locale, qid)
    return sorted({x[1] for x in r["regras"]})


# ---------------------------------------------------------------------------------------------------------- invariantes
def _canon(s):
    s = unicodedata.normalize("NFC", s or "").casefold().replace("×", "x").replace("−", "-")
    return re.sub(r"\s+", "", s)


def _nums(s): return re.findall(r"\d+(?:[.,]\d+)*", s or "")


def invariantes(antes, depois, pontual=False):
    """antes/depois: dict(prompt, options, explanation). Lista de violações; vazia = seguro."""
    v = []
    a, d = antes["options"], depois["options"]
    if len(a) != len(d): return ["numero_de_alternativas"]
    if any(not x.strip() for x in d): v.append("alternativa_vazia")
    if len({_canon(x).rstrip(".") for x in d}) != len({_canon(x).rstrip(".") for x in a}): v.append("alternativas_duplicadas")
    for campo in ("prompt", "explanation"):
        x, y = antes.get(campo), depois.get(campo)
        if x is None and y is None: continue
        if _nums(x) != _nums(y): v.append(f"numeros:{campo}")
        if not pontual and _canon(x) != _canon(y): v.append(f"texto:{campo}")
    for i, (x, y) in enumerate(zip(a, d)):
        if _nums(x) != _nums(y): v.append(f"numeros:opcao{i}")
        if not pontual and _canon(x).rstrip(".") != _canon(y).rstrip("."):
            if not (_canon(x)[:1] != _canon(y)[:1] and _canon(x)[1:].rstrip(".") == _canon(y)[1:].rstrip(".")): v.append(f"texto:opcao{i}")
    return v


# ---------------------------------------------------------------------------------------------------------- gancho do pipeline (qc.estrutura)
ESTRITO = os.environ.get("AURA_EDITORIAL_ESTRITO") == "1"
OBJETIVAS = {"caractere_invisivel", "nbsp_espaco", "espaco_duplo", "espaco_antes_pontuacao", "espaco_borda", "maiuscula_alternativa", "ponto_final_frase", "ponto_final_removido"}


def avaliar(q):
    """(erros, avisos) para o dict do pipeline. Por padrão tudo é AVISO (normalize antes de validar: `padrao_editorial.py normalizar`);
    com AURA_EDITORIAL_ESTRITO=1 as regras objetivas (espaços, caixa inicial, ponto final) REJEITAM."""
    r = auditar(q.get("enunciado", ""), q.get("alternativas", []), q.get("explicacao"), q.get("idioma", "pt-BR"), str(q.get("id", "")))
    err, avi = [], []
    for c in r: (err if ESTRITO and c in OBJETIVAS else avi).append(f"editorial:{c}")
    return err, avi


def normalizar_q(q):
    """Aplica o padrão a um dict do pipeline (enunciado/alternativas/explicacao/idioma); devolve cópia."""
    r = normalizar(q["enunciado"], q["alternativas"], q.get("explicacao"), q.get("idioma", "pt-BR"), str(q.get("id", "")))
    return {**q, "enunciado": r["prompt"], "alternativas": r["options"], "explicacao": r["explanation"]}


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "normalizar":
        n = 0
        with open(sys.argv[2], encoding="utf-8") as f, open(sys.argv[3], "w", encoding="utf-8", newline="\n") as g:
            for l in f:
                if l.strip():
                    q = json.loads(l); q2 = normalizar_q(q); n += q2 != q; g.write(json.dumps(q2, ensure_ascii=False) + "\n")
        print(f"{n} questão(ões) normalizada(s)")
    else:
        print(__doc__)
