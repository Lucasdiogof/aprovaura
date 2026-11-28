# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)

Uma questão com várias versões conta uma vez, pela versão atual, com UM estado: publicável + humana pendente + rejeitada + em aberto = únicas (testado em `test_canonica.py`). Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline; o acervo legado (2.609) fica fora e só serve para detectar duplicidade exata. Linhas sem enunciado (fichas de teoria e complementos) e questões retiradas por família modificada não entram nas únicas.

| métrica | valor |
|---|---|
| linhas registradas | 9306 |
| nao questoes fora da contagem | 117 |
| versoes de questoes | 9189 |
| linhagens | 7924 |
| versoes antigas substituidas | 1265 |
| linhagens reescritas | 1015 |
| retiradas desatualizadas | 152 |
| rejeitadas por duplicidade semantica | 3254 |
| duplicadas entre atuais | 17 |
| duplicadas do acervo legado | 0 |
| questoes unicas | 4501 |
| publicavel | 3476 |
| aguardando revisao humana | 631 |
| rejeitadas versao atual | 326 |
| em aberto | 68 |
| aprovadas versao atual | 4107 |
| publicadas em producao | 0 |

## Por lote (lote da versão atual)

| lote | publicável | humana pendente | rejeitada | em aberto |
|---|---|---|---|---|
| lote-0001 | 196 | 95 | 14 | 0 |
| lote-0002 | 454 | 161 | 37 | 0 |
| lote-0003 | 41 | 0 | 8 | 0 |
| lote-0004 | 38 | 0 | 12 | 0 |
| lote-0005 | 575 | 230 | 150 | 0 |
| lote-0006 | 713 | 145 | 42 | 0 |
| lote-0007 | 106 | 0 | 24 | 0 |
| lote-0008 | 804 | 0 | 9 | 68 |
| lote-0009 | 549 | 0 | 30 | 0 |

## Por matéria

| matéria | publicável | humana pendente | rejeitada | em aberto | únicas |
|---|---|---|---|---|---|
| matematica | 467 | 0 | 20 | 24 | 511 |
| estatistica | 257 | 0 | 1 | 0 | 258 |
| fisica | 180 | 0 | 0 | 0 | 180 |
| economia | 139 | 0 | 19 | 0 | 158 |
| contabilidade_geral | 138 | 0 | 0 | 0 | 138 |
| matematica_financeira | 123 | 0 | 1 | 14 | 138 |
| logica_programacao | 88 | 0 | 1 | 30 | 119 |
| raciocinio_logico | 95 | 0 | 17 | 0 | 112 |
| educacao_financeira | 105 | 0 | 1 | 0 | 106 |
| quimica | 105 | 0 | 0 | 0 | 105 |
| banco_dados | 90 | 0 | 1 | 0 | 91 |
| gestao_projetos | 89 | 0 | 1 | 0 | 90 |
| adm_publica | 76 | 0 | 1 | 0 | 77 |
| literatura | 75 | 0 | 0 | 0 | 75 |
| contabilidade_custos | 74 | 0 | 1 | 0 | 75 |
| filosofia | 73 | 0 | 0 | 0 | 73 |
| sociologia | 73 | 0 | 0 | 0 | 73 |
| artes | 70 | 0 | 1 | 0 | 71 |
| didatica | 69 | 0 | 2 | 0 | 71 |
| educacao_fisica | 70 | 0 | 0 | 0 | 70 |
| gestao_pessoas | 70 | 0 | 0 | 0 | 70 |
| governanca_controle | 68 | 0 | 0 | 0 | 68 |
| informatica | 66 | 0 | 0 | 0 | 66 |
| dir_consumidor | 0 | 55 | 9 | 0 | 64 |
| dir_ambiental | 0 | 53 | 10 | 0 | 63 |
| direitos_humanos | 0 | 47 | 16 | 0 | 63 |
| biologia | 51 | 0 | 1 | 0 | 52 |
| afo | 0 | 16 | 34 | 0 | 50 |
| arquitetura_computadores | 42 | 0 | 5 | 0 | 47 |
| sistemas_operacionais | 44 | 0 | 0 | 0 | 44 |
| adm_materiais | 38 | 0 | 2 | 0 | 40 |
| auditoria | 40 | 0 | 0 | 0 | 40 |
| computacao_nuvem | 40 | 0 | 0 | 0 | 40 |
| conhecimentos_bancarios | 38 | 0 | 2 | 0 | 40 |
| dir_eleitoral | 0 | 24 | 16 | 0 | 40 |
| dir_empresarial | 0 | 32 | 8 | 0 | 40 |
| dir_internacional_publico | 0 | 0 | 40 | 0 | 40 |
| dir_previdenciario | 0 | 36 | 4 | 0 | 40 |
| dir_proc_trabalho | 0 | 2 | 38 | 0 | 40 |
| educacao_inclusiva | 0 | 32 | 8 | 0 | 40 |
| engenharia_software | 40 | 0 | 0 | 0 | 40 |
| gestao_escolar | 0 | 37 | 3 | 0 | 40 |
| governanca_ti | 37 | 0 | 3 | 0 | 40 |
| legislacao_especifica | 0 | 36 | 4 | 0 | 40 |
| psicologia_educacao | 40 | 0 | 0 | 0 | 40 |
| redacao | 40 | 0 | 0 | 0 | 40 |
| saude_publica_sus | 0 | 31 | 9 | 0 | 40 |
| ciencia_dados_ia | 38 | 0 | 1 | 0 | 39 |
| gestao_processos_qualidade | 34 | 0 | 5 | 0 | 39 |
| logistica | 38 | 0 | 1 | 0 | 39 |
| politicas_publicas | 38 | 0 | 0 | 0 | 38 |
| dir_constitucional | 0 | 30 | 1 | 0 | 31 |
| dir_administrativo | 0 | 31 | 0 | 0 | 31 |
| seguranca_informacao | 27 | 0 | 0 | 0 | 27 |
| portugues | 26 | 0 | 0 | 0 | 26 |
| historia | 25 | 0 | 0 | 0 | 25 |
| redes | 24 | 0 | 0 | 0 | 24 |
| dir_penal | 0 | 22 | 1 | 0 | 23 |
| geografia | 23 | 0 | 0 | 0 | 23 |
| dir_civil | 0 | 20 | 1 | 0 | 21 |
| dir_proc_civil | 0 | 17 | 3 | 0 | 20 |
| dir_tributario | 0 | 19 | 1 | 0 | 20 |
| dir_trabalho | 0 | 18 | 2 | 0 | 20 |
| dir_proc_penal | 0 | 17 | 2 | 0 | 19 |
| contabilidade_publica | 0 | 14 | 4 | 0 | 18 |
| adm_geral | 18 | 0 | 0 | 0 | 18 |
| licitacoes_contratos | 0 | 18 | 0 | 0 | 18 |
| ingles | 18 | 0 | 0 | 0 | 18 |
| pedagogia | 17 | 0 | 0 | 0 | 17 |
| atualidades | 17 | 0 | 0 | 0 | 17 |
| arquivologia | 8 | 0 | 7 | 0 | 15 |
| espanhol | 15 | 0 | 0 | 0 | 15 |
| etica_servico_publico | 0 | 13 | 1 | 0 | 14 |
| legislacao_educacional | 0 | 9 | 5 | 0 | 14 |
| redacao_oficial | 0 | 2 | 12 | 0 | 14 |
