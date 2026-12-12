#!/usr/bin/env python3
"""Gera fixtures/ (validas, invalidas, catalogo/existentes de teste) e exemplos/ (EXEMPLO_SINTETICO) de forma deterministica.
Conteudo de brinquedo: nenhum dado educacional real. Rode de novo para regenerar: python gerar_fixtures.py"""
import copy
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
FX = os.path.join(HERE, "fixtures")
M, M2, A, P = "9751f8f3-54ba-466d-9ff2-1369e393ee4f", "22222222-2222-4222-8222-222222222222", "cc048e8a-5969-7d36-8589-df0fca226532", "1835c88c-3f57-4bda-9c68-a4177a82beb8"
FAKE = "99999999-9999-4999-8999-999999999999"
FC1 = "FC-matematica-9751f8f3-0001"


def corpo(t, extra=""):
    """Corpo sintetico: 5 secoes, 3 formulas; tokens unicos por prefixo t (nada de texto educacional real)."""
    p = " ".join(f"{t}x{i}" for i in range(40))
    return (f"## Ideia central\n\nTópico de teste {t}. {p}\n\n## Explicação\n\nSeja $a_{{{t}}}=1$ e $b=2$. {p}\n\n$$a+b=3$$\n\n"
            f"## Exemplo resolvido\n\nSomando, $a+b=3$. {p}\n\n## Erros comuns\n\n- Erro de teste {t}.\n\n## Em resumo\n\n- Resumo de teste {t}.{extra}")


def ficha(sid, slug, subj, node, t, **kw):
    d = {"record_type": "ficha", "source_id": sid, "slug": slug, "subject": subj, "kind": "ficha", "level": "intermediario", "title": f"Tópico de teste {t}",
         "body_md": corpo(t), "locale": "pt-BR", "categories": ["enem"],
         "references": [{"source": "Fonte de teste", "citation": "Capítulo 1, página 10", "url": "https://example.org/teste", "type": "site_oficial", "verified": "nao_verificada"}],
         "reference_date": "2026-12-01", "read_minutes": 3, "catalog_node_id": node, "topic_key": f"{subj}.teste", "version": 1,
         "review_state": "rascunho", "requires_human_review": True, "published": False}
    d.update(kw)
    return d


def trad_ficha(sid, loc, t, ver=1):
    return {"record_type": "traducao", "target_type": "ficha", "target_id": sid, "locale": loc, "source_version": ver,
            "title": f"Test topic {t} ({loc})", "body_md": corpo(f"{t}{loc}")}


def step(pos, kind, **kw):
    d = {"position": pos, "kind": kind, "title": f"Etapa de teste {pos}", "objective": f"Objetivo de teste {pos}", "node_ids": [M], "sheet_source_ids": [],
         "practice_target": 5, "est_minutes": 10, "prerequisite_positions": [], "config": {}}
    d.update(kw)
    return d


def trilha(slug="trilha-de-teste", **kw):
    d = {"record_type": "trilha", "slug": slug, "title": "Trilha de teste", "description": "Descrição de teste da trilha.", "objectives": ["Objetivo A de teste", "Objetivo B de teste"],
         "subjects": ["matematica"], "category": "enem", "est_minutes": 60, "status": "rascunho", "published": False, "version": 1, "requires_human_review": True,
         "steps": [step(1, "mixed", sheet_source_ids=["N7-matematica-0001"]), step(2, "practice", prerequisite_positions=[1], config={"only_practice": True}),
                   step(3, "review", config={"review_of_positions": [1, 2]}), step(4, "assessment", config={"positions": [1, 2], "question_count": 10, "pass_pct": 70})]}
    d.update(kw)
    return d


def flash(fid=FC1, node=M, **kw):
    d = {"record_type": "flashcard", "id": fid, "catalog_node_id": node, "subject": "matematica", "kind": "pergunta_resposta",
         "front_md": "Quanto vale $2+2$ neste teste?", "back_md": "Vale $4$ (flashcard de teste).", "level": "fundamental", "categories": ["enem"],
         "tags": ["teste"], "source_sheet_id": "N7-matematica-0001", "references": [], "review_state": "rascunho", "requires_human_review": True, "published": False,
         "version": 1, "translations": {"en": {"front_md": "How much is $2+2$ in this test?", "back_md": "It is $4$ (test flashcard)."},
                                        "es": {"front_md": "¿Cuánto vale $2+2$ en esta prueba?", "back_md": "Vale $4$ (tarjeta de prueba)."}}}
    d.update(kw)
    return d


def lote(records, ver="1.1.0", bid="LOTE-TESTE-01"):
    return {"contract_version": ver, "batch_id": bid, "frente": "teste", "produced_by": "teste", "produced_at": "2026-12-11T10:00:00Z", "records": records}


def base():
    f1, f2 = ficha("N7-matematica-0001", "topico-de-teste-f1", "matematica", M, "f1"), ficha("N7-adm_geral-0001", "topico-de-teste-f2", "adm_geral", A, "f2")
    ts = [trad_ficha("N7-matematica-0001", "en", "f1"), trad_ficha("N7-matematica-0001", "es", "f1")]
    tr = trilha()
    tt = [{"record_type": "traducao", "target_type": "trilha", "target_id": "trilha-de-teste", "locale": lo, "source_version": 1, "title": f"Test track {lo}",
           "description": f"Test description {lo}", "objectives": ["Objective A", "Objective B"]} for lo in ("en", "es")]
    te = [{"record_type": "traducao", "target_type": "etapa", "target_id": "trilha-de-teste#1", "locale": lo, "source_version": 1, "title": f"Test step {lo}",
           "objective": f"Test objective {lo}"} for lo in ("en", "es")]
    return lote([f1, f2, *ts, tr, *tt, *te, flash()])


OLD_BODY = corpo("old1")
OLD = {"source_id": "OLD1-matematica-0001", "slug": "ficha-antiga-teste", "subject": "matematica", "title": "Tópico de teste old1", "body_md": OLD_BODY, "catalog_node_id": M}


def rec(b, tipo, i=0):
    return [r for r in b["records"] if r["record_type"] == tipo][i]


def trad(b, tid, loc):
    return next(r for r in b["records"] if r["record_type"] == "traducao" and r["target_id"] == tid and r["locale"] == loc)


def trocar(s, a, b):
    assert a in s, a
    return s.replace(a, b, 1)


def muda_ficha(campo, valor, i=1):  # i=1: F2 (adm_geral, sem traducoes)
    def f(b):
        rec(b, "ficha", i)[campo] = valor
    return f


def corpo_f2(extra=None, sub=None):
    def f(b):
        r = rec(b, "ficha", 1)
        r["body_md"] = trocar(r["body_md"], *sub) if sub else r["body_md"] + extra
    return f


def novo_f3(**kw):
    def f(b):
        d = ficha("N7-matematica-0003", "topico-de-teste-f3", "matematica", M2, "f3")
        d.update(kw)
        b["records"].append(d)
    return f


def del_campo(tipo, campo, i=0):
    def f(b):
        del rec(b, tipo, i)[campo]
    return f


def set_step(i, **kw):
    def f(b):
        rec(b, "trilha")["steps"][i].update(kw)
    return f


def set_flash(**kw):
    def f(b):
        rec(b, "flashcard").update(kw)
    return f


def bi(b, **kw):
    b.update(kw)


# codigo, descricao, mutacao(b) -> b, extras permitidos (codigos que tambem aparecem), opcoes
def muts():
    L = []
    add = lambda cod, desc, fn, tb=(), **o: L.append((cod, desc, fn, list(tb), o))  # noqa: E731
    add("CONTRATO_VERSAO_INCOMPATIVEL", "major2", lambda b: bi(b, contract_version="2.0.0"))
    add("CONTRATO_VERSAO_INCOMPATIVEL", "minor9", lambda b: bi(b, contract_version="1.9.0"))
    add("LOTE_VAZIO", "sem_registros", lambda b: bi(b, records=[]))
    add("TIPO_REGISTRO_DESCONHECIDO", "banana", lambda b: b["records"].append({"record_type": "banana"}))
    add("REGISTRO_NAO_OBJETO", "string", lambda b: b["records"].append("texto"))
    add("CAMPO_OBRIGATORIO_AUSENTE", "level", del_campo("ficha", "level"))
    add("TIPO_INVALIDO", "read_minutes_string", muda_ficha("read_minutes", "5"))
    add("VALOR_FORA_DO_ENUM", "kind", muda_ficha("kind", "xx"))
    add("FORMATO_INVALIDO", "topic_key", muda_ficha("topic_key", "Tópico Ruim"))
    add("LIMITE_VIOLADO", "read_minutes_zero", muda_ficha("read_minutes", 0))
    add("CAMPO_DESCONHECIDO", "extra", muda_ficha("foo", 1))
    add("ITEM_DUPLICADO", "categorias", muda_ficha("categories", ["enem", "enem"]))
    add("ID_FORMATO_INVALIDO", "source_id", muda_ficha("source_id", "abc"))
    add("SLUG_FORMATO_INVALIDO", "slug", muda_ficha("slug", "Slug Ruim"))
    add("DATA_FORMATO_INVALIDO", "reference_date", muda_ficha("reference_date", "10/12/2026"))
    add("NO_INEXISTENTE", "ficha", muda_ficha("catalog_node_id", FAKE))
    add("MATERIA_INCORRETA", "ficha", muda_ficha("subject", "matematica"))
    add("ID_DUPLICADO_LOTE", "ficha", lambda b: b["records"].append(ficha("N7-matematica-0001", "outro-slug-de-teste", "matematica", M2, "dup")))
    add("SLUG_DUPLICADO_LOTE", "ficha", lambda b: b["records"].append(ficha("N7-matematica-0004", "topico-de-teste-f1", "matematica", M2, "dup4")))
    add("CONTEUDO_DUPLICADO_LOTE", "ficha", lambda b: b["records"].append(ficha("N7-matematica-0005", "outro-slug-5", "matematica", M2, "f1", title="Outro título de teste")), [])
    add("CONTEUDO_SIMILAR_LOTE", "ficha", lambda b: b["records"].append(ficha("N7-matematica-0006", "outro-slug-6", "matematica", M2, "f1",
        body_md=trocar(corpo("f1"), "f1x3", "palavramudada"))))
    add("ID_DUPLICADO_EXISTENTE", "ficha", novo_f3(source_id="OLD1-matematica-0001"))
    add("SLUG_DUPLICADO_EXISTENTE", "ficha", novo_f3(slug="ficha-antiga-teste"))
    add("CONTEUDO_DUPLICADO_EXISTENTE", "ficha", novo_f3(body_md=OLD_BODY))
    add("CONTEUDO_SIMILAR_EXISTENTE", "ficha", novo_f3(body_md=trocar(OLD_BODY, "old1x3", "palavramudada")))
    add("ID_DUPLICADO_EXISTENTE", "trilha", lambda b: bi(rec(b, "trilha"), slug="trilha-antiga-teste"), ["TRAD_FONTE_INEXISTENTE"])
    add("TRAD_FONTE_INEXISTENTE", "ficha", lambda b: trad(b, "N7-matematica-0001", "en").update(target_id="N7-matematica-0099"))
    add("TRAD_INCOMPLETA", "body_vazio", lambda b: trad(b, "N7-matematica-0001", "en").update(body_md=""))
    add("TRAD_FORMULAS_DIFERENTES", "ficha", lambda b: trad(b, "N7-matematica-0001", "en").update(body_md=trocar(trad(b, "N7-matematica-0001", "en")["body_md"], "$$a+b=3$$", "a+b=3")))
    add("TRAD_BLOCOS_CODIGO_DIFERENTES", "ficha", lambda b: trad(b, "N7-matematica-0001", "es").update(body_md=trad(b, "N7-matematica-0001", "es")["body_md"] + "\n\n```\nx = 1\n```"))
    add("TRAD_CABECALHOS_DIFERENTES", "ficha", lambda b: trad(b, "N7-matematica-0001", "es").update(body_md=trocar(trad(b, "N7-matematica-0001", "es")["body_md"], "## Erros comuns", "Erros comuns")))
    add("TRAD_VERSAO_DESATUALIZADA", "ficha", lambda b: trad(b, "N7-matematica-0001", "en").update(source_version=2))
    add("TRAD_LOCALE_FALTANTE", "so_en", lambda b: b["records"].remove(trad(b, "N7-matematica-0001", "es")))
    add("ID_DUPLICADO_LOTE", "traducao", lambda b: b["records"].append(copy.deepcopy(trad(b, "N7-matematica-0001", "en"))))
    add("TRAD_FONTE_FORA_DO_LOTE", "existente", lambda b: b["records"].extend([trad_ficha("OLD1-matematica-0001", "en", "old1"), trad_ficha("OLD1-matematica-0001", "es", "old1")]))
    add("TRAD_FONTE_INEXISTENTE", "etapa", lambda b: trad(b, "trilha-de-teste#1", "en").update(target_id="trilha-de-teste#9"))
    add("TRAD_INCOMPLETA", "trilha_objetivos", lambda b: trad(b, "trilha-de-teste", "en").update(objectives=["So um"]))
    add("TRAD_INCOMPLETA", "flashcard_embutida", lambda b: rec(b, "flashcard")["translations"]["en"].update(back_md=""))
    add("TRAD_FORMULAS_DIFERENTES", "flashcard_embutida", lambda b: rec(b, "flashcard")["translations"]["en"].update(front_md="How much is 2+2 in this test?"))
    add("REF_AUSENTE", "vazia", muda_ficha("references", []))
    add("REF_AUSENTE", "sem_campo", del_campo("ficha", "references", 1))
    add("REF_URL_AUSENTE", "legislacao", muda_ficha("references", [{"source": "Lei de teste", "citation": "art. 1", "type": "legislacao"}]))
    add("REF_URL_NAO_HTTPS", "http", muda_ficha("references", [{"source": "Fonte", "citation": "cap. 1", "url": "http://example.org/x"}]))
    add("PLACEHOLDER", "todo", corpo_f2("\n\nTODO: completar."))
    add("NOTA_INTERNA", "conferir", corpo_f2("\n\nconferir antes de publicar."))
    add("ID_INTERNO_NO_TEXTO", "L5", corpo_f2("\n\nVeja L5-0005-abc para detalhes."))
    add("ARQUIVO_TRABALHO_NO_TEXTO", "jsonl", corpo_f2("\n\nVeja lote-0002.jsonl para detalhes."))
    add("MARCADOR_IA", "claro", corpo_f2("\n\nClaro! Aqui está o texto."))
    add("META_TEXTO_PROCESSO", "rascunho", corpo_f2("\n\nRascunho desta ficha para revisão."))
    add("MD_CERCA_NAO_FECHADA", "cerca", corpo_f2("\n\n```py\nx = 1"))
    add("MD_TABELA_COLUNAS", "tabela", corpo_f2("\n\n| a | b |\n|---|---|\n| 1 | 2 | 3 |"))
    add("MD_TITULO_FORA_PADRAO", "h1", corpo_f2("\n\n# Título grande"))
    add("MD_HTML_CRU", "div", corpo_f2("\n\n<div>texto</div>"))
    add("MD_LINK_NAO_HTTPS", "http", corpo_f2("\n\nVeja [site](http://example.org)."))
    add("MD_IMAGEM_NAO_HTTPS", "http", corpo_f2("\n\n![img](http://example.org/a.png)"))
    add("LATEX_DELIMITADOR_DESBALANCEADO", "um_cifrao", corpo_f2("\n\nSeja $x+1 aberto."))
    add("LATEX_CHAVES_DESBALANCEADAS", "chaves", corpo_f2("\n\nSeja $\\frac{1}{2$ ok."))
    add("LATEX_ENV_NAO_FECHADO", "begin", corpo_f2("\n\n$$\\begin{matrix} a$$"))
    add("LATEX_COMANDO_PROIBIDO", "input", corpo_f2("\n\nSeja $\\input{x}$ ok."))
    add("LATEX_ESPACO_DELIMITADOR", "dinheiro", corpo_f2("\n\nCusta $ 5 e depois $ 6 ok."))
    add("FORMATACAO_ESPACOS", "fim_de_linha", corpo_f2("\n\nlinha com espaços   \nfim."))
    add("CARACTER_CONTROLE", "bell", corpo_f2("\n\ntexto\u0007 com controle."))
    add("MOJIBAKE", "acentos", corpo_f2("\n\nAÃ©rea de teste."))
    add("ESTADO_PROIBIDO", "aprovada", muda_ficha("review_state", "aprovada"))
    add("ESTADO_PROIBIDO", "humana_pendente", muda_ficha("review_state", "revisao_humana_pendente"))
    add("ESTADO_PROIBIDO", "published", muda_ficha("published", True))
    add("ESTADO_PROIBIDO", "reviewed_by_human", muda_ficha("reviewed_by_human", True))
    add("ESTADO_PROIBIDO", "trilha_status", lambda b: rec(b, "trilha").update(status="publicada"))
    add("ESTADO_INCOMPATIVEL", "expires_sem_revisao", lambda b: rec(b, "ficha", 1).update(expires_at="2027-01-01", requires_human_review=False))
    add("EXTENSAO_REQUER_1_1", "kind_flashcards", lambda b: (bi(b, contract_version="1.0.0"), rec(b, "trilha")["steps"][1].update(kind="flashcards")))
    add("TRILHA_SEM_ETAPAS", "vazia", lambda b: rec(b, "trilha").update(steps=[]), ["TRAD_FONTE_INEXISTENTE"])
    add("ETAPA_POSICAO_DUPLICADA", "dup", lambda b: rec(b, "trilha")["steps"][3].update(position=3, config={"positions": [1, 2]}), ["TRAD_FONTE_INEXISTENTE"])
    add("ETAPA_POSICAO_NAO_CONTIGUA", "salto", set_step(3, position=5))
    add("PREREQ_INEXISTENTE", "nove", set_step(1, prerequisite_positions=[9]))
    add("PREREQ_FUTURO", "tres", set_step(1, prerequisite_positions=[3]))
    add("PREREQ_CICLO", "ciclo", lambda b: (rec(b, "trilha")["steps"][1].update(prerequisite_positions=[3]), rec(b, "trilha")["steps"][2].update(prerequisite_positions=[2])), ["PREREQ_FUTURO"])
    add("ETAPA_KIND_INVALIDO", "foo", set_step(1, kind="foo"))
    add("ETAPA_MIXED_SEM_NO", "sem_no", set_step(0, node_ids=[]))
    add("ETAPA_FICHA_INEXISTENTE", "x", set_step(0, sheet_source_ids=["N7-nada-0001"]))
    add("ETAPA_FLASHCARD_INEXISTENTE", "x", set_step(1, flashcard_ids=["FC-matematica-9751f8f3-0099"]))
    add("NO_INEXISTENTE", "etapa", set_step(0, node_ids=[FAKE]), ["FICHA_FORA_DOS_NOS_DA_ETAPA"])
    add("NO_INEXISTENTE", "flashcard", set_flash(catalog_node_id=FAKE))
    add("PRACTICE_TARGET_INVALIDO", "negativo", set_step(1, practice_target=-1))
    add("EST_MINUTOS_INVALIDO", "negativo", set_step(1, est_minutes=-5))
    add("CONFIG_POSICAO_INVALIDA", "review", set_step(2, config={"review_of_positions": [7]}))
    add("ETAPA_MIXED_SEM_FICHA", "aviso", set_step(0, sheet_source_ids=[]))
    add("FICHA_FORA_DOS_NOS_DA_ETAPA", "aviso", set_step(0, node_ids=[M2]))
    add("FLASHCARD_ID_DIVERGENTE", "node8", set_flash(id="FC-matematica-aaaaaaaa-0001"))
    add("FLASHCARD_FICHA_INEXISTENTE", "x", set_flash(source_sheet_id="N7-nada-0001"))
    add("FLASHCARD_FICHA_NO_DIVERGENTE", "aviso", set_flash(id="FC-matematica-22222222-0001", catalog_node_id=M2))
    add("MATERIA_INCORRETA", "flashcard", set_flash(subject="adm_geral", id="FC-adm_geral-9751f8f3-0001"))
    add("CONTEUDO_DUPLICADO_LOTE", "flashcard", lambda b: b["records"].append(flash("FC-matematica-9751f8f3-0002", translations={})))
    add("CONTEUDO_SIMILAR_LOTE", "flashcard_frente", lambda b: b["records"].append(flash("FC-matematica-9751f8f3-0003", back_md="Outro verso de teste.", translations={})))
    add("ID_DUPLICADO_EXISTENTE", "flashcard", set_flash(id="FC-matematica-9751f8f3-0777"))
    add("EXEMPLO_SINTETICO", "token", lambda b: rec(b, "ficha", 1).update(title="EXEMPLO_SINTETICO Tópico de teste"))
    return L


def w(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(obj if isinstance(obj, str) else json.dumps(obj, ensure_ascii=False, indent=1) + "\n")


def main():
    w(os.path.join(FX, "catalogo_teste.json"), {"nodes": [
        {"id": P, "subject": "matematica", "parent_id": None, "title": "Nó pai de teste"},
        {"id": M, "subject": "matematica", "parent_id": P, "title": "Nó de teste M"},
        {"id": M2, "subject": "matematica", "parent_id": P, "title": "Nó de teste M2"},
        {"id": A, "subject": "adm_geral", "parent_id": None, "title": "Nó de teste A"}]})
    w(os.path.join(FX, "existentes_fichas_teste.json"), [OLD])
    w(os.path.join(FX, "existentes_trilhas_teste.json"), {"tracks": [{"slug": "trilha-antiga-teste", "objectives": ["a", "b"], "steps": [{"position": 1}], "version": 1}]})
    w(os.path.join(FX, "existentes_flashcards_teste.json"), {"flashcards": [{"id": "FC-matematica-9751f8f3-0777", "version": 1}]})
    b = base()
    w(os.path.join(FX, "validas", "lote_completo.json"), b)
    jl = [dict((k, v) for k, v in b.items() if k != "records")] + b["records"]
    w(os.path.join(FX, "validas", "lote_completo.jsonl"), "\n".join(json.dumps(x, ensure_ascii=False) for x in jl) + "\n")
    b10 = copy.deepcopy(b)
    b10["contract_version"], b10["batch_id"] = "1.0.0", "LOTE-TESTE-10"
    b10["records"] = [r for r in b10["records"] if r["record_type"] == "ficha" or (r["record_type"] == "traducao" and r["target_type"] == "ficha")]
    w(os.path.join(FX, "validas", "lote_v1_0_fichas.json"), b10)
    esp = {}
    for cod, desc, fn, tb, o in muts():
        bb = copy.deepcopy(b)
        fn(bb)
        nome = f"{cod}__{desc}.json"
        w(os.path.join(FX, "invalidas", nome), bb)
        esp[nome] = {"codigo": cod, "tambem": tb}
    brutos = {"JSON_INVALIDO__virgula.json": "{ \"contract_version\": ", "JSONL_INVALIDO__linha2.jsonl": json.dumps(jl[0]) + "\n{nao eh json}\n",
              "ENVELOPE_INVALIDO__lista.json": "[]\n", "ENVELOPE_INVALIDO__jsonl_sem_cabecalho.jsonl": json.dumps(jl[1], ensure_ascii=False) + "\n"}
    for n, t in brutos.items():
        w(os.path.join(FX, "invalidas", n), t)
        esp[n] = {"codigo": n.split("__")[0], "tambem": []}
    with open(os.path.join(FX, "invalidas", "ENCODING_INVALIDO__latin1.json"), "wb") as f:
        f.write('{"contract_version": "1.1.0", "x": "çã"}'.encode("latin-1"))
    esp["ENCODING_INVALIDO__latin1.json"] = {"codigo": "ENCODING_INVALIDO", "tambem": []}
    w(os.path.join(FX, "invalidas", "_esperado.json"), dict(sorted(esp.items())))

    # exemplos (sinteticos; recusados sem --permitir-exemplos)
    ex_f = ficha("EXEMPLO-matematica-0001", "exemplo-sintetico-topico", "matematica", M, "exemplo", title="EXEMPLO_SINTETICO Tópico de teste")
    ex_env = lambda recs, n: {**lote(recs, bid=f"EXEMPLO-{n}"), "frente": "EXEMPLO_SINTETICO"}  # noqa: E731
    w(os.path.join(HERE, "exemplos", "exemplo_ficha.json"), ex_env([ex_f], "ficha"))
    w(os.path.join(HERE, "exemplos", "exemplo_traducao.json"), ex_env([ex_f, trad_ficha("EXEMPLO-matematica-0001", "en", "exemplo"), trad_ficha("EXEMPLO-matematica-0001", "es", "exemplo")], "traducao"))
    ex_t = trilha("exemplo-sintetico-trilha", title="EXEMPLO_SINTETICO Trilha de teste")
    ex_t["steps"][0]["sheet_source_ids"] = ["EXEMPLO-matematica-0001"]
    w(os.path.join(HERE, "exemplos", "exemplo_trilha.json"), ex_env([ex_f, ex_t], "trilha"))
    ex_c = flash("FC-matematica-9751f8f3-0001", source_sheet_id="EXEMPLO-matematica-0001", front_md="EXEMPLO_SINTETICO: quanto vale $2+2$?")
    ex_c["translations"]["en"]["front_md"] = "EXEMPLO_SINTETICO: how much is $2+2$?"
    ex_c["translations"]["es"]["front_md"] = "EXEMPLO_SINTETICO: ¿cuánto vale $2+2$?"
    w(os.path.join(HERE, "exemplos", "exemplo_flashcard.json"), ex_env([ex_f, ex_c], "flashcard"))
    w(os.path.join(HERE, "exemplos", "exemplo_referencia.fragmento"), {"source": "EXEMPLO_SINTETICO Fonte de teste", "citation": "Capítulo 1, página 10", "url": "https://example.org/teste",
                                                                  "type": "site_oficial", "verified": "nao_verificada"})
    jl = [dict((k, v) for k, v in ex_env([], "lote").items() if k != "records"), ex_f, ex_t, ex_c]
    w(os.path.join(HERE, "exemplos", "exemplo_lote.jsonl"), "\n".join(json.dumps(x, ensure_ascii=False) for x in jl) + "\n")


if __name__ == "__main__":
    main()
