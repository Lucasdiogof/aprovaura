#!/usr/bin/env python3
"""Validador de lotes de conteudo educacional (contrato 1.x). Somente leitura: nunca altera entradas nem toca em banco.

  python validate_batch.py <arquivo|pasta>... [--catalogo catalogo_snapshot.json] [--existentes seed.json ...]
                           [--relatorio-dir DIR | -] [--permitir-exemplos] [--permitir-atualizacao]

Formatos: JSON (envelope com records[]) ou JSONL (1a linha = cabecalho do envelope, demais = registros), UTF-8.
Sem dependencias: usa um validador minimo proprio dos recursos de JSON Schema usados em schema_*.json
(type, required, properties, additionalProperties, items, enum, const, pattern, min/max*, uniqueItems, $ref, x-codigo).
Saida: console resumido + relatorio_validacao.json/.md. Exit 0 so sem erros (avisos nao reprovam); 2 = uso/catalogo.
Fichas e trilhas reutilizam META de import_theory.py (o importador recusa esse texto), para o lote validado nao falhar la.
"""
import argparse
import hashlib
import json
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
LEARN = os.path.dirname(HERE)
sys.path.insert(0, LEARN)
try:
    from import_theory import META  # noqa: E402  (no repositorio: uma unica fonte da regra)
except ImportError:  # pacote independente (ZIP): copia da mesma regra; test_validate_batch.py garante que nao divergem
    META = re.compile(r"webfetch|a conferir|nesta tarefa|fonte a (confirmar|verificar)|n[ãa]o cadastrad[oa]\b|revis[ãa]o humana (pendente|necess[aá]ria|obrigat[oó]ria|a fazer)|(rascunho|dossi[eê])\s+(da|desta|desse|deste|do)\s+(ficha|lote|tarefa)|\b(esta|essa)\s+ficha\s+(foi|[ée]|est[aá]|ainda)\b|\b(tbd|xxx)\b", re.I)
DADOS = os.path.join(HERE, "dados")  # pacote independente: dados/ ao lado do script

CONTRATO = (1, 1, 0)  # maior contrato suportado
if os.path.isdir(DADOS):
    CATALOGO_PADRAO = os.path.join(DADOS, "catalogo_snapshot.json")
    EXISTENTES_PADRAO = [os.path.join(DADOS, "existentes_fichas.json"), os.path.join(DADOS, "existentes_trilhas.json")]
else:
    CATALOGO_PADRAO = os.path.join(LEARN, "pacote", "out", "catalogo_snapshot.json")
    EXISTENTES_PADRAO = [os.path.join(LEARN, "out", "theory_seed_recuperado.json"), os.path.join(LEARN, "out", "theory_seed.json"),
                         os.path.join(LEARN, "trails", "out", "tracks_seed.json")]
TIPOS = {"ficha": "schema_ficha_teorica.json", "traducao": "schema_traducao.json", "trilha": "schema_trilha.json", "flashcard": "schema_flashcard.json"}
KIND_1_1 = {"flashcards", "error_review"}

# codigo -> (severidade, descricao). Fonte unica para o README_CONTRATOS.md; test_validate_batch.py garante que nao ha codigo orfao.
CODIGOS = {
    "JSON_INVALIDO": ("erro", "arquivo .json que nao parseia"), "JSONL_INVALIDO": ("erro", "linha de .jsonl que nao parseia"),
    "ENCODING_INVALIDO": ("erro", "arquivo fora de UTF-8"), "ENVELOPE_INVALIDO": ("erro", "raiz nao e objeto, ou JSONL sem cabecalho na 1a linha"),
    "CONTRATO_VERSAO_INCOMPATIVEL": ("erro", "contract_version ausente do padrao 1.x.y ou maior que o suportado"),
    "LOTE_VAZIO": ("erro", "records ausente ou vazio"), "REGISTRO_NAO_OBJETO": ("erro", "registro que nao e objeto"),
    "TIPO_REGISTRO_DESCONHECIDO": ("erro", "record_type fora de ficha|traducao|trilha|flashcard"),
    "EXEMPLO_SINTETICO": ("erro", "registro/lote de exemplo (so com --permitir-exemplos)"),
    "EXTENSAO_REQUER_1_1": ("erro", "recurso since 1.1 em lote que declara contrato 1.0.x"),
    "CAMPO_OBRIGATORIO_AUSENTE": ("erro", "campo obrigatorio ausente"), "TIPO_INVALIDO": ("erro", "tipo JSON errado"),
    "VALOR_FORA_DO_ENUM": ("erro", "valor fora da lista permitida"), "FORMATO_INVALIDO": ("erro", "texto nao casa com o padrao"),
    "LIMITE_VIOLADO": ("erro", "tamanho/quantidade/valor fora dos limites"), "CAMPO_DESCONHECIDO": ("erro", "campo que o contrato nao define"),
    "ITEM_DUPLICADO": ("erro", "itens repetidos em lista unica"), "ID_FORMATO_INVALIDO": ("erro", "id/UUID fora do formato"),
    "SLUG_FORMATO_INVALIDO": ("erro", "slug fora de [a-z0-9-]"), "DATA_FORMATO_INVALIDO": ("erro", "data fora de AAAA-MM-DD / ISO 8601"),
    "NO_INEXISTENTE": ("erro", "catalog_node_id/node_ids ausente do catalogo"), "MATERIA_INCORRETA": ("erro", "subject diferente da materia do no"),
    "ID_DUPLICADO_LOTE": ("erro", "id/slug/chave repetido no lote (e entre arquivos)"), "SLUG_DUPLICADO_LOTE": ("erro", "slug de ficha repetido no lote"),
    "ID_DUPLICADO_EXISTENTE": ("erro|aviso", "id ja existe no conteudo existente (aviso com --permitir-atualizacao)"),
    "SLUG_DUPLICADO_EXISTENTE": ("erro", "slug ja usado por outra ficha existente"),
    "CONTEUDO_DUPLICADO_LOTE": ("erro", "corpo identico (normalizado) a outro registro do lote"),
    "CONTEUDO_DUPLICADO_EXISTENTE": ("erro", "corpo identico ao de ficha existente"),
    "CONTEUDO_SIMILAR_LOTE": ("erro|aviso", "similaridade de 4-gramas >= 0.85 (erro) ou >= 0.60 (aviso) no lote; flashcard com mesma frente (aviso)"),
    "CONTEUDO_SIMILAR_EXISTENTE": ("erro|aviso", "idem contra fichas existentes da mesma materia"),
    "TRAD_FONTE_INEXISTENTE": ("erro", "id da fonte da traducao nao existe"), "TRAD_FONTE_FORA_DO_LOTE": ("aviso", "fonte so existe no conteudo existente"),
    "TRAD_INCOMPLETA": ("erro", "traducao sem campo obrigatorio do alvo (title/body, front/back...) ou objetivos em numero diferente"),
    "TRAD_FORMULAS_DIFERENTES": ("erro", "numero de formulas $..$ difere do original"), "TRAD_BLOCOS_CODIGO_DIFERENTES": ("erro", "numero de blocos de codigo difere"),
    "TRAD_CABECALHOS_DIFERENTES": ("erro", "numero de cabecalhos ##/### difere"), "TRAD_VERSAO_DESATUALIZADA": ("erro", "source_version diferente da versao da fonte"),
    "TRAD_LOCALE_FALTANTE": ("aviso", "so uma das traducoes en/es foi enviada"),
    "REF_AUSENTE": ("erro", "ficha sem referencias"), "REF_URL_AUSENTE": ("erro", "referencia de tipo que exige url"), "REF_URL_NAO_HTTPS": ("erro", "url que nao e https"),
    "PLACEHOLDER": ("erro", "TODO/TBD/FIXME/XXX/lorem/[...]"), "NOTA_INTERNA": ("erro", "nota interna de producao (revisao humana, conferir antes, verificar_fonte)"),
    "ID_INTERNO_NO_TEXTO": ("erro", "id interno de trabalho dentro do texto"), "ARQUIVO_TRABALHO_NO_TEXTO": ("erro", "nome de arquivo de trabalho no texto"),
    "MARCADOR_IA": ("erro", "marcador de resposta de IA (Claro!, ChatGPT, ...)"), "META_TEXTO_PROCESSO": ("erro", "meta-texto de processo que import_theory.py recusa (webfetch, a conferir, rascunho desta ficha...)"),
    "MD_CERCA_NAO_FECHADA": ("erro", "cerca ``` sem fechamento"), "MD_TABELA_COLUNAS": ("erro", "linhas de tabela com numero de colunas diferente"),
    "MD_TITULO_FORA_PADRAO": ("erro", "cabecalho que nao e ##/### (flashcard: nenhum cabecalho)"), "MD_HTML_CRU": ("erro", "HTML cru"),
    "MD_LINK_NAO_HTTPS": ("erro", "link nao https"), "MD_IMAGEM_NAO_HTTPS": ("erro", "imagem nao https"),
    "LATEX_DELIMITADOR_DESBALANCEADO": ("erro", "$ ou $$ sem par"), "LATEX_CHAVES_DESBALANCEADAS": ("erro", "chaves { } desbalanceadas em formula"),
    "LATEX_ENV_NAO_FECHADO": ("erro", "\\begin sem \\end"), "LATEX_COMANDO_PROIBIDO": ("erro", "\\input/\\write/\\def etc."),
    "LATEX_ESPACO_DELIMITADOR": ("aviso", "espaco junto ao $: provavel cifrao de dinheiro"),
    "FORMATACAO_ESPACOS": ("aviso", "espacos no fim de linha, linhas em branco em excesso, tabs"), "CARACTER_CONTROLE": ("erro", "caractere de controle ou invisivel"),
    "MOJIBAKE": ("erro", "texto corrompido tipo 'Ã©'"),
    "ESTADO_PROIBIDO": ("erro", "aprovada/revisao_humana_pendente/published=true/reviewed_by_human=true em lote de producao"),
    "ESTADO_INCOMPATIVEL": ("erro", "expires_at (normativa) com requires_human_review=false"),
    "TRILHA_SEM_ETAPAS": ("erro", "trilha com 0 etapas"), "ETAPA_POSICAO_DUPLICADA": ("erro", "posicao repetida"),
    "ETAPA_POSICAO_NAO_CONTIGUA": ("erro", "posicoes diferentes de 1..n"), "PREREQ_INEXISTENTE": ("erro", "pre-requisito aponta para posicao que nao existe"),
    "PREREQ_FUTURO": ("erro", "pre-requisito aponta para a propria posicao ou posterior"), "PREREQ_CICLO": ("erro", "ciclo de pre-requisitos"),
    "ETAPA_KIND_INVALIDO": ("erro", "kind fora de theory|practice|mixed|review|assessment|mock|flashcards|error_review"),
    "ETAPA_MIXED_SEM_NO": ("erro", "etapa mixed/practice/theory sem no"), "ETAPA_MIXED_SEM_FICHA": ("aviso", "etapa mixed sem ficha (nao passa na D3)"),
    "ETAPA_FICHA_INEXISTENTE": ("erro", "etapa cita ficha ausente do lote e do existente"), "ETAPA_FLASHCARD_INEXISTENTE": ("erro", "etapa cita flashcard inexistente"),
    "PRACTICE_TARGET_INVALIDO": ("erro", "practice_target fora de 0..100"), "EST_MINUTOS_INVALIDO": ("erro", "est_minutes negativo ou acima do limite"),
    "CONFIG_POSICAO_INVALIDA": ("erro", "config.positions/review_of_positions com posicao inexistente ou nao anterior"),
    "FICHA_FORA_DOS_NOS_DA_ETAPA": ("aviso", "ficha da etapa esta fora dos nos da etapa (e descendentes)"),
    "FLASHCARD_ID_DIVERGENTE": ("erro", "id FC-<subject>-<node8>-<nnnn> nao bate com subject/no"),
    "FLASHCARD_FICHA_INEXISTENTE": ("erro", "source_sheet_id inexistente"), "FLASHCARD_FICHA_NO_DIVERGENTE": ("aviso", "ficha de origem em outro ramo do catalogo"),
}

# ---------------------------------------------------------------- schema minimo
_SCHEMAS = {}


def schemas():
    if not _SCHEMAS:
        for f in sorted(os.listdir(HERE)):
            if f.startswith("schema_") and f.endswith(".json"):
                _SCHEMAS[f] = json.load(open(os.path.join(HERE, f), encoding="utf-8"))
    return _SCHEMAS


def _tipo_ok(v, t):
    return {"string": isinstance(v, str), "integer": isinstance(v, int) and not isinstance(v, bool), "boolean": isinstance(v, bool),
            "array": isinstance(v, list), "object": isinstance(v, dict), "null": v is None,
            "number": isinstance(v, (int, float)) and not isinstance(v, bool)}[t]


def vschema(sc, v, path, emit):
    """Valida v contra sc; emit(campo, codigo, motivo). Codigo = x-codigo do no (se houver) ou generico."""
    if "$ref" in sc:
        return vschema(schemas()[sc["$ref"]], v, path, emit)
    cod = sc.get("x-codigo")
    if "type" in sc:
        ts = sc["type"] if isinstance(sc["type"], list) else [sc["type"]]
        if not any(_tipo_ok(v, t) for t in ts):
            emit(path, "TIPO_INVALIDO", f"esperado {'|'.join(ts)}, veio {type(v).__name__}")
            return
    if "const" in sc and v != sc["const"]:
        emit(path, cod or "VALOR_FORA_DO_ENUM", f"deve ser {json.dumps(sc['const'], ensure_ascii=False)}, veio {json.dumps(v, ensure_ascii=False)[:60]}")
    if "enum" in sc and v not in sc["enum"]:
        emit(path, cod or "VALOR_FORA_DO_ENUM", f"valor {json.dumps(v, ensure_ascii=False)[:60]} fora de {sc['enum']}")
    if isinstance(v, str):
        if "pattern" in sc and not re.search(sc["pattern"], v):
            emit(path, cod or "FORMATO_INVALIDO", f"nao casa com o padrao {sc['pattern']}")
        if len(v) < sc.get("minLength", 0) or len(v) > sc.get("maxLength", 10 ** 9):
            emit(path, cod or "LIMITE_VIOLADO", f"tamanho {len(v)} fora de [{sc.get('minLength', 0)}, {sc.get('maxLength', 'inf')}]")
    if isinstance(v, (int, float)) and not isinstance(v, bool):
        if v < sc.get("minimum", -10 ** 18) or v > sc.get("maximum", 10 ** 18):
            emit(path, cod or "LIMITE_VIOLADO", f"valor {v} fora de [{sc.get('minimum', '-inf')}, {sc.get('maximum', 'inf')}]")
    if isinstance(v, list):
        if len(v) < sc.get("minItems", 0) or len(v) > sc.get("maxItems", 10 ** 9):
            emit(path, cod or "LIMITE_VIOLADO", f"{len(v)} itens fora de [{sc.get('minItems', 0)}, {sc.get('maxItems', 'inf')}]")
        if sc.get("uniqueItems") and len({json.dumps(x, sort_keys=True) for x in v}) != len(v):
            emit(path, cod or "ITEM_DUPLICADO", "itens repetidos")
        if "items" in sc:
            for i, x in enumerate(v):
                vschema(sc["items"], x, f"{path}[{i}]", emit)
    if isinstance(v, dict):
        props = sc.get("properties", {})
        for k in sc.get("required", []):
            if k not in v:
                emit(f"{path}.{k}", props.get(k, {}).get("x-codigo-ausente", "CAMPO_OBRIGATORIO_AUSENTE"), f"campo obrigatorio '{k}' ausente")
        for k, x in v.items():
            if k in props:
                vschema(props[k], x, f"{path}.{k}", emit)
            elif sc.get("additionalProperties") is False:
                emit(f"{path}.{k}", "CAMPO_DESCONHECIDO", f"campo '{k}' nao existe neste contrato")


# ---------------------------------------------------------------- texto
CTRL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f\u200b-\u200f\u2028\u2029\ufeff]")
MOJI = re.compile(r"Ã[\u0080-\u00bf]|Â[\u0080-\u00bf]|â€|\ufffd")
PLACE = re.compile(r"\b(?-i:TODO|TBD|FIXME|XXX+)\b|lorem\s+ipsum|\blorem\b|\[\s*(\.{2,}|…)\s*\]|\[\s*(inserir|preencher|completar|aqui)[^\]]*\]", re.I)
NOTA = re.compile(r"revis[ãa]o humana|conferir antes|verificar_fonte|a conferir|fonte a (confirmar|verificar)|nota interna|n[ãa]o cadastrad", re.I)
ID_INT = re.compile(r"\b[A-Z][A-Z0-9]{0,7}-[a-z][a-z0-9_]*-\d{2,4}\b|\b[A-Z]\d-\d{4}-")
ARQ = re.compile(r"\b[\w./\\-]+\.(jsonl?|py|csv|ya?ml|xlsx?|docx?|md|txt|zip)\b|\b(batches|revisao_teoria|autoria|recuperacao)/", re.I)
IA = re.compile(r"como (um )?(modelo de linguagem|assistente de ia)|\bas an ai\b|chatgpt|openai|\bclaro!|\bcom certeza!|\baqui est[áa]\b|espero que (isso )?ajude|"
                r"\bcertainly[!,]|i hope this helps|knowledge cutoff|oaicite|contentReference|【", re.I)
HTML = re.compile(r"</?[a-zA-Z][a-zA-Z0-9]*(\s[^>]*)?/?>|<!--")
URL_RE = re.compile(r"https?://\S+")
FORBIDDEN_TEX = re.compile(r"\\(input|include|write|openout|openin|read|def|edef|gdef|xdef|let|catcode|immediate|newcommand|renewcommand|usepackage|csname|special|url|href|includegraphics)(?![a-zA-Z])")


def sem_codigo(t):
    """Remove cercas ``` e codigo inline. Retorna (texto, n_blocos, cerca_aberta)."""
    out, n, aberta = [], 0, False
    for ln in t.split("\n"):
        if re.match(r"^\s{0,3}```", ln):
            aberta = not aberta
            n += not aberta
            out.append("")
            continue
        out.append("" if aberta else re.sub(r"`[^`\n]*`", "``", ln))
    return "\n".join(out), n, aberta


def matematica(t):
    """Segmentos de formula [(delim, conteudo)] e sobra aberta (bool); `\\$` e escape."""
    t = t.replace("\\$", "\x00")
    segs, i, modo, ini, n = [], 0, None, 0, len(t)
    while i < n:
        if t[i] == "$":
            dbl = t.startswith("$$", i) and modo != "i"
            tam = 2 if dbl else 1
            if modo is None:
                modo, ini = ("d" if dbl else "i"), i + tam
            elif (modo == "d") == dbl or (modo == "i" and not dbl):
                segs.append((modo, t[ini:i]))
                modo = None
            else:
                pass
            i += tam
        else:
            i += 1
    return segs, modo is not None


def sem_matematica(t):
    segs, _ = matematica(t)
    return t if not segs else re.sub(r"\$\$.*?\$\$|\$[^$\n]*\$", "§M§", t.replace("\\$", "\x00"), flags=re.S)


def checa_latex(t, emit, campo):
    segs, aberta = matematica(t)
    if aberta or any(m == "i" and "\n\n" in s for m, s in segs):
        emit(campo, "LATEX_DELIMITADOR_DESBALANCEADO", "'$'/'$$' sem par (ou formula inline atravessa paragrafo); use \\$ para cifrao literal")
    for m, s in segs:
        if m == "i" and s and (s[0].isspace() or s[-1].isspace()):
            emit(campo, "LATEX_ESPACO_DELIMITADOR", f"espaco junto ao '$' em {s[:30]!r}: parece cifrao de dinheiro, escape com \\$", "aviso")
        b = re.sub(r"\\[{}]", "", s)
        if b.count("{") != b.count("}"):
            emit(campo, "LATEX_CHAVES_DESBALANCEADAS", f"chaves desbalanceadas em ${s[:40]}$")
        pilha, ok = [], True
        for tok in re.finditer(r"\\(begin|end)\{([^}]*)\}", s):
            if tok.group(1) == "begin":
                pilha.append(tok.group(2))
            elif pilha and pilha[-1] == tok.group(2):
                pilha.pop()
            else:
                ok = False
        if pilha or not ok:
            emit(campo, "LATEX_ENV_NAO_FECHADO", f"\\begin sem \\end correspondente em {s[:40]!r}")
    m = FORBIDDEN_TEX.search(t)
    if m:
        emit(campo, "LATEX_COMANDO_PROIBIDO", f"comando LaTeX proibido: \\{m.group(1)}")


def checa_markdown(t, emit, campo, titulos_ok=True):
    puro, _, aberta = sem_codigo(t)
    if aberta:
        emit(campo, "MD_CERCA_NAO_FECHADA", "cerca ``` aberta sem fechamento")
    base = sem_matematica(puro)
    for ln in base.split("\n"):
        m = re.match(r"^\s{0,3}(#{1,6})(\s|[^#\s])", ln)
        if m and (len(m.group(1)) not in (2, 3) or not m.group(2).isspace() or not titulos_ok):
            emit(campo, "MD_TITULO_FORA_PADRAO", f"cabecalho fora do padrao (so ##/### com espaco; flashcard sem cabecalhos): {ln[:50]!r}")
    if HTML.search(re.sub(r"<https://[^>\s]+>", "", base)):
        emit(campo, "MD_HTML_CRU", "HTML cru nao e permitido")
    for m in re.finditer(r"(!?)\[[^\]]*\]\(([^)\s]*)", base):
        if not m.group(2).startswith("https://") and not (m.group(1) == "" and m.group(2).startswith("#")):
            emit(campo, "MD_IMAGEM_NAO_HTTPS" if m.group(1) else "MD_LINK_NAO_HTTPS", f"URL nao https: {m.group(2)[:60]!r}")
    if re.search(r"(?<![(\w])http://", base):
        emit(campo, "MD_LINK_NAO_HTTPS", "URL http:// nao permitida")
    ls = base.split("\n")
    for i in range(1, len(ls)):
        if re.match(r"^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$", ls[i]) and "|" in ls[i - 1] + ls[i]:
            cols = lambda s: len(re.split(r"(?<!\\)\|", s.strip().strip("|")))  # noqa: E731
            alvo, j = cols(ls[i - 1]), i
            if cols(ls[i]) != alvo:
                emit(campo, "MD_TABELA_COLUNAS", f"separador da tabela com {cols(ls[i])} colunas, cabecalho com {alvo}")
            j += 1
            while j < len(ls) and "|" in ls[j] and ls[j].strip():
                if cols(ls[j]) != alvo:
                    emit(campo, "MD_TABELA_COLUNAS", f"linha da tabela com {cols(ls[j])} colunas, cabecalho com {alvo}")
                j += 1


def checa_texto(t, emit, campo, md=False, meta=False, titulos_ok=True):
    if CTRL.search(t):
        emit(campo, "CARACTER_CONTROLE", "caractere de controle/invisivel")
    if MOJI.search(t):
        emit(campo, "MOJIBAKE", "texto com mojibake (ex.: 'Ã©'); regrave em UTF-8")
    if re.search(r"[ \t]+$", t, re.M) or re.search(r"\n{4,}", t) or t.strip("\n") != t.strip("\n").strip() or "\t" in t or "\r" in t:
        emit(campo, "FORMATACAO_ESPACOS", "espacos no fim de linha, 3+ linhas em branco seguidas, tab, CR ou espaco nas pontas", "aviso")
    sc = URL_RE.sub("", t)
    achou_nota = False
    for rx, cod, msg in ((PLACE, "PLACEHOLDER", "placeholder"), (NOTA, "NOTA_INTERNA", "nota interna de producao"), (ID_INT, "ID_INTERNO_NO_TEXTO", "id interno no texto"),
                         (ARQ, "ARQUIVO_TRABALHO_NO_TEXTO", "nome de arquivo de trabalho"), (IA, "MARCADOR_IA", "marcador de IA")):
        m = rx.search(sc)
        if m:
            emit(campo, cod, f"{msg}: {m.group(0)[:50]!r}")
            achou_nota = achou_nota or cod == "NOTA_INTERNA"
    if meta and not achou_nota and META.search(t):
        emit(campo, "META_TEXTO_PROCESSO", f"meta-texto de processo que o importador recusa: {META.search(t).group(0)!r}")
    if md:
        checa_markdown(t, emit, campo, titulos_ok)
        puro = sem_codigo(t)[0]
        checa_latex(puro, emit, campo)


def norm(t):
    t = unicodedata.normalize("NFKD", t.lower())
    return re.sub(r"[\W_]+", " ", "".join(c for c in t if not unicodedata.combining(c))).strip()


def shingles(t, k=4):
    w = norm(t).split()
    return {" ".join(w[i:i + k]) for i in range(max(1, len(w) - k + 1))}


def hash_norm(t):
    return hashlib.sha1(norm(t).encode()).hexdigest()


def conta(t):
    puro, blocos, _ = sem_codigo(t)
    segs, _ = matematica(puro)
    return {"formulas": len(segs), "blocos": blocos, "cabecalhos": len(re.findall(r"^\s{0,3}#{2,3}\s", puro, re.M))}


# ---------------------------------------------------------------- carga
class Ctx:
    def __init__(self, a):
        self.a = a
        self.problemas, self.arquivos, self.registros = [], [], 0
        self.recs = []  # (arquivo, indice, registro, versao_contrato)
        self.nos, self.filhos = {}, {}
        self.falhos = set()  # (tipo, chave) de registros reprovados no schema: nao geram erro em cascata
        self.ex = {"fichas": {}, "slugs": {}, "trilhas": {}, "flashcards": {}}

    def add(self, arquivo, reg, campo, codigo, motivo, sev="erro"):
        self.problemas.append({"arquivo": arquivo, "registro": reg, "campo": campo, "codigo": codigo, "severidade": sev, "motivo": motivo})


def carrega_catalogo(c, path):
    d = json.load(open(path, encoding="utf-8"))
    for n in d["nodes"] if isinstance(d, dict) else d:
        c.nos[n["id"]] = n
        c.filhos.setdefault(n.get("parent_id"), []).append(n["id"])


def descendentes(c, i):
    r, pilha = set(), [i]
    while pilha:
        x = pilha.pop()
        if x not in r:
            r.add(x)
            pilha += c.filhos.get(x, [])
    return r


def carrega_existentes(c, paths):
    for p in paths:
        if not os.path.exists(p):
            continue
        d = json.load(open(p, encoding="utf-8"))
        if isinstance(d, dict) and "tracks" in d:
            for t in d["tracks"]:
                c.ex["trilhas"][t["slug"]] = t
        elif isinstance(d, dict) and "flashcards" in d:
            for f in d["flashcards"]:
                c.ex["flashcards"][f["id"]] = f
        else:
            for f in d:
                c.ex["fichas"].setdefault(f["source_id"], f)
                c.ex["slugs"].setdefault(f["slug"], f["source_id"])
    for f in c.ex["fichas"].values():
        f["_h"], f["_sh"] = hash_norm(f["body_md"]), shingles(f["title"] + " " + f["body_md"])


def le_arquivo(c, path):
    """Devolve (envelope, [(indice, registro)]) ou None (erro ja registrado)."""
    nome = os.path.basename(path)
    try:
        with open(path, encoding="utf-8-sig") as fh:
            txt = fh.read()
    except UnicodeDecodeError:
        c.add(nome, "-", "$", "ENCODING_INVALIDO", "arquivo nao esta em UTF-8")
        return None
    if path.endswith(".jsonl"):
        linhas = [(i + 1, ln) for i, ln in enumerate(txt.split("\n")) if ln.strip()]
        objs = []
        for n, ln in linhas:
            try:
                objs.append(json.loads(ln))
            except json.JSONDecodeError as e:
                c.add(nome, f"linha {n}", "$", "JSONL_INVALIDO", f"linha {n}: {e.msg} (col {e.colno})")
                return None
        if not objs or not isinstance(objs[0], dict) or "record_type" in objs[0]:
            c.add(nome, "linha 1", "$", "ENVELOPE_INVALIDO", "JSONL: a 1a linha deve ser o cabecalho do envelope (sem record_type)")
            return None
        env = dict(objs[0], records=objs[1:])
        return env
    try:
        env = json.loads(txt)
    except json.JSONDecodeError as e:
        c.add(nome, "-", "$", "JSON_INVALIDO", f"{e.msg} (linha {e.lineno}, col {e.colno})")
        return None
    if not isinstance(env, dict):
        c.add(nome, "-", "$", "ENVELOPE_INVALIDO", "o JSON precisa ser um objeto envelope {contract_version, batch_id, ..., records[]}")
        return None
    return env


def lista_arquivos(entradas):
    out = []
    for e in entradas:
        if os.path.isdir(e):
            for raiz, _, fs in os.walk(e):
                out += [os.path.join(raiz, f) for f in sorted(fs) if f.endswith((".json", ".jsonl")) and not f.startswith("relatorio")]
        else:
            out.append(e)
    return sorted(out)


def rid(r, i):
    if not isinstance(r, dict):
        return f"#{i}"
    t = r.get("record_type")
    if t == "ficha":
        return str(r.get("source_id", f"#{i}"))
    if t == "trilha":
        return str(r.get("slug", f"#{i}"))
    if t == "flashcard":
        return str(r.get("id", f"#{i}"))
    if t == "traducao":
        return f"{r.get('target_type')}:{r.get('target_id')}:{r.get('locale')}"
    return f"#{i}"


# ---------------------------------------------------------------- regras por registro
def executar(a):
    c = Ctx(a)
    try:
        carrega_catalogo(c, a.catalogo)
    except (OSError, ValueError, KeyError) as e:
        raise SystemExit(f"catalogo indisponivel ({a.catalogo}): {type(e).__name__}")
    carrega_existentes(c, a.existentes or EXISTENTES_PADRAO)
    batch_ids = {}
    for path in lista_arquivos(a.entradas):
        nome = path.replace("\\", "/")
        c.arquivos.append(nome)
        env = le_arquivo(c, path)
        if env is None:
            continue
        ver = (0, 0, 0)
        m = re.match(r"^(\d+)\.(\d+)\.(\d+)$", str(env.get("contract_version", "")))
        if m:
            ver = tuple(int(x) for x in m.groups())
        head = {k: v for k, v in env.items() if k != "records"}
        cab = dict(head)
        if "records" in env:
            cab["records"] = [{}] if isinstance(env["records"], list) and env["records"] else env["records"]
        vschema(schemas()["schema_envelope_lote.json"], cab, "$", lambda campo, cod, mot, sev="erro": c.add(nome, "(envelope)", campo, cod, mot, sev))
        if m and ver[0] == CONTRATO[0] and ver[:2] > CONTRATO[:2]:
            c.add(nome, "(envelope)", "$.contract_version", "CONTRATO_VERSAO_INCOMPATIVEL", f"versao {env['contract_version']} nao suportada (suportado: ate {'.'.join(map(str, CONTRATO))})")
        bid = env.get("batch_id")
        if bid in batch_ids:
            c.add(nome, "(envelope)", "$.batch_id", "ID_DUPLICADO_LOTE", f"batch_id repetido (tambem em {batch_ids[bid]})")
        batch_ids.setdefault(bid, nome)
        if not a.permitir_exemplos and "EXEMPLO_SINTETICO" in json.dumps(head, ensure_ascii=False):
            c.add(nome, "(envelope)", "$", "EXEMPLO_SINTETICO", "lote de exemplo sintetico; nao importar (use --permitir-exemplos so para testar)")
        for i, r in enumerate(env.get("records") if isinstance(env.get("records"), list) else []):
            c.registros += 1
            c.recs.append((nome, i, r, ver, env.get("batch_id")))
    valida_registros(c)
    valida_cruzado(c)
    c.problemas.sort(key=lambda p: (p["arquivo"], str(p["registro"]), p["campo"], p["codigo"], p["motivo"]))
    return c


def valida_registros(c):
    c.ok = []  # registros sem erro de schema, aptos as regras semanticas
    for nome, i, r, ver, bid in c.recs:
        reg = rid(r, i)
        schema_err = []

        def emit(campo, cod, mot, sev="erro", _n=nome, _r=reg):
            c.add(_n, _r, campo, cod, mot, sev)
        if not isinstance(r, dict):
            emit("$", "REGISTRO_NAO_OBJETO", "cada registro precisa ser um objeto")
            continue
        t = r.get("record_type")
        if t not in TIPOS:
            emit("$.record_type", "TIPO_REGISTRO_DESCONHECIDO", f"record_type deve ser um de {sorted(TIPOS)}; veio {t!r}")
            continue
        if not c.a.permitir_exemplos and "EXEMPLO_SINTETICO" in json.dumps(r, ensure_ascii=False):
            emit("$", "EXEMPLO_SINTETICO", "registro de exemplo sintetico; nao importar (use --permitir-exemplos so para testar)")
        vschema(schemas()[TIPOS[t]], r, "$", lambda ca, co, mo: (schema_err.append(1), emit(ca, co, mo)))
        if schema_err:
            ch = {"ficha": "source_id", "trilha": "slug", "flashcard": "id"}.get(t)
            if ch and isinstance(r.get(ch), str):
                c.falhos.add((t, r[ch]))
        else:
            c.ok.append((nome, i, r, ver, reg))
            regras(c, nome, reg, r, ver, emit)


def regras(c, nome, reg, r, ver, emit):
    t = r["record_type"]
    ext = ver < (1, 1, 0)

    def req11(campo, quando):
        if quando and ext:
            emit(campo, "EXTENSAO_REQUER_1_1", "recurso do contrato 1.1: declare contract_version >= 1.1.0")
    if t == "ficha":
        checa_texto(r["title"], emit, "$.title", meta=True)
        checa_texto(r["body_md"], emit, "$.body_md", md=True, meta=True)
        no_check(c, emit, r, "$.catalog_node_id")
        for k, ref in enumerate(r["references"]):
            ref_regras(emit, f"$.references[{k}]", ref)
        if r.get("expires_at") and not r["requires_human_review"]:
            emit("$.requires_human_review", "ESTADO_INCOMPATIVEL", "ficha com expires_at (normativa/legislacao) exige requires_human_review=true")
    elif t == "flashcard":
        for f in ("front_md", "back_md", "hint_md"):
            if f in r:
                checa_texto(r[f], emit, f"$.{f}", md=True, titulos_ok=False)
        no_check(c, emit, r, "$.catalog_node_id")
        n = c.nos.get(r["catalog_node_id"])
        if n and (r["id"].split("-")[1:-2] != [r["subject"]] or r["id"].split("-")[-2] != r["catalog_node_id"][:8]):
            emit("$.id", "FLASHCARD_ID_DIVERGENTE", f"id deve ser FC-{r['subject']}-{r['catalog_node_id'][:8]}-nnnn")
        for k, ref in enumerate(r.get("references", [])):
            ref_regras(emit, f"$.references[{k}]", ref)
        for loc, tr in r.get("translations", {}).items():
            for f in ("front_md", "back_md", "hint_md"):
                if f in tr:
                    checa_texto(tr[f], emit, f"$.translations.{loc}.{f}", md=True, titulos_ok=False)
            for f in ("front_md", "back_md"):
                if not tr[f].strip():
                    emit(f"$.translations.{loc}.{f}", "TRAD_INCOMPLETA", f"traducao {loc} sem {f}")
                else:
                    paridade(emit, f"$.translations.{loc}.{f}", r[f], tr[f])
    elif t == "trilha":
        for f in ("title", "description"):
            checa_texto(r[f], emit, f"$.{f}", meta=True)
        for k, o in enumerate(r["objectives"]):
            checa_texto(o, emit, f"$.objectives[{k}]", meta=True)
        regras_trilha(c, reg, r, emit, req11)
    elif t == "traducao":
        regras_trad_forma(r, emit)


def no_check(c, emit, r, campo):
    n = c.nos.get(r["catalog_node_id"])
    if not n:
        emit(campo, "NO_INEXISTENTE", f"catalog_node_id {r['catalog_node_id']} nao existe no catalogo")
    elif n["subject"] != r["subject"]:
        emit("$.subject", "MATERIA_INCORRETA", f"o no pertence a '{n['subject']}', o registro diz '{r['subject']}'")


def ref_regras(emit, campo, ref):
    exige = ref.get("type") in ("legislacao", "norma_oficial", "site_oficial", "artigo")
    if exige and not ref.get("url"):
        emit(campo + ".url", "REF_URL_AUSENTE", f"referencia do tipo {ref['type']} exige url https")
    for k in ("source", "citation"):
        checa_texto(ref[k], emit, f"{campo}.{k}")


def regras_trad_forma(r, emit):
    tt, lo = r["target_type"], r["locale"]
    obrig = {"ficha": ("title", "body_md"), "trilha": ("title", "description", "objectives"), "etapa": ("title", "objective"), "flashcard": ("front_md", "back_md")}[tt]
    for f in obrig:
        v = r.get(f)
        if v is None or (isinstance(v, str) and not v.strip()) or v == []:
            emit(f"$.{f}", "TRAD_INCOMPLETA", f"traducao {lo} de {tt} sem {f}")
    for f in ("title", "body_md", "description", "objective", "front_md", "back_md", "hint_md"):
        if isinstance(r.get(f), str):
            checa_texto(r[f], emit, f"$.{f}", md=f.endswith("_md"), titulos_ok=tt != "flashcard")
    for k, o in enumerate(r.get("objectives", [])):
        checa_texto(o, emit, f"$.objectives[{k}]")
    if tt == "etapa" and not re.match(r"^[a-z0-9]+(-[a-z0-9]+)*#[1-9][0-9]*$", r["target_id"]):
        emit("$.target_id", "ID_FORMATO_INVALIDO", "etapa: use '<slug_da_trilha>#<posicao>'")


def paridade(emit, campo, orig, trad):
    a, b = conta(orig), conta(trad)
    for k, cod, nm in (("formulas", "TRAD_FORMULAS_DIFERENTES", "formulas $...$"), ("blocos", "TRAD_BLOCOS_CODIGO_DIFERENTES", "blocos de codigo"), ("cabecalhos", "TRAD_CABECALHOS_DIFERENTES", "cabecalhos")):
        if a[k] != b[k]:
            emit(campo, cod, f"{nm}: original {a[k]}, traducao {b[k]}")


def regras_trilha(c, reg, r, emit, req11):
    steps, pos, vistos = r["steps"], [], set()
    for k, s in enumerate(steps):
        p = f"$.steps[{k}]"
        for f in ("title", "objective"):
            checa_texto(s[f], emit, f"{p}.{f}", meta=True)
        if s["position"] in vistos:
            emit(f"{p}.position", "ETAPA_POSICAO_DUPLICADA", f"posicao {s['position']} repetida")
        vistos.add(s["position"])
        pos.append(s["position"])
        req11(f"{p}.kind", s["kind"] in KIND_1_1)
        for f in ("sheet_ids", "flashcard_ids"):
            req11(f"{p}.{f}", f in s)
        nodes = s.get("node_ids", [])
        for j, n in enumerate(nodes):
            if n not in c.nos:
                emit(f"{p}.node_ids[{j}]", "NO_INEXISTENTE", f"no {n} nao existe no catalogo")
        if s["kind"] in ("mixed", "practice", "theory") and not nodes:
            emit(f"{p}.node_ids", "ETAPA_MIXED_SEM_NO", f"etapa {s['kind']} precisa de ao menos 1 no")
        if s["kind"] == "mixed" and not (s.get("sheet_source_ids") or s.get("sheet_ids")):
            emit(f"{p}.sheet_source_ids", "ETAPA_MIXED_SEM_FICHA", "etapa mixed sem ficha: nao passa na regra D3 ate ter ficha aprovada", "aviso")
    if sorted(pos) != list(range(1, len(pos) + 1)) and len(set(pos)) == len(pos):
        emit("$.steps", "ETAPA_POSICAO_NAO_CONTIGUA", f"posicoes devem ser 1..{len(pos)}; vieram {sorted(pos)}")
    existentes, adj = set(pos), {}
    for k, s in enumerate(steps):
        p = f"$.steps[{k}]"
        adj[s["position"]] = [q for q in s.get("prerequisite_positions", []) if q in existentes]
        for q in s.get("prerequisite_positions", []):
            if q not in existentes:
                emit(f"{p}.prerequisite_positions", "PREREQ_INEXISTENTE", f"pre-requisito {q} nao e posicao da trilha")
            elif q >= s["position"]:
                emit(f"{p}.prerequisite_positions", "PREREQ_FUTURO", f"pre-requisito {q} deve ser anterior a {s['position']}")
        cfg = s.get("config", {})
        for ch in ("positions", "review_of_positions"):
            for q in cfg.get(ch, []) if isinstance(cfg.get(ch), list) else []:
                if q not in existentes or q >= s["position"]:
                    emit(f"{p}.config.{ch}", "CONFIG_POSICAO_INVALIDA", f"posicao {q} inexistente ou nao anterior a {s['position']}")
    estado = {}

    def dfs(u):
        estado[u] = 1
        for v in adj.get(u, []):
            if estado.get(v) == 1 or (v not in estado and dfs(v)):
                return True
        estado[u] = 2
        return False
    if any(u not in estado and dfs(u) for u in adj):
        emit("$.steps", "PREREQ_CICLO", "ciclo nos pre-requisitos")


def valida_cruzado(c):
    """Duplicidades, relacionamentos e traducoes entre registros (so os que passaram no schema)."""
    por = {"ficha": {}, "trilha": {}, "flashcard": {}}
    slugs, hashes, sh = {}, {}, []
    for nome, i, r, ver, reg in c.ok:
        t = r["record_type"]
        if t == "traducao":
            continue
        chave = {"ficha": "source_id", "trilha": "slug", "flashcard": "id"}[t]
        k = r[chave]
        if k in por[t]:
            c.add(nome, reg, f"$.{chave}", "ID_DUPLICADO_LOTE", f"{chave} repetido no lote (tambem em {por[t][k][0]})")
        else:
            por[t][k] = (nome, r)
        ex = {"ficha": c.ex["fichas"], "trilha": c.ex["trilhas"], "flashcard": c.ex["flashcards"]}[t]
        sev = "aviso" if c.a.permitir_atualizacao else "erro"
        if k in ex:
            c.add(nome, reg, f"$.{chave}", "ID_DUPLICADO_EXISTENTE", f"{chave} ja existe no conteudo existente (reimportar sobrescreve e sobe content_version)", sev)
        if t == "ficha":
            o = c.ex["slugs"].get(r["slug"])
            if o and o != k:
                c.add(nome, reg, "$.slug", "SLUG_DUPLICADO_EXISTENTE", f"slug ja usado pela ficha existente {o}")
            if r["slug"] in slugs and slugs[r["slug"]] != k:
                c.add(nome, reg, "$.slug", "SLUG_DUPLICADO_LOTE", f"slug ja usado pela ficha {slugs[r['slug']]} do lote")
            slugs.setdefault(r["slug"], k)
            h = hash_norm(r["body_md"])
            if h in hashes and hashes[h] != k:
                c.add(nome, reg, "$.body_md", "CONTEUDO_DUPLICADO_LOTE", f"corpo identico (normalizado) ao da ficha {hashes[h]}")
            hashes.setdefault(h, k)
            s = shingles(r["title"] + " " + r["body_md"])
            for k2, r2, s2 in sh:
                if r2["subject"] == r["subject"] and h != hash_norm(r2["body_md"]):
                    j = len(s & s2) / max(1, len(s | s2))
                    if j >= 0.6:
                        c.add(nome, reg, "$.body_md", "CONTEUDO_SIMILAR_LOTE", f"similaridade {j:.2f} com a ficha {k2} do lote", "erro" if j >= 0.85 else "aviso")
            sh.append((k, r, s))
            for k2, f in c.ex["fichas"].items():
                if f.get("subject") != r["subject"] or k2 == k:
                    continue
                if f["_h"] == h:
                    c.add(nome, reg, "$.body_md", "CONTEUDO_DUPLICADO_EXISTENTE", f"corpo identico ao da ficha existente {k2}")
                else:
                    j = len(s & f["_sh"]) / max(1, len(s | f["_sh"]))
                    if j >= 0.6:
                        c.add(nome, reg, "$.body_md", "CONTEUDO_SIMILAR_EXISTENTE", f"similaridade {j:.2f} com a ficha existente {k2}", "erro" if j >= 0.85 else "aviso")
        if t == "flashcard":
            h = hash_norm(r["front_md"] + " " + r["back_md"])
            if h in hashes and hashes[h] != k:
                c.add(nome, reg, "$.front_md", "CONTEUDO_DUPLICADO_LOTE", f"frente+verso identicos ao do flashcard {hashes[h]}")
            hashes.setdefault(h, k)
            hf = "F" + hash_norm(r["front_md"])
            if hf in hashes and hashes[hf] != k and hashes[h] == k:
                c.add(nome, reg, "$.front_md", "CONTEUDO_SIMILAR_LOTE", f"mesma frente do flashcard {hashes[hf]} com verso diferente", "aviso")
            hashes.setdefault(hf, k)
    fichas = {k: v[1] for k, v in por["ficha"].items()}
    todas = dict(c.ex["fichas"], **fichas)

    def versao(f):
        return f.get("version", 1)
    # flashcards -> ficha
    for k, (nome, r) in por["flashcard"].items():
        sid = r.get("source_sheet_id")
        if sid:
            f = todas.get(sid)
            if not f and ("ficha", sid) in c.falhos:
                continue
            if not f:
                c.add(nome, k, "$.source_sheet_id", "FLASHCARD_FICHA_INEXISTENTE", f"ficha {sid} nao existe no lote nem no conteudo existente")
            elif f["catalog_node_id"] != r["catalog_node_id"] and f["catalog_node_id"] not in descendentes(c, r["catalog_node_id"]) \
                    and r["catalog_node_id"] not in descendentes(c, f["catalog_node_id"]):
                c.add(nome, k, "$.source_sheet_id", "FLASHCARD_FICHA_NO_DIVERGENTE", f"ficha {sid} esta em outro ramo do catalogo", "aviso")
    # trilhas -> fichas/flashcards
    for slug, (nome, r) in por["trilha"].items():
        for kk, s in enumerate(r["steps"]):
            p = f"$.steps[{kk}]"
            alvo = set()
            for n in s.get("node_ids", []):
                alvo |= descendentes(c, n) if n in c.nos else set()
            for campo in ("sheet_source_ids", "sheet_ids"):
                for j, sid in enumerate(s.get(campo, [])):
                    f = todas.get(sid)
                    if not f and ("ficha", sid) not in c.falhos:
                        c.add(nome, slug, f"{p}.{campo}[{j}]", "ETAPA_FICHA_INEXISTENTE", f"ficha {sid} nao existe no lote nem no conteudo existente")
                    elif f and alvo and f["catalog_node_id"] not in alvo:
                        c.add(nome, slug, f"{p}.{campo}[{j}]", "FICHA_FORA_DOS_NOS_DA_ETAPA", f"ficha {sid} esta fora dos nos da etapa", "aviso")
            for j, fid in enumerate(s.get("flashcard_ids", [])):
                if fid not in por["flashcard"] and fid not in c.ex["flashcards"] and ("flashcard", fid) not in c.falhos:
                    c.add(nome, slug, f"{p}.flashcard_ids[{j}]", "ETAPA_FLASHCARD_INEXISTENTE", f"flashcard {fid} nao existe no lote nem no conteudo existente")
    # traducoes
    chaves, locs = {}, {}
    for nome, i, r, ver, reg in c.ok:
        if r["record_type"] != "traducao":
            continue
        tt, tid, lo = r["target_type"], r["target_id"], r["locale"]
        if (tt, tid, lo) in chaves:
            c.add(nome, reg, "$.target_id", "ID_DUPLICADO_LOTE", f"traducao repetida (tambem em {chaves[(tt, tid, lo)]})")
        chaves.setdefault((tt, tid, lo), nome)
        em_lote = True
        if tt == "ficha":
            fonte = por["ficha"].get(tid, (None, None))[1]
            if not fonte:
                em_lote, fonte = False, c.ex["fichas"].get(tid)
        elif tt == "flashcard":
            fonte = por["flashcard"].get(tid, (None, None))[1]
            if not fonte:
                em_lote, fonte = False, c.ex["flashcards"].get(tid)
        else:
            slug, _, pos = tid.partition("#")
            fonte = por["trilha"].get(slug, (None, None))[1]
            if not fonte:
                em_lote, fonte = False, c.ex["trilhas"].get(slug)
            if fonte and tt == "etapa" and not any(str(s["position"]) == pos for s in fonte["steps"]):
                c.add(nome, reg, "$.target_id", "TRAD_FONTE_INEXISTENTE", f"a trilha {slug} nao tem etapa {pos}")
                continue
        if not fonte and (("trilha" if tt in ("trilha", "etapa") else tt), tid.partition("#")[0]) in c.falhos:
            continue
        if not fonte:
            c.add(nome, reg, "$.target_id", "TRAD_FONTE_INEXISTENTE", f"{tt} {tid} nao existe no lote nem no conteudo existente")
            continue
        if not em_lote:
            c.add(nome, reg, "$.target_id", "TRAD_FONTE_FORA_DO_LOTE", "fonte so existe no conteudo existente: o importador atual nao tem upsert avulso de traducao (ver LACUNAS_IMPORTADOR.md)", "aviso")
        if tt in ("ficha", "flashcard", "trilha") and r["source_version"] != versao(fonte):
            c.add(nome, reg, "$.source_version", "TRAD_VERSAO_DESATUALIZADA", f"traducao da versao {r['source_version']}, fonte na versao {versao(fonte)}")
        emit = lambda ca, co, mo, se="erro", _n=nome, _r=reg: c.add(_n, _r, ca, co, mo, se)  # noqa: E731
        if tt == "ficha" and r.get("body_md", "").strip():
            paridade(emit, "$.body_md", fonte["body_md"], r["body_md"])
        if tt == "flashcard":
            for f in ("front_md", "back_md"):
                if r.get(f, "").strip():
                    paridade(emit, f"$.{f}", fonte[f], r[f])
        if tt == "trilha" and r.get("objectives") and len(r["objectives"]) != len(fonte["objectives"]):
            c.add(nome, reg, "$.objectives", "TRAD_INCOMPLETA", f"{len(r['objectives'])} objetivos traduzidos; original tem {len(fonte['objectives'])}")
        locs.setdefault((tt, tid), {})[lo] = nome
    for (tt, tid), d in sorted(locs.items()):
        if len(d) == 1:
            falta = ({"en", "es"} - set(d)).pop()
            c.add(list(d.values())[0], f"{tt}:{tid}", "$.locale", "TRAD_LOCALE_FALTANTE", f"so ha traducao {list(d)[0]}; falta {falta}", "aviso")


# ---------------------------------------------------------------- relatorio / CLI
def relatorio(c):
    err = [p for p in c.problemas if p["severidade"] == "erro"]
    por = {}
    for p in c.problemas:
        por.setdefault(p["codigo"], [0, 0])[0 if p["severidade"] == "erro" else 1] += 1
    return {"contrato_suportado": ".".join(map(str, CONTRATO)), "arquivos": c.arquivos, "registros": c.registros, "erros": len(err),
            "avisos": len(c.problemas) - len(err), "por_codigo": {k: {"erros": v[0], "avisos": v[1]} for k, v in sorted(por.items())}, "problemas": c.problemas}


def grava(rel, d):
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "relatorio_validacao.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(rel, f, ensure_ascii=False, indent=1)
        f.write("\n")
    md = ["# Relatório de validação de lote", "", f"- Contrato suportado: {rel['contrato_suportado']}", f"- Arquivos: {len(rel['arquivos'])}; registros: {rel['registros']}",
          f"- **Erros: {rel['erros']}**; avisos: {rel['avisos']}", "", "## Por código", "", "| Código | Erros | Avisos |", "|---|---|---|"]
    md += [f"| `{k}` | {v['erros']} | {v['avisos']} |" for k, v in rel["por_codigo"].items()]
    md += ["", "## Problemas", "", "| Sev. | Arquivo | Registro | Campo | Código | Motivo |", "|---|---|---|---|---|---|"]
    esc = lambda s: str(s).replace("|", "\\|").replace("\n", " ")  # noqa: E731
    md += [f"| {p['severidade']} | {esc(p['arquivo'])} | {esc(p['registro'])} | `{esc(p['campo'])}` | `{p['codigo']}` | {esc(p['motivo'])} |" for p in rel["problemas"]]
    with open(os.path.join(d, "relatorio_validacao.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(md) + "\n")


def parser():
    ap = argparse.ArgumentParser(description="Valida lotes de conteudo (contrato 1.x). Nunca altera entradas nem toca em banco.")
    ap.add_argument("entradas", nargs="+")
    ap.add_argument("--catalogo", default=CATALOGO_PADRAO)
    ap.add_argument("--existentes", action="append", help="seed existente (repetivel); padrao: seeds de fichas/trilhas do repo")
    ap.add_argument("--relatorio-dir", default=os.path.join(HERE, "relatorios"), help="'-' desliga os arquivos")
    ap.add_argument("--permitir-exemplos", action="store_true")
    ap.add_argument("--permitir-atualizacao", action="store_true", help="id ja existente vira aviso (reimportacao deliberada)")
    return ap


def main(argv=None):
    a = parser().parse_args(argv)
    try:
        c = executar(a)
    except SystemExit as e:
        print(e)
        return 2
    rel = relatorio(c)
    if a.relatorio_dir != "-":
        grava(rel, a.relatorio_dir)
    for p in c.problemas[:40]:
        print(f"[{p['severidade']}] {p['arquivo']} :: {p['registro']} {p['campo']} {p['codigo']} - {p['motivo']}")
    if len(c.problemas) > 40:
        print(f"... e mais {len(c.problemas) - 40} (veja o relatorio)")
    print(f"{len(rel['arquivos'])} arquivo(s), {rel['registros']} registro(s): {rel['erros']} erro(s), {rel['avisos']} aviso(s)"
          + (f"; relatorio em {a.relatorio_dir}" if a.relatorio_dir != "-" else ""))
    return 1 if rel["erros"] else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
