"""Controles de qualidade determinísticos do pipeline de conteúdo (sem rede, sem custo).
Cada função devolve (erros_duros, avisos). Erro duro => questão rejeitada com motivo."""
import sys, hashlib, json, os, re, subprocess, sys, tempfile, unicodedata

D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
CONTENT = os.path.abspath(os.path.join(D, ".."))
INFRA = "infra:sandbox_indisponivel"  # falha de infraestrutura: nunca rejeita a questão
ESTADOS = ("rascunho", "aguardando_revisao", "em_revisao", "aprovada_validacao_automatizada",
           "revisao_especializada_pendente", "rejeitada", "desatualizada", "publicavel", "bloqueado_infra")
CATEGORIAS = ("enem", "vestibular", "concurso", "enade")
DIFICULDADES = ("facil", "medio", "dificil")
ORIGENS = ("autoral", "autoral_baseada_em_referencias", "oficial_autorizada", "licenciada_aberta")
FONTE_LICENCIADA_CAMPOS = ("source_id", "source_version", "source_locale", "source_item_id", "license", "attribution")
ENUNCIADO_MIN = 40  # abaixo disto o enunciado só passa se a revisão confirmar que é completo (nunca enchimento artificial)
ENUNCIADO_MIN_ABSOLUTO = 12
# Matérias cujo conteúdo é normativo: exigem referência verificável (artigo/dispositivo) e data de referência.
NORMATIVAS = {"dir_constitucional", "dir_administrativo", "dir_penal", "dir_proc_penal", "dir_civil", "dir_proc_civil",
              "dir_tributario", "dir_trabalho", "dir_proc_trabalho", "dir_eleitoral", "dir_ambiental", "dir_empresarial",
              "dir_previdenciario", "direitos_humanos", "legislacao_especifica", "dir_consumidor", "dir_internacional_publico",
              "etica_servico_publico", "licitacoes_contratos", "legislacao_educacional", "afo", "contabilidade_publica",
              "redacao_oficial", "saude_publica_sus", "arquivologia", "educacao_inclusiva", "gestao_escolar"}
# Dentre elas, as que exigem revisão especializada humana antes de 'publicavel'.
ESPECIALISTA = NORMATIVAS - {"arquivologia"}  # Redação Oficial: manual só conferido em cópia secundária
MUTAVEIS = NORMATIVAS | {"atualidades", "economia", "conhecimentos_bancarios"}  # mat. financeira/educação financeira usam taxas hipotéticas


def carregar_topicos_servidor():
    """curriculum/topicos_servidor.json: matriz COMPLETA de tópicos lida do servidor (por leitura autorizada) para disciplinas só do catálogo. {} se não existir."""
    try: return {c: set(v["topicos"]) for c, v in json.load(open(os.path.join(CONTENT, "curriculum", "topicos_servidor.json"), encoding="utf-8"))["disciplinas"].items()}
    except OSError: return {}


def carregar_catalogo():
    """As 120 disciplinas do catálogo (tool/content/curriculum/disciplinas.json): {código: {nome, area, categorias, modulo_validacao, origem_cuidados, ...}}. {} se o arquivo não existir."""
    try: return json.load(open(os.path.join(CONTENT, "curriculum", "disciplinas.json"), encoding="utf-8"))["disciplinas"]
    except OSError: return {}


NORMATIVAS_LEGADO, ESPECIALISTA_LEGADO, MUTAVEIS_LEGADO = frozenset(NORMATIVAS), frozenset(ESPECIALISTA), frozenset(MUTAVEIS)  # antes do catálogo: referência para auditar o impacto
# Disciplinas só do catálogo (as 38 sem `esp-*` nem matriz em curriculum.json) entram nas mesmas regras de rigor das existentes:
# módulo normativo => referência verificável, data e revisão humana; saúde => data de referência e revisão humana por conselho profissional.
for _c, _d in carregar_catalogo().items():
    if _d["origem_cuidados"] == "perfil_da_area":
        if _d["modulo_validacao"] == "normativo": NORMATIVAS.add(_c)
        if _d["modulo_validacao"] == "normativo" or _d["area"] == "saude": ESPECIALISTA.add(_c); MUTAVEIS.add(_c)
IDIOMA_MATERIA = {"ingles": "en", "espanhol": "es"}
BANCAS = r"\b(cespe|cebraspe|fgv|fcc|vunesp|cesgranrio|idecan|ibfc|quadrix|fuvest|unicamp|unesp|uerj|ufrgs|enem\s*20\d\d|inep)\b"
PROIBIDOS = [r"todas as (anteriores|alternativas)", r"nenhuma das (anteriores|alternativas)", r"\b[abcd]\s*e\s*[abcd]\s+(est[aã]o|s[aã]o)\s+corret",
             r"na (figura|imagem|charge|tirinha|foto)\b", r"no gr[aá]fico (abaixo|a seguir|acima)", r"<\s*/?\s*(script|iframe|img|a|b|i|p|div|span|br)\b", r"javascript:"]


def nfc(s): return unicodedata.normalize("NFC", s)

def norm_text(s):
    s = unicodedata.normalize("NFD", (s or "").lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", " ", s)).strip()

def normalizar(q):
    """Normalização: NFC, espaços, strip. Não muda o sentido."""
    q = dict(q)
    for k in ("enunciado", "explicacao"):
        if isinstance(q.get(k), str): q[k] = re.sub(r"[ \t]+", " ", nfc(q[k]).strip())
    if isinstance(q.get("alternativas"), list): q["alternativas"] = [re.sub(r"\s+", " ", nfc(str(a)).strip()) for a in q["alternativas"]]
    return q

def content_hash(q):
    campos = ["materia", "topico", "categorias", "idioma", "dificuldade", "enunciado", "alternativas", "gabarito", "explicacao", "referencias", "data_referencia", "verificacao"]
    if q.get("preserve_option_order"): campos.append("preserve_option_order")  # só entra no hash quando verdadeiro: hashes antigos não mudam
    base = json.dumps({k: q.get(k) for k in campos}, sort_keys=True, ensure_ascii=False)
    return hashlib.sha256(base.encode()).hexdigest()[:16]

def carregar_curriculo():
    c = json.load(open(os.path.join(CONTENT, "curriculum", "curriculum.json"), encoding="utf-8"))
    l1 = json.load(open(os.path.join(CONTENT, "state", "inventory_topics_l1.json"), encoding="utf-8")) if os.path.exists(
        os.path.join(CONTENT, "state", "inventory_topics_l1.json")) else {}
    mats = {}
    for slug, v in c["existentes"].items():
        mats[slug] = dict(categorias=set(v["categorias"]), topicos={f"{slug}.{t[0]}" for t in l1.get(slug, {}).get("tops", [])} | {f"{slug}.{x['id']}" for x in v.get("topicos_extra", [])}, existente=True)
    for m in c["novas"]:
        if m["decisao"].startswith("incluir"):
            mats[m["slug"]] = dict(categorias=set(m["categorias"]), topicos={t["id"] for t in m["topicos"]}, existente=False)
    return mats

CAT_MAP = {"E": "enem", "V": "vestibular", "C": "concurso"}

def fontes_texto_oficial():
    s = json.load(open(os.path.join(CONTENT, "curriculum", "sources.json"), encoding="utf-8"))["sources"]
    d = {x["id"]: x for x in s}
    try:  # documentos do cache local de fontes (fontes/registro.json): ids válidos em referencias[].fonte
        for r in json.load(open(os.path.join(CONTENT, "fontes", "registro.json"), encoding="utf-8"))["documentos"]:
            d.setdefault(r["id"], {"id": r["id"], "nome": r["titulo"], "url": r["url"], "uso": "texto_oficial" if r["forca"] != "projeto_artigos" else "referencia", "cache_local": True})
    except OSError: pass
    return d


def _referencia_no_cache(r):
    """Para fontes do cache local: o artigo/página citado existe no texto indexado? (None = não se aplica)."""
    try:
        sys.path.insert(0, os.path.join(CONTENT, "fontes")); import fontes as F
        f = r.get("fonte"); m = re.search(r"[Aa]rt(?:igo)?s?\.?\s*(\d+)", r.get("citacao", ""))
        if f not in F.reg() or F.reg()[f].get("tipo_doc") == "manual" or not m: return None
        return bool(F.con().execute("select 1 from trechos where doc=? and ref=?", (f, f"art {m.group(1)}")).fetchone())
    except Exception: return None


def estrutura(q, mats=None, fontes=None):
    mats = mats or carregar_curriculo(); fontes = fontes or fontes_texto_oficial()
    e, w = [], []
    for k in ("id", "materia", "topico", "categorias", "dificuldade", "enunciado", "alternativas", "gabarito", "explicacao", "origem"):
        if k not in q or q[k] in (None, "", []): e.append(f"campo_ausente:{k}")
    if e: return e, w
    cat_srv = carregar_catalogo().get(q["materia"])  # catálogo do servidor (120 disciplinas, com ENADE)
    m = mats.get(q["materia"])
    if not m and cat_srv:  # disciplina só do catálogo: matriz de tópicos vem do servidor (topicos_servidor.json) ou fica sem conferência
        tops = carregar_topicos_servidor().get(q["materia"])
        m = dict(categorias=set(cat_srv["categorias"]), topicos={f"{q['materia']}.{t}" for t in tops} if tops else None, existente=False)
    elif m and cat_srv and "enade" in cat_srv["categorias"]:
        m = dict(m, categorias=set(m["categorias"]) | {"enade"})  # curriculum.json não conhece ENADE
    if not m: return [f"materia_desconhecida:{q['materia']}"], w
    if m["topicos"] is None:
        if not q["topico"].startswith(q["materia"] + ".") or len(q["topico"]) <= len(q["materia"]) + 1: e.append(f"topico_desconhecido:{q['topico']}")
        else: w.append("topico_nao_conferido:matriz_no_servidor")
    elif q["materia"] == "atualidades" and q["topico"].startswith("atualidades."):
        w.append("tema_atualidades_a_mapear_para_dossie")  # Atualidades não tem nós de catálogo (é por dossiê)
    elif q["topico"] not in m["topicos"]: e.append(f"topico_desconhecido:{q['topico']}")
    cats = q["categorias"]
    if not isinstance(cats, list) or not cats or any(c not in CATEGORIAS for c in cats) or len(set(cats)) != len(cats): e.append("categorias_invalidas")
    else:
        permitidas = {CAT_MAP.get(c, c) for c in m["categorias"]}
        if not set(cats) <= permitidas: e.append(f"categoria_fora_da_materia:{sorted(set(cats) - permitidas)}")
    if isinstance(cats, list) and "enade" in cats and len(cats) > 1: e.append("enade_nao_compartilha")  # ENADE nunca aparece em outra categoria
    if "preserve_option_order" in q and not isinstance(q["preserve_option_order"], bool): e.append("preserve_option_order_invalido")
    if q["dificuldade"] not in DIFICULDADES: e.append("dificuldade_invalida")
    if q["origem"] not in ORIGENS: e.append("origem_invalida")
    if q["origem"] == "oficial_autorizada": e.append("oficial_autorizada_exige_documentacao_manual")
    alts = q["alternativas"]
    if not isinstance(alts, list) or len(alts) not in (4, 5) or not all(isinstance(a, str) and a.strip() for a in alts): e.append("alternativas_nao_4_ou_5")
    else:
        if len({re.sub(r"\s+", " ", a.strip().lower()).rstrip(".;") for a in alts}) != len(alts): e.append("alternativas_duplicadas")
        if not isinstance(q["gabarito"], int) or isinstance(q["gabarito"], bool) or not 0 <= q["gabarito"] < len(alts): e.append("gabarito_fora_do_intervalo")
    if len(q["enunciado"]) < ENUNCIADO_MIN_ABSOLUTO: e.append("enunciado_curto")
    elif len(q["enunciado"]) < ENUNCIADO_MIN: w.append("enunciado_curto:confirmar_completude_na_revisao")
    if q["origem"] == "licenciada_aberta":
        fl = q.get("fonte_licenciada") or {}
        faltam = [k for k in FONTE_LICENCIADA_CAMPOS if not fl.get(k)]
        if faltam: e.append("licenciada_sem_proveniencia:" + ",".join(faltam))
        if fl.get("is_official_exam") is not False: e.append("licenciada_deve_declarar_nao_oficial")
        if fl.get("source_locale") and fl.get("source_locale") != q.get("idioma", "pt-BR"): e.append("licenciada_idioma_divergente")
    if len(q["explicacao"]) < 200: e.append("explicacao_curta")
    texto = " ".join([q["enunciado"], q["explicacao"]] + [str(a) for a in alts if isinstance(a, str)])
    for p in PROIBIDOS:
        if re.search(p, texto, re.I): e.append(f"padrao_proibido:{p[:25]}")
    if re.search(BANCAS, texto, re.I): e.append("cita_banca_ou_instituicao")
    idioma = q.get("idioma", "pt-BR")
    if idioma not in ("pt-BR", "en", "es"): e.append("idioma_invalido")
    esperado = IDIOMA_MATERIA.get(q["materia"], "pt-BR")
    if idioma != esperado: w.append(f"idioma_inesperado:{idioma}")
    if q["materia"] in NORMATIVAS:
        refs = q.get("referencias") or []
        if not refs: e.append("sem_referencia_normativa")
        for r in refs:
            f = fontes.get(r.get("fonte"))
            if not f: e.append(f"referencia_fonte_desconhecida:{r.get('fonte')}")
            elif f["uso"] != "texto_oficial": w.append(f"fonte_nao_texto_oficial:{r.get('fonte')}")
            if f and f.get("cache_local") and _referencia_no_cache(r) is False: e.append(f"referencia_inexistente_no_cache:{r.get('fonte')}:{r.get('citacao', '')[:40]}")
            if not re.search(r"(art|§|súmula|sumula|inciso|decreto|manual|item|cap)", r.get("citacao", ""), re.I): e.append("citacao_sem_dispositivo")
    if q["materia"] in MUTAVEIS and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(q.get("data_referencia", ""))): e.append("sem_data_referencia")
    if not q.get("explicacao") or not re.search(r"\b[A-Da-d]\)|alternativa\s+[A-Da-d]|letra\s+[A-Da-d]", q["explicacao"]): w.append("explicacao_nao_cita_alternativas")
    if not e:
        ce, cw = conteudo(q); e += ce; w += cw
    import padrao_editorial  # padrão editorial pt/en/es (docs/content/PADRAO_EDITORIAL.md): aviso; AURA_EDITORIAL_ESTRITO=1 rejeita as regras objetivas
    ee, ew = padrao_editorial.avaliar(q); e += ee; w += ew
    return e, w


def conteudo(q):
    """Detectores de defeito de CONTEÚDO (tool/content/pipeline/qualidade_conteudo.py): severidade alta => erro duro; média/baixa => aviso.
    Ruído baixo (explicação curta sem causal, pista de formato isolada) vira aviso só quando há >=2 pistas; ver o módulo."""
    import qualidade_conteudo as QC
    e, w = [], []
    for f in QC.avaliar(q):
        (e if f["severidade"] == "alta" else w).append(f"conteudo:{f['tipo']}:{f['severidade']}:{f['evidencia'][:80]}")
    return e, w


def gabarito_mais_longa(q):
    a = q["alternativas"]
    return max(range(len(a)), key=lambda i: len(a[i])) == q["gabarito"] and sorted(len(x) for x in a)[-1] > sorted(len(x) for x in a)[-2]


_WRAP = r'''
import json, sys
src = json.load(open(sys.argv[1], encoding="utf-8"))["codigo"]
ns = {}
exec(compile(src, "verificacao", "exec"), ns)
import sympy
def eq(a, b):
    try:
        if isinstance(a, str) or isinstance(b, str): return str(a).strip().lower() == str(b).strip().lower()
        d = sympy.nsimplify(a) - sympy.nsimplify(b) if not (isinstance(a, float) or isinstance(b, float)) else None
        if d is not None: return sympy.simplify(d) == 0
        return abs(float(a) - float(b)) <= 1e-6 * max(1.0, abs(float(b)))
    except Exception: return a == b
v, c = ns["valores"], ns["correta"]
print(json.dumps([i for i, x in enumerate(v) if eq(x, c)]))
'''
_DENY = re.compile(r"(import\s+(os|sys|subprocess|socket|shutil|pathlib|requests|urllib)|__import__|open\s*\(|eval\s*\(|exec\s*\(|input\s*\()")


def _rodar_sandbox(codigo, timeout):
    """Docker descartável sem rede/FS/credenciais; código entra por stdin. Retorna (rc, stdout, stderr)."""
    import uuid
    nome = "aura-verif-" + uuid.uuid4().hex[:10]
    payload = json.dumps({"codigo": codigo})
    cmd = ["docker", "run", "--rm", "-i", "--name", nome, "--network", "none", "--read-only", "--cap-drop", "ALL",
           "--security-opt", "no-new-privileges", "--memory", "256m", "--memory-swap", "256m", "--cpus", "1",
           "--pids-limit", "64", "--tmpfs", "/tmp:size=16m,noexec", "aura-verif", "python", "-I", "-c", _WRAP_STDIN]
    try:
        r = subprocess.run(cmd, input=payload, capture_output=True, text=True, encoding="utf-8", timeout=timeout)
    except subprocess.TimeoutExpired:
        subprocess.run(["docker", "kill", nome], capture_output=True)
        return None, "", "timeout"
    except FileNotFoundError:
        return -1, "", "sandbox_indisponivel"
    if r.returncode == 125 or any(m in r.stderr for m in _INFRA_MARCAS):
        return -1, "", "sandbox_indisponivel"
    return r.returncode, r.stdout, r.stderr


_INFRA_MARCAS = ("Unable to find image", "Cannot connect", "failed to connect to the docker", "error during connect", "docker daemon", "dockerDesktopLinuxEngine", "docker API")


def docker_disponivel(timeout=15):
    """Preflight: o sandbox responde? (infraestrutura, não é falha da questão). AURA_SANDBOX=local dispensa o Docker."""
    if os.environ.get("AURA_SANDBOX") == "local": return True
    try: r = subprocess.run(["docker", "image", "inspect", "aura-verif"], capture_output=True, timeout=timeout)
    except (FileNotFoundError, subprocess.TimeoutExpired): return False
    return r.returncode == 0


_WRAP_STDIN = _WRAP.replace('json.load(open(sys.argv[1], encoding="utf-8"))', 'json.load(sys.stdin)')


def verificar_calculo(q, timeout=30):
    """Executa `verificacao.codigo` em sandbox Docker (ver tool/content/sandbox). Retorna (erros, avisos)."""
    v = q.get("verificacao")
    if not v: return [], []
    if v.get("tipo") != "python" or not isinstance(v.get("codigo"), str): return ["verificacao_invalida"], []
    if _DENY.search(v["codigo"]): return ["verificacao_codigo_proibido"], []
    if os.environ.get("AURA_SANDBOX") == "local":  # INSEGURO: só depuração
        with tempfile.TemporaryDirectory() as td:
            pj, pw = os.path.join(td, "v.json"), os.path.join(td, "w.py")
            json.dump({"codigo": v["codigo"]}, open(pj, "w", encoding="utf-8")); open(pw, "w", encoding="utf-8").write(_WRAP)
            try: r = subprocess.run([sys.executable, "-I", pw, pj], capture_output=True, text=True, timeout=timeout, cwd=td)
            except subprocess.TimeoutExpired: return ["verificacao_timeout"], []
        rc, out, err = r.returncode, r.stdout, r.stderr
    else:
        rc, out, err = _rodar_sandbox(v["codigo"], timeout)
        if rc is None: return ["verificacao_timeout"], []
        if rc == -1: return [INFRA], []
    if rc != 0: return ["verificacao_erro_execucao:" + (err.strip().splitlines() or ["?"])[-1][:120]], []
    try: idx = json.loads(out.strip().splitlines()[-1])
    except Exception: return ["verificacao_saida_invalida"], []
    if idx != [q["gabarito"]]: return [f"verificacao_diverge:calculo_aponta={idx}_gabarito={q['gabarito']}"], []
    return [], []


def expira_em(q):
    """Data de expiração sugerida para conteúdo mutável (revisão obrigatória até lá)."""
    import datetime
    if q["materia"] not in MUTAVEIS or not q.get("data_referencia"): return None
    dias = 180 if q["materia"] == "atualidades" else 365
    return (datetime.date.fromisoformat(q["data_referencia"]) + datetime.timedelta(days=dias)).isoformat()
