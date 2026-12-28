#!/usr/bin/env python3
"""Orquestrador de agentes Claude Code (claude -p --agent) com fila persistente e controle de orçamento.
Só biblioteca padrão. Estado em tool/content/api/orq/ (fila.json versionada; uso/locks/runs ignorados pelo git).

  python orquestrador.py semear [--forcar]      cria a fila inicial (idempotente: nunca sobrescreve tarefas existentes)
  python orquestrador.py expandir --lote lote-0006 --materias 10 --qtd 40   acrescenta produção p/ matérias de menor cobertura
  python orquestrador.py dry-run [--max N]      estimativa + checagem de tetos; OBRIGATÓRIO antes de executar
  python orquestrador.py executar [--max N] [--concorrencia 3] [--lote L]   exige dry-run válido, AUTORIZADO e ANTHROPIC_API_KEY no ambiente
  python orquestrador.py consolidar             SEM API: migra a fila, reconhece entregas existentes/vazias e roda ingest/dedupe locais
  python orquestrador.py status | relatorio | liberar <id> | retomar <id>

Garantias: nenhuma chamada sem (dry-run válido + AUTORIZADO com confirmações + chave no ambiente). A chave nunca é impressa/gravada
(saídas são redigidas). max-budget-usd do Claude é verificado entre turnos e NÃO é garantia: por isso há reserva antecipada,
margem, teto global acumulado (independe do mês civil), teto mensal do Console e parada (HALT) se o custo real não puder ser lido."""
import argparse, collections, datetime, glob, hashlib, json, math, os, re, shutil, subprocess, sys, threading, time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import estimar  # preços e premissas de tokens (reuso)

CONTENT = os.path.abspath(os.path.join(AQUI, ".."))
ROOT = os.path.abspath(os.path.join(CONTENT, "..", ".."))
ORQ = os.environ.get("ORQ_DIR", os.path.join(AQUI, "orq"))
F = lambda n: os.path.join(ORQ, n)
MODELO, EFFORT = "claude-sonnet-5-5", "medium"  # obrigatórios; sem fallback para outro modelo
PRECO = "sonnet-5.5"

CFG_PADRAO = {
    "teto_global_usd": 85.0,        # acumulado em TODO o ciclo promocional (créditos US$ 98,18; folga p/ o que não for coberto)
    "teto_mensal_console_usd": 90.0,  # limite do Console (mês civil), checado também localmente
    "margem": 0.15,                 # teto efetivo = teto * (1 - margem)
    "consumo_externo_usd": None,    # DONO preenche: gasto já feito por outras chaves/Console; None bloqueia a execução
    "saldo_nao_pago_usd": 0.02,     # informado pelo dono; origem não esclarecida
    "teto_lote_usd": {"padrao": 15.0},
    "concorrencia": 3, "max_tentativas": 2, "timeout_s": 3600, "fator_orcamento_tarefa": 1.6, "orcamento_minimo_tarefa": 0.5,
}
# tipo -> (agente padrão, perfil de custo de estimar.TAREFAS, local?, ferramentas web)
TIPOS = {
    "producao": ("esp-{slug}", "autoral", False, True), "teoria": ("esp-{slug}", "autoral", False, True),
    "trilha": ("esp-{slug}", "autoral", False, False), "reparo": ("esp-{slug}", "autoral", False, True),
    "resolucao_cega": ("valida-gabaritos", "validacao", False, False), "ambiguidade": ("valida-gabaritos", "validacao", False, False),
    "revisao_pedagogica": ("revisor-pedagogico", "revisao_explicacao", False, False),
    "revisao_distratores": ("revisor-pedagogico", "revisao_explicacao", False, False),
    "revisao_enade": ("revisor-enade", "revisao_explicacao", False, True),  # só categoria enade; mesmo formato de saída da revisão pedagógica (ingest-review)
    "classificacao": ("revisor-pedagogico", "classificacao", False, False),
    "revisao_normativa": ("auditor-legislacao", "validacao", False, True),
    "revisao_fontes": ("auditor-fontes-licencas", "validacao", False, True),
    "recuperacao": ("esp-{slug}", "autoral", False, True), "teoria_compl": ("esp-{slug}", "autoral", False, True),
    "revisao_teoria": ("revisor-pedagogico", "revisao_explicacao", False, True), "fontes_dossie": ("auditor-legislacao", "validacao", False, True),
    "ingest_fontes": (None, None, True, False), "herdar_resolucao": (None, None, True, False),
    "ingest": (None, None, True, False), "dedupe": (None, None, True, False), "blind_export": (None, None, True, False),
    "ingest_resolution": (None, None, True, False), "ingest_review": (None, None, True, False),
    "consolidacao": (None, None, True, False), "relatorio": (None, None, True, False),
}
LOCAL_CMD = {"ingest_fontes": "ingest-fontes", "herdar_resolucao": "herdar-resolucao", "ingest": "ingest", "dedupe": "dedupe", "blind_export": "blind-export", "ingest_resolution": "ingest-resolution",
             "ingest_review": "ingest-review", "consolidacao": "status", "relatorio": "report"}
FINAL = ("concluida", "sem_itens_elegiveis")  # terminais p/ dependências; "concluida" = autoria/execução feita, NÃO aprovação pedagógica
HALT_PADROES = re.compile(r"credit balance|insufficient (funds|credit)|billing|spend limit|usage limit|payment|enforced_spend_limit|quota", re.I)
RATE_PADROES = re.compile(r"rate.?limit|429|overloaded|529|too many requests", re.I)
_lock = threading.RLock()


# ---------- util ----------
def agora(): return datetime.datetime.now().isoformat(timespec="seconds")
def mes(): return datetime.date.today().strftime("%Y-%m")

def ler_json(p, padrao):
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else padrao

def gravar_json(p, obj):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    tmp = p + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f: json.dump(obj, f, ensure_ascii=False, indent=1, sort_keys=True)
    os.replace(tmp, p)  # checkpoint atômico

def redigir(txt):
    """Remove a chave (valor exato ou padrão sk-ant-...) de qualquer texto antes de gravar/imprimir."""
    k = os.environ.get("ANTHROPIC_API_KEY")
    if k: txt = txt.replace(k, "[REDIGIDO]")
    return re.sub(r"sk-ant-[A-Za-z0-9_\-]{8,}", "[REDIGIDO]", txt)

def _fontes_norm():
    p = os.path.join(CONTENT, "curriculum", "fontes_normativas.json")
    return json.load(open(p, encoding="utf-8")).get("materias", {}) if os.path.exists(p) else {}
FONTES_NORM = _fontes_norm()

def cfg():
    c = dict(CFG_PADRAO); c.update(ler_json(F("orcamento.json"), {})); return c

def fila(): return ler_json(F("fila.json"), {"tarefas": []})["tarefas"]
def salvar_fila(ts): gravar_json(F("fila.json"), {"tarefas": ts, "atualizado_em": agora()})

def contar_linhas(p):
    return sum(1 for l in open(p, encoding="utf-8") if l.strip()) if os.path.exists(p) else 0


# ---------- tarefas ----------
AGENTE_CONTEUDO = "aura-conteudo"
DISCIPLINAS = os.path.join(AQUI, "..", "curriculum", "disciplinas.json")  # fixo no repo (não segue CONTENT, que os testes trocam)


def e_agente_autor(a):
    """Agente de autoria: `esp-<slug>` (transitório, até a E6) ou `aura-conteudo` (disciplina e categoria vão na tarefa)."""
    return bool(a) and (a == AGENTE_CONTEUDO or a.startswith("esp-"))


def slug_do_agente(t):
    """Disciplina que o agente de autoria da tarefa atende."""
    return t["materia"] if t.get("agente") == AGENTE_CONTEUDO else (t.get("agente") or "")[4:]


def validar_conteudo(materia, categoria):
    """Os 3 parâmetros do `aura-conteudo` (a tarefa é o `tipo`). Devolve a categoria; ValueError se a disciplina ou a categoria não existem no catálogo."""
    d = json.load(open(DISCIPLINAS, encoding="utf-8"))["disciplinas"].get(materia)
    if not d: raise ValueError(f"aura-conteudo: disciplina fora do catálogo de 120: {materia}")
    if categoria is None and len(d["categorias"]) == 1: categoria = d["categorias"][0]
    if categoria is None: raise ValueError(f"aura-conteudo: informe a categoria de {materia} ({', '.join(d['categorias'])})")
    if categoria not in d["categorias"]: raise ValueError(f"aura-conteudo: {materia} não tem a categoria {categoria} ({', '.join(d['categorias'])})")
    return categoria


def agente_da_materia(padrao, materia):
    """Agente `esp-<slug>`; matéria agrupada (ex.: dir_financeiro) usa a associação explícita de agents/mapa_materia_agente.json."""
    try:
        m = json.load(open(os.path.join(CONTENT, "agents", "mapa_materia_agente.json"), encoding="utf-8")).get(materia)
    except OSError:
        m = None
    r = padrao.replace(f"esp-{materia}", m) if m and padrao.startswith("esp-") else padrao
    # disciplina sem `esp-*` (as 38 novas do catálogo) cai no agente único de conteúdo
    return AGENTE_CONTEUDO if r.startswith("esp-") and not agente_existe(r) and agente_existe(AGENTE_CONTEUDO) else r


def nova_tarefa(id, tipo, lote, materia=None, area=None, qtd=0, objetivo="", entradas=(), saidas=(), depende_de=(), prioridade=3, agente=None, **extra):
    ag, perfil, local, _ = TIPOS[tipo]
    agente = agente or (agente_da_materia(ag.format(slug=materia), materia) if ag else None)
    if agente == AGENTE_CONTEUDO: extra["categoria"] = validar_conteudo(materia, extra.get("categoria"))
    t = {"id": id, "tipo": tipo, "materia": materia, "area": area or materia, "agente": agente, "lote": lote, "objetivo": objetivo or tipo,
         "qtd": qtd, "orcamento_usd": 0.0, "estimativa_usd": 0.0, "estado": "pendente", "entradas": list(entradas), "saidas": list(saidas),
         "depende_de": list(depende_de), "prioridade": prioridade, "tentativas": 0,
         "consumo": {"custo_usd": 0.0, "tokens_in": 0, "tokens_out": 0, "cache_read": 0, "cache_create": 0, "chamadas_web": 0, "turnos": 0},
         "checkpoint": None, "validacao": None, **extra}
    estimar_tarefa(t); return t

def estimar_tarefa(t, c=None):
    """Estimativa (dry-run): custo por questão de estimar.py + sobrecarga do agente (protocolo, ctx, turnos). Calibrar com o uso real."""
    c = c or cfg(); _, perfil, local, _ = TIPOS[t["tipo"]]
    if local: t["estimativa_usd"] = t["orcamento_usd"] = 0.0; return
    n = max(t["qtd"], 1); p = estimar.TAREFAS[perfil]
    por_q = estimar.custo_chamada(PRECO, p["in"], p["out"])
    turnos = 12 + n / 4
    sobre = (60000 * 2.0 * 1.25 + turnos * 40000 * 0.10) / 1e6  # contexto inicial (escrita de cache) + releituras do contexto
    bruta = round(por_q * n + sobre, 3)
    t["orcamento_usd"] = round(max(c["orcamento_minimo_tarefa"], bruta * c["fator_orcamento_tarefa"]), 2)  # teto de gasto: fórmula conservadora original
    cal = CALIBRACAO.get(t["tipo"])  # custo REAL observado (fila de 2026-11-27): média/tarefa e qtd média; reserva conservadora de 25%
    t["estimativa_usd"] = round(cal[0] * (0.5 + 0.5 * n / cal[1]) * 1.25, 3) if cal else bruta

# tipo -> (custo médio real por tarefa US$, qtd média por tarefa) · fila 2026-11-27: 178 tarefas, US$ 32,41
CALIBRACAO = {"producao": (0.59, 40), "resolucao_cega": (0.08, 39), "revisao_pedagogica": (0.224, 38), "revisao_enade": (0.224, 38), "revisao_fontes": (0.184, 41), "revisao_distratores": (0.11, 40),
              "revisao_normativa": (0.19, 40), "teoria": (0.109, 3), "reparo": (0.098, 2), "recuperacao": (0.45, 25), "teoria_compl": (0.25, 5), "revisao_teoria": (0.15, 10), "fontes_dossie": (0.35, 20)}

def agente_existe(a): return os.path.exists(os.path.join(ROOT, ".claude", "agents", a + ".md"))


# ---------- orçamento ----------
def usos():
    p = F("uso.jsonl")
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []

def gasto():
    u = usos(); m = mes()
    return {"total": sum(x["custo_usd"] for x in u), "mes": sum(x["custo_usd"] for x in u if x["em"][:7] == m),
            "lote": collections.Counter({l: sum(x["custo_usd"] for x in u if x["lote"] == l) for l in {x["lote"] for x in u}})}

def reservado(ts, lote=None):
    return sum(t["orcamento_usd"] for t in ts if t["estado"] == "em_execucao" and (lote is None or t["lote"] == lote))

def pode_iniciar(t, ts, c):
    """(ok, motivo). Reserva antecipada: gasto real + reservas em voo + orçamento desta tarefa <= tetos efetivos."""
    if c.get("consumo_externo_usd") is None: return False, "consumo_externo_usd não informado em orcamento.json (consumo compartilhado desconhecido)"
    g = gasto(); k = 1 - c["margem"]; ext = c["consumo_externo_usd"] + c["saldo_nao_pago_usd"]
    r = reservado(ts); need = t["orcamento_usd"]
    if g["total"] + ext + r + need > c["teto_global_usd"] * k: return False, "teto global acumulado (com margem)"
    if g["mes"] + r + need > c["teto_mensal_console_usd"] * k: return False, "teto mensal do Console (com margem)"
    tl = c["teto_lote_usd"].get(t["lote"], c["teto_lote_usd"]["padrao"])
    if g["lote"].get(t["lote"], 0) + reservado(ts, t["lote"]) + need > tl: return False, f"teto do lote {t['lote']}"
    return True, ""


# ---------- prompts ----------
def prompt(t):
    s = t["saidas"]; e = t["entradas"]; tmp = os.path.relpath(os.path.join(ORQ, "tmp", t["id"]), ROOT).replace("\\", "/")
    base = (f"Tarefa {t['id']} ({t['tipo']}) · lote {t['lote']} · matéria {t['materia']} · área {t['area']}. Objetivo: {t['objetivo']}.\n"
            f"Siga o protocolo `docs/content/agentes/PROTOCOLO_ESPECIALISTA.md`, `tool/content/pipeline/SCHEMA.md` e o seu arquivo de agente. Rode ctx.py da matéria se for produzir.\n"
            f"REGRAS DE EXCLUSIVIDADE: grave SOMENTE nos arquivos de saída listados; se algum já existir e tiver conteúdo, NÃO o sobrescreva (pare e informe). "
            f"Scripts temporários só em `{tmp}/` (não compartilhe com outros agentes). NÃO rode run.py nem edite estado, COBERTURA, roadmap, registro compartilhado, banco ou produção; o coordenador consolida. "
            f"Sem copiar bancos de questões/provas; sem inventar lei, artigo, julgado, autor ou referência (na dúvida, descarte/marque). Revisão de IA não é revisão humana: itens que exijam especialista humano ficam sinalizados. "
            f"Entradas: {e or '(nenhuma)'}\nSaídas (únicas permitidas): {s}\n")
    if t.get("agente") == AGENTE_CONTEUDO:
        base += (f"PARÂMETROS DO AGENTE DE CONTEÚDO: disciplina={t['materia']} · categoria={t['categoria']} · tarefa={t['tipo']}. "
                 f"Rode `python tool/content/agents/ctx.py {t['materia']} --categoria {t['categoria']}` e leia `docs/content/categorias/{t['categoria']}.md`; "
                 f"questão da categoria `enade` não pode ter outra categoria.\n")
    if t["tipo"] in ("producao", "reparo", "recuperacao"):
        base += ("AUTOCORREÇÃO OBRIGATÓRIA (PROTOCOLO_ESPECIALISTA.md): antes de entregar, rode `python tool/content/pipeline/autocheck.py <seu JSONL de questões>` e corrija cada alerta; "
                 "dificuldade por mérito, sem cota; distratores = erros plausíveis de aluno; explicação cita o conteúdo, nunca a posição.\n")
    if t["materia"] in FONTES_NORM:
        fn = FONTES_NORM[t["materia"]]
        base += ("FONTES OFICIAIS CADASTRADAS (matriz `curriculum/fontes_normativas.json`) para esta matéria: " + "; ".join(f"{k}={v}" for k, v in fn["fontes"].items()) +
                 (f". DOSSIÊ verificado: `{fn['dossie']}` (é PISTA de segunda mão, não prova: confirme o dispositivo na fonte oficial (vigência e correspondência com a questão) ou registre a limitação)" if fn.get("dossie") and os.path.exists(os.path.join(ROOT, fn["dossie"])) else "") +
                 ". Cite SOMENTE ids desta lista e SOMENTE dispositivo que você abriu na fonte (WebFetch) nesta tarefa ou que consta no dossiê; nunca cite de memória nem declare verificação por conta própria; sem acesso => descarte a questão.\n")
    ids = f"ids `L{int(t['lote'][-4:])}-{t['id']}-NNN`"
    por = {
        "producao": f"ENTREGA ÚNICA: SOMENTE {t['qtd']} questões inéditas (1 por linha, JSONL) em {s[0]}; NÃO produza teoria (é outra tarefa); {ids}; priorize tópicos com lacuna e use apenas tópicos existentes na matriz (ctx.py); 3 categorias só quando pedagogicamente cabível; sem variantes numéricas artificiais; correta mais longa em no máx. ~25%. "
                   f"PROIBIDO encher explicação ou distrator com frases genéricas para atingir tamanho mínimo: explicação curta e correta vale mais que longa e vazia; explique por que a correta é correta e por que cada distrator falha. Se as Entradas listarem um arquivo, ele já contém questões válidas: não as repita nem altere; entregue só as que faltam.",
        "reparo": f"Reescreva/substitua as questões listadas nas entradas gerando novas em {s[0]} com ids `...-R<NN>` novos; não altere ids existentes.",
        "teoria": f"ENTREGA ÚNICA: {t['qtd']} fichas teóricas (1 por linha, JSONL) em {s[0]}, campos `id` (`L{int(t['lote'][-4:])}-{t['id']}-T01..`), `materia`, `topico` (existente na matriz), `titulo`, `conteudo` (texto didático e correto, sem enchimento), `referencias` [{{fonte,citacao}}], `data_referencia`, `origem`. NÃO produza questões. Não invente lei, artigo ou autor; na dúvida, omita.",
        "recuperacao": f"RECUPERAÇÃO: cada linha de `{e[0] if e else ''}` é uma questão rejeitada (campos: id, enunciado, alternativas, gabarito, explicacao, referencias, motivos, resolucao, grupo). Corrija SOMENTE o apontado e mantenha o conteúdo conceitual: grave em {s[0]} (JSONL, schema do SCHEMA.md) a versão corrigida com id novo `L{int(t['lote'][-4:])}-{t['id']}-NNN`, `reparo_de`=id original e `mudanca`=`cosmetica` (enunciado, alternativas e gabarito IDÊNTICOS ao original) ou `substantiva`. Se o problema for conceitual/ambíguo/gabarito discutível ou você não conseguir corrigir com segurança, NÃO corrija: liste o id e o motivo em {s[1] if len(s) > 1 else s[0]} ({{\"id\",\"motivo\"}}, crie o arquivo mesmo vazio). Regras: não reescreva do zero; não encha com frases genéricas; não crie viés inverso nem force letra do gabarito; explicação cita o CONTEÚDO das alternativas, nunca a posição; referências só de dispositivo que você abriu na fonte oficial nesta tarefa.",
        "teoria_compl": f"TEORIA COMPLEMENTAR (não produza questões): grave em {s[0]} {t['qtd']} itens JSONL de matéria {t['materia']}, cada um com `id` (`L{int(t['lote'][-4:])}-{t['id']}-NN`), `materia`, `topico` (existente na matriz), `tipo` (`exemplo_resolvido`|`resumo`|`erros_comuns`), `titulo`, `conteudo` (didático, correto, sem enchimento), `referencias` [{{fonte,citacao}}], `data_referencia`, `origem`. Distribua pelos tópicos de menor cobertura; sem lei/artigo/autor inventado.",
        "revisao_teoria": f"Revise as fichas de {e}: grave em {s[0]} {{\"id\",\"parecer\":\"aprovado|ajustar|rejeitar\",\"topico_ok\":bool,\"referencias_ok\":true|false|null,\"nota\",\"motivos\":[...]}}. Confira correção do conteúdo, tópico na matriz, referências reais (WebFetch em fonte oficial quando normativa), ausência de enchimento. Parecer de IA não substitui revisão humana.",
        "fontes_dossie": f"DOSSIÊ DE FONTES: para {t['materia']}, abra por WebFetch os textos oficiais listados no bloco de fontes e grave em {s[0]} um JSON {{\"materia\",\"consultado_em\",\"fontes\":[{{\"fonte\",\"url\",\"acessivel\":bool,\"dispositivos\":[{{\"topico\",\"citacao\",\"resumo\":\"parafrase curta do conteúdo lido\",\"vigente\":true|false|null}}]}}]}} com 8-15 dispositivos estáveis e relevantes por fonte, SÓ o que você leu. Se a página não abrir, `acessivel`=false e nenhum dispositivo. Sem memória.",
        "trilha": f"Produza a trilha de estudo (tópicos, subtópicos, pré-requisitos, ordem) em {s[0]} (JSON).",
        "resolucao_cega": f"RESOLUÇÃO CEGA: leia SOMENTE {', '.join('`' + z + '`' for z in e)}. NÃO abra autoria/, estado/, revisao/ nem qualquer arquivo com o gabarito da área. Para cada questão grave em {s[0]} uma linha (schema v2, evidência proporcional; concordância sem evidência NÃO vale): {{\"id\",\"resposta\":0-3 (0-4 se a questão tiver 5 alternativas),\"confianca\":\"alta|media|baixa\",\"ambigua\":bool,\"analise\":[uma justificativa por alternativa, distintas, mínimo 20/30/45 caracteres para fácil/média/difícil],\"evidencia\":{{\"tipo\":\"calculo|conceito|dispositivo|interpretacao\",\"texto\":\">=40 caracteres\",\"calculo\":\"código/expressão Python realmente executado (obrigatório se numérica)\",\"dispositivo\":\"art. N + norma (obrigatório se tipo=dispositivo)\"}},\"duvidas\":[{{\"alternativa\":0-3 (0-4 se 5 alternativas),\"tipo\":\"ambiguidade|fonte|calculo|enunciado\",\"descricao\"}}]}} ([] se nenhuma). Resolva de verdade, uma a uma; em cálculo execute Python; marque dúvidas em vez de forçar uma resposta.",
        "ambiguidade": f"Para cada questão de {e} aponte ambiguidade/duas corretas/enunciado incompleto em {s[0]} ({{\"id\",\"ambigua\",\"motivo\"}}).",
        "revisao_pedagogica": f"Revise cada questão de {e}: grave em {s[0]} {{\"id\",\"parecer\":\"aprovado|ajustar|rejeitar\",\"qualidade_explicacao\":1-5,\"distratores\":\"bons|aceitaveis|fracos\",\"fonte_verificada\":true|false|null,\"fonte_nota\",\"motivos\":[...]}}. Seja crítico; confira dificuldade, categoria, tópico e explicação.",
        "revisao_enade": f"REVISÃO ENADE (use o seu arquivo de agente e `docs/content/categorias/enade.md`): revise cada questão de {e} e grave em {s[0]} {{\"id\",\"parecer\":\"aprovado|ajustar|rejeitar\",\"qualidade_explicacao\":1-5,\"distratores\":\"bons|aceitaveis|fracos\",\"fonte_verificada\":true|false|null,\"fonte_nota\",\"motivos\":[...]}}. Confira aderência às Diretrizes Curriculares do curso, situação profissional/estudo de caso, 4 ou 5 alternativas, `preserve_option_order` quando a ordem importa e que a questão NÃO sirva a outra categoria. Conteúdo de saúde ou normativo exige revisão humana por conselho profissional: não declare `fonte_verificada=true` sem fonte oficial consultada. Seja crítico.",
        "revisao_distratores": f"Avalie {e} (plausibilidade dos distratores, viés da correta mais longa, enchimento genérico em explicações/distratores feito só para atingir tamanho mínimo); grave em {s[0]} {{\"id\",\"problema\",\"proposta\"}} só para itens com problema, sem alterar IDs nem aprovar nada. Proposta nunca usa frase genérica para ganhar tamanho.",
        "classificacao": f"Reavalie dificuldade e categorias (enem/vestibular/concurso/enade; enade nunca junto de outra categoria) de {e}; grave {{\"id\",\"dificuldade\",\"categorias\",\"motivo\"}} em {s[0]}.",
        "revisao_normativa": f"Confira dispositivos/normas citados em {e}; só conclua `fonte_verificada=true` com fonte oficial consultada; grave em {s[0]}.",
        "revisao_fontes": f"Confira as referências de {e} contra fontes oficiais e grave em {s[0]} ({{\"id\",\"fonte_verificada\":true|false|null,\"nota\"}}). Não invente.",
    }[t["tipo"]]
    return base + por + "\nResponda em UMA linha: arquivos gravados e contagens."


# ---------- execução ----------
def montar_cmd(t, orcamento, web):
    exe = shutil.which("claude") or "claude"
    tools = ["Read", "Grep", "Glob", "Write", "Edit", "Bash(python *)"] + (["WebFetch", "WebSearch"] if web else [])
    return [exe, "-p", "--agent", t["agente"], "--model", MODELO, "--effort", EFFORT, "--max-budget-usd", f"{orcamento:.2f}",
            "--output-format", "json", "--permission-mode", "acceptEdits", "--allowedTools", ",".join(tools), "--no-session-persistence"]

def extrair(out):
    """Extrai o objeto de resultado do JSON do claude (dict ou lista de eventos)."""
    try: d = json.loads(out)
    except Exception: return None
    if isinstance(d, list): d = next((x for x in reversed(d) if isinstance(x, dict) and x.get("type") == "result"), None)
    return d if isinstance(d, dict) else None

def registrar_uso(t, d):
    u = d.get("usage") or {}; st = u.get("server_tool_use") or {}
    custo = d.get("total_cost_usd")
    r = {"em": agora(), "tarefa": t["id"], "lote": t["lote"], "materia": t["materia"], "agente": t["agente"], "custo_usd": float(custo or 0),
         "tokens_in": u.get("input_tokens", 0), "tokens_out": u.get("output_tokens", 0), "cache_read": u.get("cache_read_input_tokens", 0),
         "cache_create": u.get("cache_creation_input_tokens", 0), "chamadas_web": (st.get("web_search_requests", 0) or 0) + (st.get("web_fetch_requests", 0) or 0),
         "turnos": d.get("num_turns", 0), "modelos": list((d.get("modelUsage") or {}).keys())}
    with _lock:
        with open(F("uso.jsonl"), "a", encoding="utf-8") as f: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    for k in ("tokens_in", "tokens_out", "cache_read", "cache_create", "chamadas_web", "turnos"): t["consumo"][k] += r[k]
    t["consumo"]["custo_usd"] = round(t["consumo"]["custo_usd"] + r["custo_usd"], 6)
    return r

def halt(motivo):
    gravar_json(F("HALT"), {"em": agora(), "motivo": motivo})
    print(f"HALT: {motivo}", file=sys.stderr)

def rodar_agente(t, ts, c, runner=subprocess.run):
    """Executa uma tarefa. Retorna 'ok'|'falha'|'rate'|'halt'."""
    ag, perfil, local, web = TIPOS[t["tipo"]]
    orc = min(t["orcamento_usd"], c["teto_global_usd"])
    d_run = os.path.join(ORQ, "runs", t["id"]); os.makedirs(d_run, exist_ok=True); os.makedirs(os.path.join(ORQ, "tmp", t["id"]), exist_ok=True)
    try:
        p = runner(montar_cmd(t, orc, web), input=prompt(t), capture_output=True, text=True, encoding="utf-8", cwd=ROOT, env=os.environ.copy(), timeout=c["timeout_s"])
    except subprocess.TimeoutExpired:
        t["checkpoint"] = {"em": agora(), "nota": "timeout; resultado de custo desconhecido"}; halt(f"timeout em {t['id']}: custo real indeterminado"); return "halt"
    open(os.path.join(d_run, f"tentativa{t['tentativas']}.json"), "w", encoding="utf-8").write(redigir(p.stdout or ""))
    open(os.path.join(d_run, f"tentativa{t['tentativas']}.err"), "w", encoding="utf-8").write(redigir(p.stderr or "")[-4000:])
    d = extrair(p.stdout or "")
    texto = redigir(((p.stderr or "") + " " + (p.stdout or ""))[:6000])
    if d is None or not isinstance(d.get("total_cost_usd"), (int, float)):
        if HALT_PADROES.search(texto): halt(f"erro financeiro/limite em {t['id']}")
        elif RATE_PADROES.search(texto): return "rate"
        else: halt(f"custo não determinável em {t['id']} (rc={p.returncode}); novos disparos interrompidos")
        return "halt"
    registrar_uso(t, d)
    if d.get("total_cost_usd", 0) > t["orcamento_usd"] * 1.0 + 1e-9: t["checkpoint"] = {"em": agora(), "nota": f"estouro do orçamento da tarefa: {d['total_cost_usd']}"}
    if d.get("is_error") or p.returncode != 0:
        if HALT_PADROES.search(texto): halt(f"erro financeiro/limite em {t['id']}"); return "halt"
        if RATE_PADROES.search(texto): return "rate"
        return "falha"
    return "ok"

def saidas_ok(t): return all(os.path.exists(os.path.join(ROOT, s)) and os.path.getsize(os.path.join(ROOT, s)) > 0 for s in t["saidas"]) if t["saidas"] else True

def validar_saida(t):
    """Validação mínima local (JSONL parseável; contagem). Só as saídas DESTA tarefa contam. Autoria concluída ≠ validação pedagógica (`pedagogica`: False
    até a resolução cega/revisão rodarem). Produção/reparo com menos linhas que `qtd` = entrega `parcial` (recuperável por complemento)."""
    n = 0; descartes = 0
    for s in t["saidas"]:
        p = os.path.join(ROOT, s)
        if not os.path.exists(p): return {"ok": False, "motivo": f"saida ausente: {s}"}
        if s.endswith(".jsonl"):
            try: linhas = [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
            except Exception as e: return {"ok": False, "motivo": f"JSONL inválido em {s}: {e}"}
            if s == t["saidas"][0]: n = len(linhas)  # só a 1ª saída é a entrega; a 2ª (descartes) não conta como produção
            elif t["tipo"] == "recuperacao" and linhas: descartes = len(linhas)
        elif s.endswith(".json"):  # saída JSON única (ex.: dossiê de fontes): 1 documento parseável e não vazio
            try: doc = json.load(open(p, encoding="utf-8"))
            except Exception as e: return {"ok": False, "motivo": f"JSON inválido em {s}: {e}"}
            if s == t["saidas"][0]: n = 1 if doc else 0
    if t["saidas"] and n == 0 and not (t["tipo"] == "recuperacao" and descartes): return {"ok": False, "motivo": "saida vazia"}
    v = {"ok": True, "linhas": n, "em": agora(), "autoria": t["tipo"] in ("producao", "reparo", "teoria", "trilha", "recuperacao", "teoria_compl"), "pedagogica": False}
    if descartes: v["descartes"] = descartes
    if t["tipo"] in ("producao", "reparo") and t["qtd"] and n < t["qtd"]: v["parcial"] = {"esperado": t["qtd"], "existente": n}
    return v

def itens_elegiveis(t):
    """Nº de questões da área aptas à etapa da tarefa; None se não dá para saber (sem estado ou área ausente dele)."""
    p = os.path.join(CONTENT, "batches", t["lote"], "estado", "questoes.jsonl")
    # tarefa agrupada cobre várias áreas (uma por arquivo de autoria/cego nas entradas): olhar só t["area"] pulava as demais
    areas = {t["area"]} | {re.sub(r"(_cego)?\.jsonl$", "", os.path.basename(e)) for e in t.get("entradas", []) if "/autoria/" in e.replace("\\", "/") or e.endswith("_cego.jsonl")}
    rows = [q for q in (json.loads(l) for l in open(p, encoding="utf-8") if l.strip()) if q.get("area") in areas] if os.path.exists(p) else []
    if not rows: return None
    if t["tipo"] == "resolucao_cega": return sum(q["estado"] in ("aguardando_revisao", "em_revisao") for q in rows)
    return sum(q["estado"] == "em_revisao" and bool(q.get("resolucao_ok")) for q in rows)

def mudar(t, estado, nota):
    """Troca de estado preservando tentativas, consumo e o histórico de estados/checkpoints."""
    t.setdefault("historico_estados", []).append({"em": agora(), "de": t["estado"], "para": estado, "nota": nota, "checkpoint_anterior": t.get("checkpoint")})
    t["estado"] = estado; t["checkpoint"] = {"em": agora(), "nota": nota}

def triagem(t, ts):
    """Resolve SEM chamada paga o que já está resolvido. True se resolveu. Nunca sobrescreve nem fabrica entrada/resposta."""
    if t["saidas"] and saidas_ok(t):  # entrega já existe: reconhece
        v = validar_saida(t); t["validacao"] = v
        if not v["ok"]: mudar(t, "falha", "saida existente inválida (não sobrescrita): " + v["motivo"]); return True
        mudar(t, "concluida", "saida preexistente reconhecida sem chamada (autoria; sem aprovação pedagógica)")
        if v.get("parcial"): _complemento(t, ts, v["parcial"])
        return True
    if t["tipo"] in ("resolucao_cega", "revisao_pedagogica", "revisao_enade") and t["entradas"]:
        n = itens_elegiveis(t)
        if n == 0:
            mudar(t, "sem_itens_elegiveis", f"nenhuma questão elegível em {t['area']} (todas rejeitadas no ingest/etapa anterior); nada a resolver")
            t["validacao"] = {"ok": True, "linhas": 0, "pedagogica": False, "sem_itens": True}; return True
        if t["tipo"] == "resolucao_cega" and not os.path.exists(os.path.join(ROOT, t["entradas"][0])):
            mudar(t, "falha", "entrada cega ausente (há questões elegíveis ou área desconhecida: rode blind-export/confira o nome)"); return True
    return False

def _complemento(t, ts, parc):
    """Entrega parcial: a original fica concluída com o que existe; cria tarefa só p/ o que falta (arquivo próprio, sem sobrescrever)."""
    cid = t["id"] + "-compl"
    if t["id"].endswith("-compl") or any(x["id"] == cid for x in ts): return  # complemento não gera complemento (evita laço): fica sinalizado como parcial
    s0 = t["saidas"][0]; falta = parc["esperado"] - parc["existente"]
    ts.append(nova_tarefa(cid, t["tipo"], t["lote"], materia=t["materia"], area=t["area"], qtd=falta, prioridade=t["prioridade"], objetivo=f"complementar entrega parcial: faltam {falta} de {parc['esperado']}",
                          entradas=[s0], saidas=[s0[:-6] + "_compl.jsonl"], depende_de=list(t["depende_de"])))
    for x in ts:
        if t["id"] in x["depende_de"] and cid not in x["depende_de"]: x["depende_de"].append(cid)

QUALIDADE = [("0005-sistemas_operacionais-distratores", "revisao_distratores", "sistemas_operacionais", "revisor-pedagogico", "correta=mais longa em 42-52% das questões; explicações curtas/infladas"),
             ("0005-saude_publica_sus-normativa", "revisao_normativa", "saude_publica_sus", "auditor-legislacao", "referências legais citadas sem conferência em fonte oficial"),
             ("0005-psicologia_educacao-fontes", "revisao_fontes", "psicologia_educacao", "auditor-fontes-licencas", "referências ausentes")] + [
            (f"0005-{a}-enchimento", "revisao_distratores", a, "revisor-pedagogico", "≥50% das explicações < 260 caracteres (mínimo 200): checar enchimento artificial")
            for a in ("arquitetura_computadores", "auditoria", "engenharia_software", "gestao_processos_qualidade", "governanca_ti", "psicologia_educacao")]

def migrar(ts):
    """Separa produção de teoria (tarefas independentes) e enfileira as revisões de qualidade relatadas. Idempotente; não toca consumo/histórico."""
    ex = {x["id"] for x in ts}
    for t in list(ts):
        if t["tipo"] == "producao" and len(t["saidas"]) > 1:
            tid = t["id"].replace("-prod", "-teoria"); extra = t["saidas"][1:]; t["saidas"] = t["saidas"][:1]
            if tid not in ex:
                ts.append(nova_tarefa(tid, "teoria", t["lote"], materia=t["materia"], area=t["area"], qtd=3, prioridade=t["prioridade"], saidas=extra,
                                      objetivo=f"3 fichas teóricas de {t['materia']} (separadas da produção de questões)")); ex.add(tid)
    return ts

def enfileirar_qualidade(ts):
    """Revisões de qualidade relatadas pelos agentes do lote-0005 (nada é aprovado por isso; só entra na fila)."""
    ex = {x["id"] for x in ts}
    for id, tipo, a, ag, obj in QUALIDADE:
        if id not in ex:
            ts.append(nova_tarefa(id, tipo, "lote-0005", materia=a, area=a, qtd=40, prioridade=3, agente=ag, objetivo=obj, entradas=[f"tool/content/batches/lote-0005/autoria/{a}.jsonl"],
                                  saidas=[f"tool/content/batches/lote-0005/revisao_reforcada/{id[5:]}.jsonl"])); ex.add(id)
    return ts

def reconciliar(ts):
    """Migra a fila e resolve sem custo o que já existe/está vazio. Só tarefas pagas, com dependências satisfeitas."""
    migrar(ts); por_id = {x["id"]: x for x in ts}; n = 0
    for t in list(ts):
        if TIPOS[t["tipo"]][2] or t["estado"] not in ("pendente", "falha") or not dep_ok(t, por_id): continue
        if t["estado"] == "falha" and t["tentativas"] > 0 and not str((t.get("validacao") or {}).get("motivo", "")).startswith("saida ausente") and "entrada cega ausente" not in str((t.get("checkpoint") or {}).get("nota", "")): continue
        n += triagem(t, ts)
    return n

def consolidar():
    """Sem API: reconcilia a fila e roda só os gates locais ingest/dedupe elegíveis (estrutura + duplicidade). Não executa agentes."""
    with Coordenador():
        ts = fila(); enfileirar_qualidade(ts); n = reconciliar(ts); salvar_fila(ts); print(f"reconciliadas {n} tarefas sem custo")
        while True:
            por_id = {x["id"]: x for x in ts}
            loc = [t for t in ts if t["estado"] == "pendente" and t["tipo"] in ("ingest", "dedupe") and dep_ok(t, por_id)]
            if not loc: break
            t = sorted(loc, key=lambda x: (x["prioridade"], x["id"]))[0]; t["tentativas"] += 1
            ok = rodar_local(t); t["estado"] = "concluida" if ok else "falha"; salvar_fila(ts); print(t["id"], t["estado"])
            if not ok: break
    resumo()

def rodar_local(t):
    run = os.path.join(CONTENT, "pipeline", "run.py")
    p = subprocess.run([sys.executable, run, LOCAL_CMD[t["tipo"]], t["lote"]] + (["--aplicar"] if t["tipo"] == "ingest_fontes" else []) if t["tipo"] != "relatorio" else [sys.executable, run, "report", t["lote"]],
                       capture_output=True, text=True, encoding="utf-8", cwd=ROOT)
    t["checkpoint"] = {"em": agora(), "saida": (p.stdout or "")[-500:], "rc": p.returncode}
    return p.returncode == 0

def dep_ok(t, por_id): return all(por_id.get(d, {}).get("estado") in FINAL for d in t["depende_de"])

def hash_fila(ts):
    return hashlib.sha256(json.dumps([(t["id"], t["orcamento_usd"], t["estado"]) for t in ts if t["estado"] in ("pendente", "interrompida", "falha")], sort_keys=True).encode()).hexdigest()

def elegiveis(ts, lote=None):
    por_id = {t["id"]: t for t in ts}
    r = [t for t in ts if t["estado"] in ("pendente",) and dep_ok(t, por_id) and (lote is None or t["lote"] == lote)]
    return sorted(r, key=lambda t: (t["prioridade"], t["id"]))


class Coordenador:
    """Só um coordenador por vez (lock exclusivo): impede dois processos de executar a mesma tarefa."""
    def __enter__(self):
        os.makedirs(ORQ, exist_ok=True)
        try: self.fd = os.open(F("COORDENADOR.lock"), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
        except FileExistsError: raise SystemExit("outro coordenador ativo (orq/COORDENADOR.lock). Se travou, confira que nenhum processo roda e remova o lock manualmente.")
        os.write(self.fd, f"{os.getpid()} {agora()}".encode()); return self
    def __exit__(self, *a):
        os.close(self.fd)
        try: os.remove(F("COORDENADOR.lock"))
        except OSError: pass

def autorizado():
    """Gate de execução real: AUTORIZADO deve conter JSON com as confirmações humanas (nada é presumido)."""
    a = ler_json(F("AUTORIZADO"), None)
    exigidas = ["creditos_promocionais_cobrem_claude_p_com_api_key", "saldo_nao_pago_esclarecido", "sem_forma_de_pagamento_e_sem_recarga_automatica"]
    if not isinstance(a, dict): return False, "arquivo orq/AUTORIZADO ausente (JSON com confirmações do dono)"
    faltam = [k for k in exigidas if a.get(k) is not True]
    return (not faltam), ("confirmações ausentes: " + ", ".join(faltam) if faltam else "")

def executar(maxn=None, conc=None, lote=None, runner=subprocess.run):
    c = cfg(); conc = conc or c["concorrencia"]
    if os.path.exists(F("HALT")): raise SystemExit("HALT ativo (orq/HALT): " + open(F("HALT")).read() + "\nInvestigue; remova o arquivo só depois de resolver.")
    ok, m = autorizado()
    if not ok: raise SystemExit("bloqueado: " + m)
    if not os.environ.get("ANTHROPIC_API_KEY"): raise SystemExit("ANTHROPIC_API_KEY ausente do ambiente atual (não é lida de arquivo)")
    ts = fila(); dr = ler_json(F("dryrun.json"), {})
    if dr.get("hash") != hash_fila(ts): raise SystemExit("dry-run ausente/desatualizado para a fila atual: rode `dry-run`")
    with Coordenador():
        res = [t["id"] for t in ts if t["estado"] == "em_execucao" and t.get("modo") == "assinatura"]
        if res: raise SystemExit(f"reservas do modo assinatura em voo (exclusão mútua): {res[:5]}... Rode `python assinatura.py status|entregar|soltar` antes de usar a API.")
        feitas = [0]; stop = threading.Event(); em_uso = set(); espera = [0.0]
        def salvar():
            with _lock: salvar_fila(ts)
        for t in ts:  # tarefa que ficou em_execucao = interrompida (custo possivelmente já gasto): não reexecuta sozinha
            if t["estado"] == "em_execucao": t["estado"] = "interrompida"; t["checkpoint"] = {"em": agora(), "nota": "interrompida; use `retomar <id>` após conferir uso"}
        salvar()

        def trabalhar(t):
            try:
                r = rodar_agente(t, ts, c, runner)
                with _lock:
                    if r == "ok":
                        t["validacao"] = validar_saida(t); t["estado"] = "concluida" if t["validacao"]["ok"] else "falha"
                        if t["validacao"].get("parcial"): _complemento(t, ts, t["validacao"]["parcial"])
                    elif r == "rate":
                        t["estado"] = "pendente" if t["tentativas"] < 5 else "falha"; espera[0] = max(espera[0], time.time() + 60 * (2 ** min(t["tentativas"], 4)))
                    elif r == "falha": t["estado"] = "falha" if t["tentativas"] >= c["max_tentativas"] else "pendente"
                    else: t["estado"] = "interrompida"; stop.set()
                    salvar_fila(ts)
            finally: em_uso.difference_update(t["saidas"])

        threads = []
        while not stop.is_set() and not os.path.exists(F("HALT")):
            with _lock:
                threads = [x for x in threads if x.is_alive()]
                # locais (sem custo): serial, apenas pelo coordenador, quando não há agente rodando
                loc = [t for t in elegiveis(ts, lote) if TIPOS[t["tipo"]][2]]
                if loc and not threads:
                    t = loc[0]; t["tentativas"] += 1; t["estado"] = "em_execucao"; salvar_fila(ts)
                    t["estado"] = "concluida" if rodar_local(t) else "falha"; salvar_fila(ts); continue
                cand = [t for t in elegiveis(ts, lote) if not TIPOS[t["tipo"]][2]]
                if not cand and not threads: break
                if maxn is not None and feitas[0] >= maxn and not threads: break
                if loc: cand = []  # drena agentes em voo para que o coordenador consolide (ingest/dedupe) sem corrida
                if len(threads) < conc and time.time() >= espera[0] and (maxn is None or feitas[0] < maxn):
                    mudou = False
                    for t in cand:
                        if set(t["saidas"]) & em_uso: continue  # arquivos exclusivos
                        if triagem(t, ts): salvar_fila(ts); mudou = True; continue
                        if not agente_existe(t["agente"]): t["estado"] = "falha"; t["checkpoint"] = {"nota": "agente inexistente"}; salvar_fila(ts); mudou = True; continue
                        ok, m = pode_iniciar(t, ts, c)
                        if not ok: print(f"não inicia {t['id']}: {m}"); continue
                        t["estado"] = "em_execucao"; t["modo"] = "api"; t["tentativas"] += 1; em_uso.update(t["saidas"]); feitas[0] += 1; salvar_fila(ts)
                        th = threading.Thread(target=trabalhar, args=(t,), daemon=True); th.start(); threads.append(th); break
                    else:
                        if not threads and not mudou: break  # nada iniciável (orçamento/dependências): encerra sem loop infinito
            time.sleep(0.2)
        for th in threads: th.join()
    resumo()

# ---------- comandos ----------
def dry_run(maxn=None):
    c = cfg(); ts = fila(); k = 1 - c["margem"]; falhas = []
    pend = [t for t in ts if t["estado"] in ("pendente", "interrompida", "falha")]
    if maxn: pend = pend[:maxn]
    por_lote = collections.Counter(); total = 0
    print(f"{'id':34}{'tipo':20}{'agente':28}{'qtd':>5}{'est.':>8}{'orç.':>7}")
    for t in pend:
        estimar_tarefa(t, c); total += t["orcamento_usd"]; por_lote[t["lote"]] += t["orcamento_usd"]
        if TIPOS[t["tipo"]][2] is False and not agente_existe(t["agente"]): falhas.append(f"agente inexistente: {t['agente']} ({t['id']})")
        print(f"{t['id']:34}{t['tipo']:20}{(t['agente'] or 'local'):28}{t['qtd']:>5}{t['estimativa_usd']:>8.2f}{t['orcamento_usd']:>7.2f}")
    g = gasto(); ext = (c["consumo_externo_usd"] or 0) + c["saldo_nao_pago_usd"]
    disp = c["teto_global_usd"] * k - g["total"] - ext
    print(f"\nModelo {MODELO} · effort {EFFORT} · concorrência {c['concorrencia']}\nOrçamento (pior caso) das tarefas: US$ {total:.2f} · estimativa: US$ {sum(t['estimativa_usd'] for t in pend):.2f}")
    print(f"Teto global efetivo: {c['teto_global_usd'] * k:.2f} · gasto registrado: {g['total']:.2f} · externo+não pago informado: {ext:.2f} · disponível: {disp:.2f}")
    for l, v in por_lote.items():
        tl = c["teto_lote_usd"].get(l, c["teto_lote_usd"]["padrao"])
        print(f"  {l}: {v:.2f} / teto {tl:.2f}" + ("  EXCEDE" if v > tl else ""))
        if v > tl: falhas.append(f"lote {l} excede teto")
    if total > disp: falhas.append("orçamento das tarefas excede o disponível (execução ainda parará por reserva; reduza --max)")
    if c["consumo_externo_usd"] is None: falhas.append("consumo_externo_usd não informado (bloqueia execução)")
    ok, m = autorizado()
    if not ok: falhas.append("AUTORIZADO: " + m)
    salvar_fila(ts)  # persiste estimativas/orçamentos recalculados; o hash do dry-run cobre exatamente estes valores
    gravar_json(F("dryrun.json"), {"hash": hash_fila(ts), "em": agora(), "total_orcamento": total, "pendencias": falhas})
    for f in falhas: print("PENDÊNCIA:", f)
    print("dry-run registrado (nenhuma chamada feita)."); return 2 if falhas else 0

def resumo():
    ts = fila(); print(dict(collections.Counter(t["estado"] for t in ts)), f"· gasto registrado US$ {gasto()['total']:.4f}")

def status():
    ts = fila(); resumo()
    for t in ts:
        if t["estado"] != "concluida": print(f"  {t['estado']:12}{t['id']:34}{t['tipo']:20}tent={t['tentativas']} dep={t['depende_de']}")

def relatorio():
    """Relatório financeiro: custo por questão produzida/validada/aprovada (pelas tarefas e estado dos lotes)."""
    ts = fila(); g = gasto(); linhas = ["# Relatório financeiro do pipeline (gerado por orquestrador.py relatorio)", "",
        f"Gerado em {agora()}. Modelo {MODELO}, effort {EFFORT}. Valores = `total_cost_usd` informado pelo Claude (não é fatura; confira o Console).", "",
        f"- Gasto registrado acumulado: **US$ {g['total']:.4f}** · no mês {mes()}: US$ {g['mes']:.4f}",
        f"- Tarefas por estado: {dict(collections.Counter(t['estado'] for t in ts))}",
        f"- Tarefas entregues pelo modo ASSINATURA (Max, sem custo de API; não entram no gasto acima): {sum(1 for t in ts if any(e.get('modo') == 'assinatura' and e.get('evento') == 'entregue' for e in t.get('execucoes', [])))}", "",
        "| Lote | custo US$ | autoria (linhas em tarefas concluídas) | eventos de validação (linhas das tarefas cega/revisão) | questões únicas com resolução cega | **publicáveis** | revisão especializada pendente | em andamento | rejeitadas | US$/publicável |", "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for l in sorted({t["lote"] for t in ts}):
        tl = [t for t in ts if t["lote"] == l]; custo = g["lote"].get(l, 0.0); okv = lambda t: t.get("validacao") and t["validacao"].get("ok")
        prod = sum(t["validacao"].get("linhas", 0) for t in tl if t["tipo"] in ("producao", "reparo") and okv(t))
        ev = sum(t["validacao"].get("linhas", 0) for t in tl if t["tipo"] in ("resolucao_cega", "revisao_pedagogica", "revisao_enade") and okv(t))
        st = _lote_state(l); c = collections.Counter(q["estado"] for q in st); un = len({q["id"] for q in st if q.get("resolucao")})
        andamento = sum(c[e] for e in ("rascunho", "aguardando_revisao", "em_revisao", "aprovada_validacao_automatizada"))
        d = lambda a, b: f"{a / b:.4f}" if b else "n/d"
        linhas.append(f"| {l} | {custo:.4f} | {prod} | {ev} | {un} | {c['publicavel']} | {c['revisao_especializada_pendente']} | {andamento} | {c['rejeitada']} | {d(custo, c['publicavel'])} |")
    linhas += ["", "Observações: **publicável** é o único critério de aprovação (igual a COBERTURA.md). `revisao_especializada_pendente` NÃO é aprovação (exige revisor humano). "
               "'Eventos de validação' contam linhas processadas por tarefas de validação (uma questão pode ter vários eventos); 'únicas' conta questões distintas. Autoria concluída ≠ validada. Reescritas não contam como novas.",
               "Estimativa vs. real por tarefa: `orq/fila.json` (estimativa_usd × consumo.custo_usd) — use para calibrar `fator_orcamento_tarefa`."]
    p = os.path.join(ROOT, "docs", "content", "RELATORIO_FINANCEIRO_PIPELINE.md")
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(linhas) + "\n"); print("gravado", p)

def liberar(id, retomar=False):
    ts = fila(); t = next((x for x in ts if x["id"] == id), None)
    if not t: raise SystemExit("tarefa inexistente")
    if t["estado"] == "concluida": raise SystemExit("tarefa concluída: não é reexecutada")
    if t["estado"] == "interrompida" and not retomar: raise SystemExit("tarefa interrompida: confira orq/uso.jsonl e use `retomar`")
    t["estado"] = "pendente"; t["checkpoint"] = {"em": agora(), "nota": "liberada manualmente"}; salvar_fila(ts); print("ok")

# ---------- semeadura ----------
def _lote_state(l):
    p = os.path.join(CONTENT, "batches", l, "estado", "questoes.jsonl")
    return [json.loads(x) for x in open(p, encoding="utf-8")] if os.path.exists(p) else []

def cadeia_validacao(lote, areas, pri, dep_prev=(), local_sem_export=False):
    """blind_export → resolução cega por área → ingest_resolution → revisão por área → ingest_review → relatório (agente ≠ autor)."""
    out = []; L = lote[-4:]
    be = nova_tarefa(f"{L}-blind", "blind_export", lote, qtd=0, depende_de=dep_prev, prioridade=pri); out.append(be)
    rs = []
    for a, n in areas.items():
        r = nova_tarefa(f"{L}-{a}-cega", "resolucao_cega", lote, materia=a, area=a, qtd=n, depende_de=[be["id"]], prioridade=pri, agente="valida-gabaritos",
                        objetivo=f"resolver cegamente {n} questões de {a}", entradas=[f"tool/content/batches/{lote}/resolucao/{a}_cego.jsonl"],
                        saidas=[f"tool/content/batches/{lote}/resolucao/{a}_{L}c_respostas.jsonl"]); rs.append(r); out.append(r)
    ir = nova_tarefa(f"{L}-ingres", "ingest_resolution", lote, depende_de=[r["id"] for r in rs], prioridade=pri); out.append(ir)
    rv = []
    for a, n in areas.items():
        r = nova_tarefa(f"{L}-{a}-rev", "revisao_pedagogica", lote, materia=a, area=a, qtd=n, depende_de=[ir["id"]], prioridade=pri,
                        objetivo=f"revisão independente de {a}", entradas=[f"tool/content/batches/{lote}/autoria/{a}.jsonl", f"tool/content/batches/{lote}/estado/questoes.jsonl"],
                        saidas=[f"tool/content/batches/{lote}/revisao/{a}_{L}r_revisao.jsonl"]); rv.append(r); out.append(r)
    irv = nova_tarefa(f"{L}-ingrev", "ingest_review", lote, depende_de=[r["id"] for r in rv], prioridade=pri); out.append(irv)
    out.append(nova_tarefa(f"{L}-rel", "relatorio", lote, depende_de=[irv["id"]], prioridade=pri))
    return out

def semear():
    ts = fila(); ex = {t["id"] for t in ts}; novas = []
    # P1 — lote-0002 (areas com aguardando_revisao; 8 rejeitadas no ingest viram reparo)
    s2 = _lote_state("lote-0002"); areas2 = collections.Counter(q["area"] for q in s2 if q["estado"] == "aguardando_revisao")
    norm = [a for a in ("dir_demais", "dir_privado_penal", "dir_publico", "contab_afo", "educ_redoficial", "gestao_lic") if a in areas2]
    fontes = []
    for a in norm:
        f = nova_tarefa(f"0002-{a}-fontes", "revisao_fontes", "lote-0002", materia=a, area=a, qtd=areas2[a], prioridade=1, objetivo=f"conferir referências de {a} em fonte oficial",
                        entradas=[f"tool/content/batches/lote-0002/autoria/{a}.jsonl"], saidas=[f"tool/content/batches/lote-0002/revisao_reforcada/{a}_fontes.jsonl"],
                        agente="auditor-legislacao"); fontes.append(f); novas.append(f)
    rej = collections.defaultdict(list)
    for q in s2:
        if q["estado"] == "rejeitada": rej[q["area"]].append(q["id"])
    reps = []
    for a, ids in rej.items():
        m = collections.Counter(q["materia"] for q in s2 if q["id"] in ids).most_common(1)[0][0]
        r = nova_tarefa(f"0002-{a}-reparo", "reparo", "lote-0002", materia=m, area=a, qtd=len(ids), prioridade=1, objetivo=f"reparar rejeitadas do ingest: {ids}",
                        entradas=[f"tool/content/batches/lote-0002/estado/questoes.jsonl (ids {ids})"], saidas=[f"tool/content/batches/lote-0002/autoria/{a}_reparo.jsonl"])
        if not agente_existe(r["agente"]): r["agente"] = "revisor-pedagogico"
        reps.append(r); novas.append(r)
    novas.append(nova_tarefa("0002-natureza_ex-distratores", "revisao_distratores", "lote-0002", materia="natureza_ex", area="natureza_ex", qtd=44, prioridade=1,
                             entradas=["tool/content/batches/lote-0002/autoria/natureza_ex.jsonl"], saidas=["tool/content/batches/lote-0002/revisao_reforcada/natureza_ex_distratores.jsonl"],
                             objetivo="alerta de viés: correta mais longa em 36%"))
    ing = nova_tarefa("0002-ingest", "ingest", "lote-0002", depende_de=[r["id"] for r in reps], prioridade=1); novas.append(ing)
    dd = nova_tarefa("0002-dedupe", "dedupe", "lote-0002", depende_de=[ing["id"]], prioridade=1); novas.append(dd)
    areas_c = dict(areas2); areas_c.update({f"{a}_reparo": len(ids) for a, ids in rej.items()})  # reparos entram no ingest como área própria
    cad = cadeia_validacao("lote-0002", areas_c, 1, [dd["id"]] + [f["id"] for f in fontes])
    novas += cad
    # P2 — lotes 0003 (49 Matemática aguardando) e 0004 (50 Matemática já exportadas p/ cega; sem respostas)
    a3 = collections.Counter(q["area"] for q in _lote_state("lote-0003") if q["estado"] == "aguardando_revisao")
    if a3: novas += cadeia_validacao("lote-0003", dict(a3), 2)
    a4 = collections.Counter(q["area"] for q in _lote_state("lote-0004") if q["estado"] == "em_revisao")
    if a4:
        L = "0004"; rs = []
        for a, n in a4.items():
            rs.append(nova_tarefa(f"{L}-{a}-cega", "resolucao_cega", "lote-0004", materia="matematica", area=a, qtd=n, prioridade=2, agente="valida-gabaritos",
                                  entradas=[f"tool/content/batches/lote-0004/resolucao/{a}_cego.jsonl"], saidas=[f"tool/content/batches/lote-0004/resolucao/{a}_{L}c_respostas.jsonl"]))
        ir = nova_tarefa(f"{L}-ingres", "ingest_resolution", "lote-0004", depende_de=[r["id"] for r in rs], prioridade=2)
        rv = [nova_tarefa(f"{L}-{a}-rev", "revisao_pedagogica", "lote-0004", materia="matematica", area=a, qtd=n, prioridade=2, depende_de=[ir["id"]],
                          entradas=[f"tool/content/batches/lote-0004/autoria/{a}.jsonl"], saidas=[f"tool/content/batches/lote-0004/revisao/{a}_{L}r_revisao.jsonl"]) for a, n in a4.items()]
        irv = nova_tarefa(f"{L}-ingrev", "ingest_review", "lote-0004", depende_de=[r["id"] for r in rv], prioridade=2)
        novas += rs + [ir] + rv + [irv]
    # lote-0001: teoria/redação sem revisão independente
    for nome in ("teoria", "redacao_propostas"):
        novas.append(nova_tarefa(f"0001-{nome}-rev", "revisao_pedagogica", "lote-0001", materia=None, area=nome, qtd=12, prioridade=2, agente="revisor-pedagogico",
                                 objetivo=f"revisão independente de {nome} (sem revisão até hoje)", entradas=[f"tool/content/batches/lote-0001/autoria/{nome}.jsonl"],
                                 saidas=[f"tool/content/batches/lote-0001/revisao_reforcada/{nome}_revisao.jsonl"]))
    # P2b — matérias sem nenhuma questão: 1 rodada de 40 em lote-0005 (produção); validação via cadeia do lote
    sys.path.insert(0, os.path.join(CONTENT, "pipeline")); import qc
    cnt = collections.Counter(q["materia"] for l in glob.glob(os.path.join(CONTENT, "batches", "*", "estado", "questoes.jsonl")) for q in map(json.loads, open(l, encoding="utf-8")) if q["estado"] != "rejeitada")
    vazias = sorted(m for m in qc.carregar_curriculo() if cnt[m] == 0)
    prod = [nova_tarefa(f"0005-{m}-prod", "producao", "lote-0005", materia=m, area=m, qtd=40, prioridade=3, objetivo=f"40 questões inéditas de {m} (matéria sem questões)",
                        saidas=[f"tool/content/batches/lote-0005/autoria/{m}.jsonl", f"tool/content/batches/lote-0005/autoria/{m}_teoria.jsonl"]) for m in vazias]
    novas += prod
    ing5 = nova_tarefa("0005-ingest", "ingest", "lote-0005", depende_de=[t["id"] for t in prod], prioridade=3)
    dd5 = nova_tarefa("0005-dedupe", "dedupe", "lote-0005", depende_de=[ing5["id"]], prioridade=3)
    novas += [ing5, dd5] + cadeia_validacao("lote-0005", {m: 40 for m in vazias}, 3, [dd5["id"]])
    add = [t for t in novas if t["id"] not in ex]
    salvar_fila(ts + add); print(f"semeadas {len(add)} tarefas ({len(ts)} já existentes preservadas)")

def expandir(lote, n_mat, qtd):
    ts = fila(); ex = {t["id"] for t in ts}
    sys.path.insert(0, os.path.join(CONTENT, "pipeline")); import qc
    inv = json.load(open(os.path.join(CONTENT, "state", "inventory.json"), encoding="utf-8"))["por_materia"]
    cnt = collections.Counter(q["materia"] for l in glob.glob(os.path.join(CONTENT, "batches", "*", "estado", "questoes.jsonl")) for q in map(json.loads, open(l, encoding="utf-8")) if q["estado"] != "rejeitada")
    for t in ts:
        if t["tipo"] == "producao" and t["estado"] != "concluida" and t["materia"]: cnt[t["materia"]] += t["qtd"]  # já planejado
    ordem = sorted(qc.carregar_curriculo(), key=lambda m: cnt[m] + inv.get(m, {}).get("questions", 0))[:n_mat]
    L = lote[-4:]
    prod = [nova_tarefa(f"{L}-{m}-prod", "producao", lote, materia=m, area=m, qtd=qtd, prioridade=4, saidas=[f"tool/content/batches/{lote}/autoria/{m}.jsonl"],
                        objetivo=f"{qtd} questões inéditas de {m} (menor cobertura)") for m in ordem]
    ing = nova_tarefa(f"{L}-ingest", "ingest", lote, depende_de=[t["id"] for t in prod], prioridade=4)
    dd = nova_tarefa(f"{L}-dedupe", "dedupe", lote, depende_de=[ing["id"]], prioridade=4)
    add = [t for t in prod + [ing, dd] + cadeia_validacao(lote, {m: qtd for m in ordem}, 4, [dd["id"]]) if t["id"] not in ex]
    salvar_fila(ts + add); print(f"{len(add)} tarefas para: {ordem}")

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["semear", "expandir", "dry-run", "executar", "status", "relatorio", "liberar", "retomar", "consolidar"]); ap.add_argument("id", nargs="?")
    ap.add_argument("--max", type=int); ap.add_argument("--concorrencia", type=int); ap.add_argument("--lote"); ap.add_argument("--materias", type=int, default=10); ap.add_argument("--qtd", type=int, default=40)
    a = ap.parse_args(argv)
    if a.cmd == "semear": semear()
    elif a.cmd == "expandir": expandir(a.lote, a.materias, a.qtd)
    elif a.cmd == "dry-run": return dry_run(a.max)
    elif a.cmd == "executar": executar(a.max, a.concorrencia, a.lote)
    elif a.cmd == "consolidar": consolidar()
    elif a.cmd == "status": status()
    elif a.cmd == "relatorio": relatorio()
    else: liberar(a.id, a.cmd == "retomar")
    return 0

if __name__ == "__main__": sys.exit(main())
