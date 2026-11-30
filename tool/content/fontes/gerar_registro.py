#!/usr/bin/env python3
"""Gera registro.json (fonte única dos documentos oficiais do cache) e exigencias.json (preflight por matéria). Edite AQUI e rode de novo.
forca: lei_vigente | tratado_em_vigor | projeto_artigos (NÃO vinculante) | manual_oficial | referencia_academica | doutrina | costume (não é documento).
Rode `python fontes.py coletar` depois; `python gerar_registro.py evidencias` preenche a evidência de vigência a partir do texto coletado."""
import json, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); P = "https://www.planalto.gov.br/ccivil_03/"
HOJE = "2026-11-29"


def L(i, titulo, url, forca="lei_vigente", tipo="lei", tipo_doc="lei", versao="texto compilado Planalto", **k):
    return dict(id=i, titulo=titulo, url=url if url.startswith("http") else P + url, forca=forca, tipo=tipo, tipo_doc=tipo_doc, versao=versao, data_ref=HOJE, **k)


DOCS = [
    L("cf88", "Constituição Federal de 1988", "constituicao/constituicao.htm", tipo="constituicao"),
    L("cp", "Código Penal (DL 2.848/1940)", "decreto-lei/del2848compilado.htm"),
    L("cpp", "Código de Processo Penal (DL 3.689/1941)", "decreto-lei/del3689.htm"),
    L("cc", "Código Civil (Lei 10.406/2002)", "leis/2002/l10406compilada.htm"),
    L("cpc", "Código de Processo Civil (Lei 13.105/2015)", "_ato2015-2018/2015/lei/l13105.htm"),
    L("ctn", "Código Tributário Nacional (Lei 5.172/1966)", "leis/l5172compilado.htm"),
    L("clt", "CLT (DL 5.452/1943)", "decreto-lei/del5452.htm"),
    L("codigo_eleitoral", "Código Eleitoral (Lei 4.737/1965)", "leis/l4737compilado.htm"),
    L("lei9504", "Lei das Eleições (Lei 9.504/1997)", "leis/l9504.htm"),
    L("lei6938", "Política Nacional do Meio Ambiente (Lei 6.938/1981)", "leis/l6938.htm"),
    L("lei9605", "Crimes Ambientais (Lei 9.605/1998)", "leis/l9605.htm"),
    L("lei8112", "Estatuto dos Servidores (Lei 8.112/1990)", "leis/l8112cons.htm"),
    L("lei9784", "Processo Administrativo Federal (Lei 9.784/1999)", "leis/l9784.htm"),
    L("lei8429", "Improbidade Administrativa (Lei 8.429/1992)", "leis/l8429.htm"),
    L("lei14133", "Nova Lei de Licitações (Lei 14.133/2021)", "_ato2019-2022/2021/lei/l14133.htm"),
    L("cdc", "Código de Defesa do Consumidor (Lei 8.078/1990)", "leis/l8078compilado.htm"),
    L("lei8213", "Benefícios da Previdência (Lei 8.213/1991)", "leis/l8213compilado.htm"),
    L("lei8212", "Custeio da Seguridade (Lei 8.212/1991)", "leis/l8212cons.htm"),
    L("ldb", "LDB (Lei 9.394/1996)", "leis/l9394.htm"),
    L("pne", "Plano Nacional de Educação (Lei 13.005/2014)", "_ato2011-2014/2014/lei/l13005.htm"),
    L("lbi", "Estatuto da Pessoa com Deficiência (Lei 13.146/2015)", "_ato2015-2018/2015/lei/l13146.htm"),
    L("eca", "ECA (Lei 8.069/1990)", "leis/l8069.htm"),
    L("lei8080", "Lei Orgânica da Saúde (Lei 8.080/1990)", "leis/l8080.htm"),
    L("lei8142", "Participação na saúde (Lei 8.142/1990)", "leis/l8142.htm"),
    L("lei8159", "Política Nacional de Arquivos (Lei 8.159/1991)", "leis/l8159.htm"),
    L("lai", "Lei de Acesso à Informação (Lei 12.527/2011)", "_ato2011-2014/2011/lei/l12527.htm"),
    L("lei12846", "Lei Anticorrupção (Lei 12.846/2013)", "_ato2011-2014/2013/lei/l12846.htm"),
    L("lgpd", "LGPD (Lei 13.709/2018)", "_ato2015-2018/2018/lei/l13709.htm"),
    L("lei4595", "Sistema Financeiro Nacional (Lei 4.595/1964)", "leis/l4595.htm"),
    L("lei9613", "Lavagem de dinheiro (Lei 9.613/1998)", "leis/l9613.htm"),
    L("lei6404", "Sociedades por Ações (Lei 6.404/1976)", "leis/l6404consol.htm"),
    L("lei11101", "Recuperação e Falência (Lei 11.101/2005)", "_ato2004-2006/2005/lei/l11101.htm"),
    L("lei4320", "Normas de Direito Financeiro (Lei 4.320/1964)", "leis/l4320.htm"),
    L("lrf", "Lei de Responsabilidade Fiscal (LC 101/2000)", "leis/lcp/lcp101.htm"),
    L("lei10180", "Sistemas de Planejamento, Orçamento e Controle (Lei 10.180/2001)", "leis/leis_2001/l10180.htm"),
    L("cpm", "Código Penal Militar (DL 1.001/1969)", "decreto-lei/del1001.htm"),
    L("cppm", "Código de Processo Penal Militar (DL 1.002/1969)", "decreto-lei/del1002.htm"),
    L("estatuto_militares", "Estatuto dos Militares (Lei 6.880/1980)", "leis/l6880.htm"),
    L("decreto12002", "Elaboração de atos normativos (Decreto 12.002/2024, revogou o Decreto 9.191/2017)", "_ato2023-2026/2024/decreto/d12002.htm", tipo="decreto"),
    L("etica_d1171", "Código de Ética do Servidor Público Federal (Decreto 1.171/1994)", "decreto/d1171.htm", tipo="decreto"),
    L("etica_d6029", "Sistema de Gestão da Ética do Poder Executivo Federal (Decreto 6.029/2007)", "_ato2007-2010/2007/decreto/d6029.htm", tipo="decreto"),
    # Direito Internacional Público: diferenciar tratado em vigor x projeto de artigos x costume x doutrina
    L("viena_tratados", "Convenção de Viena sobre o Direito dos Tratados (Decreto 7.030/2009)", "_ato2007-2010/2009/decreto/d7030.htm", forca="tratado_em_vigor", tipo="tratado",
      obs="Promulgada pelo Decreto 7.030/2009 com reservas aos arts. 25 e 66; vincula o Brasil como tratado."),
    L("viena_diplomaticas", "Convenção de Viena sobre Relações Diplomáticas (Decreto 56.435/1965)", "decreto/Antigos/D56435.htm", forca="tratado_em_vigor", tipo="tratado"),
    L("viena_consulares", "Convenção de Viena sobre Relações Consulares (Decreto 61.078/1967)", "decreto/d61078.htm", forca="tratado_em_vigor", tipo="tratado"),
    L("carta_onu_cij", "Carta das Nações Unidas e Estatuto da Corte Internacional de Justiça (Decreto 19.841/1945)", "decreto/1930-1949/d19841.htm", forca="tratado_em_vigor", tipo="tratado"),
    L("rsiwa_cdi", "Artigos da CDI sobre Responsabilidade dos Estados por Atos Internacionalmente Ilícitos (2001), texto", "https://legal.un.org/ilc/texts/instruments/english/draft_articles/9_6_2001.pdf",
      forca="projeto_artigos", tipo="projeto_artigos", tipo_doc="manual", versao="Yearbook ILC 2001 vol. II(2); Res. AG/ONU 56/83", obs="NÃO é tratado: projeto de artigos da CDI, anexado por resolução da AG; vários artigos refletem costume (CIJ cita-os), mas sem força de tratado."),
    L("rsiwa_cdi_pagina", "Procedural History/Audiovisual Library — Responsibility of States (página de apoio)", "https://legal.un.org/avl/ha/rsiwa/rsiwa.html", forca="referencia_academica", tipo="apoio",
      tipo_doc="manual", versao="página da Audiovisual Library of International Law", obs="Página de apoio (história e referências); não substitui o texto dos artigos."),
    L("redacao_manual_cidades", "Manual de Redação da Presidência da República (cópia hospedada pelo Ministério das Cidades)", "https://www.gov.br/cidades/pt-br/midia/documentos/pdf/manualderedacao.pdf",
      forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="3ª ed. rev., atual. e ampl. (2018, conforme o PDF — conferir capa)"),
    L("redacao_manual_planalto", "Manual de Redação da Presidência da República — Centro de Estudos (página)", "https://www4.planalto.gov.br/centrodeestudos/pages/assuntos/manual-de-redacao-da-presidencia-da-republica.html",
      forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="página de apresentação"),
    L("funag_revisao", "Manual de revisão de textos da FUNAG (wiki)", "https://funag.gov.br/manual/index.php?title=Manual_de_revis%C3%A3o_de_textos_da_FUNAG", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="wiki FUNAG"),
    L("mcasp_sintese_11", "Síntese de Alterações do MCASP 11ª Edição (Tesouro Nacional)", "https://thot-arquivos.tesouro.gov.br/publicacao-anexo/24160", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="MCASP 11ª ed., aplicável a 2025/2026 (Portarias STN/SOF 26/2024 e STN 2.016/2024)"),
    L("mcasp_manual_completo", "MCASP 11ª edição — texto integral (PDF, Tesouro Nacional)", "https://cdn.tesouro.gov.br/sistemas-internos/apex/producao/sistemas/thot/arquivos/publicacoes/51045_2434252/MCASP%20-%2011%C2%AA%20Edi%C3%A7%C3%A3o.pdf", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="11ª ed., válida a partir de 2025 (5/fev/2025; Portarias STN/SOF 26/2024 e STN 2.016/2024)", obs="PDF integral de 623 páginas conferido: capa '11ª Edição / Válido a partir de 2025'"),
    L("gvs1", "Guia de Vigilância em Saúde, volume 1 (6ª ed. revisada, 2024 — Ministério da Saúde)", "https://www.gov.br/saude/pt-br/centrais-de-conteudo/publicacoes/svsa/vigilancia/guia-de-vigilancia-em-saude-volume-1-6a-edicao/@@download/file", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="6ª ed. revisada, Brasília 2024"),
    L("gvs2", "Guia de Vigilância em Saúde, volume 2 (6ª ed. revisada, 2024 — Ministério da Saúde)", "https://www.gov.br/saude/pt-br/centrais-de-conteudo/publicacoes/svsa/vigilancia/guia-de-vigilancia-em-saude-volume-2-6a-edicao/@@download/file", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="6ª ed. revisada, Brasília 2024"),
    L("gvs3", "Guia de Vigilância em Saúde, volume 3 (6ª ed. revisada, 2024 — Ministério da Saúde)", "https://www.gov.br/saude/pt-br/centrais-de-conteudo/publicacoes/svsa/vigilancia/guia-de-vigilancia-em-saude-volume-3-6a-edicao/@@download/file", forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="6ª ed. revisada, Brasília 2024"),
    L("anuario_fbsp_2024", "18º Anuário Brasileiro de Segurança Pública (FBSP, 2024)", "https://forumseguranca.org.br/wp-content/uploads/2024/07/anuario-2024.pdf", forca="referencia_academica", tipo="estatistica_oficial_ong", tipo_doc="manual", versao="18ª ed., 2024"),
    L("anuario_fbsp_2023", "17º Anuário Brasileiro de Segurança Pública (FBSP, 2023)", "https://forumseguranca.org.br/wp-content/uploads/2023/07/anuario-2023.pdf", forca="referencia_academica", tipo="estatistica_oficial_ong", tipo_doc="manual", versao="17ª ed., 2023"),
    L("atlas_violencia_2025", "Atlas da Violência 2025 (Ipea/FBSP) — PDF integral", "https://repositorio.ipea.gov.br/bitstreams/12f49ebe-cb2f-4f86-bf95-c563bc29f920/download", forca="referencia_academica", tipo="publicacao_oficial", tipo_doc="manual", versao="2025 (ano-base 2023)", obs="repositório Ipea, entities/publication/1ad9a901-0413-4b53-b815-742f56dd4cec"),
    L("atlas_violencia_2026", "Atlas da Violência 2026 (Ipea/FBSP) — PDF integral", "https://repositorio.ipea.gov.br/bitstreams/6e855a6f-1a5d-494d-90aa-753862e10369/download", forca="referencia_academica", tipo="publicacao_oficial", tipo_doc="manual", versao="2026", obs="repositório Ipea, entities/publication/9ab87dfc-33eb-4ac2-8a54-f4f1543dabbc"),
    L("mcasp_pagina", "MCASP — página do Tesouro Nacional (índice das edições)", "https://www.gov.br/tesouronacional/pt-br/contabilidade-e-custos/manuais/manual-de-contabilidade-aplicada-ao-setor-publico-mcasp-1",
      forca="manual_oficial", tipo="manual", tipo_doc="manual", versao="página-índice; identificar edição vigente no PDF"),
]
# dispositivos de ligação: matéria -> documentos exigidos (+ cobertura por termos). 'dispensa' = fonte não normativa verificável por outro meio (declarar o motivo).
CI = {"direito constitucional": ["constituição"]}
EXIG = {
    "dir_constitucional": dict(docs=["cf88"], cobertura={"direitos fundamentais": ["direitos e garantias fundamentais"], "organização dos poderes": ["Poder Judiciário"], "controle de constitucionalidade": ["ação direta de inconstitucionalidade"]}),
    "dir_administrativo": dict(docs=["cf88", "lei9784", "lei8429", "lei8112"], cobertura={"processo administrativo": ["processo administrativo"], "improbidade": ["improbidade"], "servidores": ["estágio probatório"]}),
    "dir_penal": dict(docs=["cp"], cobertura={"crimes contra a administração": ["peculato"], "teoria do crime": ["culpabilidade", "legítima defesa"]}),
    "dir_proc_penal": dict(docs=["cpp", "cf88"], cobertura={"prisões": ["prisão preventiva"], "ação penal": ["ação penal"], "provas": ["prova"]}),
    "dir_civil": dict(docs=["cc"], cobertura={"obrigações": ["adimplemento"], "contratos": ["contrato"], "família": ["casamento"]}),
    "dir_proc_civil": dict(docs=["cpc"], cobertura={"recursos": ["apelação"], "tutela provisória": ["tutela de urgência"]}),
    "dir_tributario": dict(docs=["ctn", "cf88"], cobertura={"obrigação tributária": ["fato gerador"], "limitações ao poder de tributar": ["mesmo exercício financeiro"]}),
    "dir_trabalho": dict(docs=["clt", "cf88"], cobertura={"jornada": ["jornada de trabalho"], "férias": ["férias"]}),
    "dir_proc_trabalho": dict(docs=["clt", "cpc"], cobertura={"processo do trabalho": ["reclamação trabalhista"], "recursos": ["recurso ordinário"]}),
    "dir_eleitoral": dict(docs=["codigo_eleitoral", "lei9504", "cf88"], cobertura={"propaganda": ["propaganda eleitoral"]}),
    "dir_ambiental": dict(docs=["lei6938", "lei9605", "cf88"], cobertura={"licenciamento": ["licenciamento ambiental"]}),
    "dir_empresarial": dict(docs=["cc", "lei6404", "lei11101"], cobertura={"sociedades": ["sociedade anônima"], "falência": ["recuperação judicial"]}),
    "dir_previdenciario": dict(docs=["lei8213", "lei8212", "cf88"], cobertura={"benefícios": ["aposentadoria"], "custeio": ["contribuição"]}),
    "direitos_humanos": dict(docs=["cf88", "eca", "lbi"], cobertura={"direitos fundamentais": ["direitos e garantias fundamentais"]}),
    "dir_consumidor": dict(docs=["cdc"], cobertura={"responsabilidade pelo fato do produto": ["fato do produto"]}),
    "dir_internacional_publico": dict(docs=["viena_tratados", "carta_onu_cij", "viena_diplomaticas", "viena_consulares", "rsiwa_cdi", "cf88"],
                                      cobertura={"direito dos tratados": ["pacta sunt servanda"], "responsabilidade internacional": ["internationally wrongful act"], "relações diplomáticas": ["imunidade"], "ONU e CIJ": ["Corte Internacional de Justiça"], "princípios constitucionais": ["relações internacionais"]}),
    "adm_publica": dict(docs=["cf88", "lei8112", "lai"], cobertura={"princípios": ["eficiência"]}),
    "etica_servico_publico": dict(docs=["etica_d1171", "etica_d6029", "lei8429", "lei12846"], cobertura={"deveres do servidor": ["deveres fundamentais"], "comissão de ética": ["Comissão de Ética"], "improbidade": ["improbidade"]}),
    "arquivologia": dict(docs=["lei8159", "lai"], cobertura={"política de arquivos": ["gestão de documentos"], "acesso à informação": ["informação sigilosa"]}),
    "licitacoes_contratos": dict(docs=["lei14133"], cobertura={"modalidades": ["pregão"], "contratação direta": ["dispensa"]}),
    "governanca_controle": dict(docs=["lei12846", "lai", "cf88"], cobertura={"controle externo": ["Tribunal de Contas"], "integridade": ["mecanismos e procedimentos internos de integridade"]}),
    "contabilidade_publica": dict(docs=["lei4320", "lrf", "mcasp_sintese_11", "mcasp_manual_completo"], cobertura={"balanços": ["balanço patrimonial"], "regime": ["restos a pagar"], "VPA/VPD": ["variações patrimoniais"]}),
    "dir_financeiro": dict(docs=["cf88", "lei4320", "lrf", "lei10180"], cobertura={"orçamento": ["lei orçamentária anual"], "responsabilidade fiscal": ["despesa total com pessoal"], "créditos adicionais": ["créditos adicionais"]}),
    "afo": dict(docs=["cf88", "lei4320", "lrf"], cobertura={"PPA/LDO/LOA": ["diretrizes orçamentárias"], "receita": ["receita"], "despesa": ["empenho"]}),
    "conhecimentos_bancarios": dict(docs=["lei4595", "lei9613"], cobertura={"SFN": ["Conselho Monetário Nacional"], "PLD": ["lavagem"]}),
    "legislacao_educacional": dict(docs=["ldb", "pne", "eca", "lbi"], cobertura={"LDB": ["diretrizes e bases da educação"], "PNE": ["metas"]}),
    "educacao_inclusiva": dict(docs=["lbi", "ldb"], cobertura={"educação inclusiva": ["atendimento educacional especializado"]}),
    "saude_publica_sus": dict(docs=["lei8080", "lei8142", "cf88", "gvs1", "gvs2", "gvs3"], cobertura={"vigilância epidemiológica": ["vigilância epidemiológica"], "princípios do SUS": ["universalidade"], "controle social": ["Conselho de Saúde"]}),
    "legislacao_especifica": dict(dispensa="matéria-guarda-chuva: a exigência é por ato escolhido pelo plano da tarefa; declarar os atos no plano (sem lote sem plano)"),
    "gestao_escolar": dict(docs=["ldb", "pne"], cobertura={"gestão democrática": ["gestão democrática"]}),
    "redacao_oficial": dict(docs=["redacao_manual_cidades", "decreto12002"], cobertura={"pronomes de tratamento": ["pronomes de tratamento"], "ofício": ["ofício"], "exposição de motivos": ["exposição de motivos"], "fecho": ["fecho"]}),
    "criminologia": dict(docs=["anuario_fbsp_2024", "anuario_fbsp_2023", "atlas_violencia_2025", "atlas_violencia_2026"], vigencia=False, cobertura={"estatísticas de violência": ["homicídios"], "política criminal": ["segurança pública"]}),
    "dir_militar": dict(docs=["cpm", "cppm", "estatuto_militares", "cf88"], cobertura={"crime militar": ["crime militar"], "processo penal militar": ["inquérito policial militar"], "estatuto": ["hierarquia"]}),
}

if __name__ == "__main__":
    here = D
    if sys.argv[1:] == ["evidencias"]:
        import fontes as F
        reg = json.load(open(os.path.join(here, "registro.json"), encoding="utf-8")); c = F.con()
        for d in reg["documentos"]:
            if d["forca"] not in ("lei_vigente", "tratado_em_vigor"): continue
            st = F.estado(d["id"])[0]
            if st != "ok": continue
            ref = os.path.join(F.RAW, d["id"] + ".html")
            if not os.path.exists(ref): continue
            cab = re.split(r"Art\.?\s*1", F.texto_html(open(ref, "rb").read()), 1)[0][:2500]
            ok = not re.search(r"\(Revogad[oa]\)|Revogad[oa] pel[oa]", cab)
            print(d["id"], "cabeçalho", len(cab), "sem revogação" if ok else "REVOGADO?")
            d["evidencia_vigencia"] = f"cabeçalho da página oficial do Planalto sem marca de revogação integral em {HOJE}; conferência humana de vigência de dispositivos individuais continua obrigatória" if ok else ""
        json.dump(reg, open(os.path.join(here, "registro.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
        print("evidências atualizadas")
    else:
        json.dump({"_nota": "Gerado por gerar_registro.py", "documentos": DOCS}, open(os.path.join(here, "registro.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
        json.dump(EXIG, open(os.path.join(here, "exigencias.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
        print(len(DOCS), "documentos;", len(EXIG), "matérias com exigência")
