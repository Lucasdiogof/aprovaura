# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)

Uma questão com várias versões conta uma vez, pela versão atual, com UM estado: publicável + humana pendente + rejeitada + em aberto = únicas (testado em `test_canonica.py`). Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline; o acervo legado (2.609) fica fora e só serve para detectar duplicidade exata. Linhas sem enunciado (fichas de teoria e complementos) e questões retiradas por família modificada não entram nas únicas.

| métrica | valor |
|---|---|
| linhas registradas | 4341 |
| nao questoes fora da contagem | 75 |
| versoes de questoes | 4266 |
| linhagens | 3302 |
| versoes antigas substituidas | 964 |
| linhagens reescritas | 858 |
| retiradas desatualizadas | 111 |
| duplicadas entre atuais | 9 |
| duplicadas do acervo legado | 0 |
| questoes unicas | 3182 |
| publicavel | 1960 |
| aguardando revisao humana | 614 |
| rejeitadas versao atual | 567 |
| em aberto | 41 |
| aprovadas versao atual | 2574 |
| publicadas em producao | 0 |

## Por lote (lote da versão atual)

| lote | publicável | humana pendente | rejeitada | em aberto |
|---|---|---|---|---|
| lote-0001 | 177 | 89 | 39 | 0 |
| lote-0002 | 434 | 161 | 59 | 0 |
| lote-0003 | 41 | 0 | 9 | 0 |
| lote-0004 | 38 | 0 | 12 | 0 |
| lote-0005 | 460 | 227 | 269 | 0 |
| lote-0006 | 704 | 137 | 59 | 0 |
| lote-0007 | 106 | 0 | 120 | 41 |

## Por matéria

| matéria | publicável | humana pendente | rejeitada | em aberto | únicas |
|---|---|---|---|---|---|
| matematica | 111 | 0 | 27 | 8 | 146 |
| economia | 87 | 0 | 32 | 0 | 119 |
| adm_publica | 74 | 0 | 3 | 0 | 77 |
| literatura | 72 | 0 | 3 | 0 | 75 |
| gestao_projetos | 70 | 0 | 3 | 0 | 73 |
| filosofia | 72 | 0 | 1 | 0 | 73 |
| sociologia | 70 | 0 | 3 | 0 | 73 |
| artes | 66 | 0 | 5 | 0 | 71 |
| didatica | 68 | 0 | 3 | 0 | 71 |
| educacao_fisica | 68 | 0 | 2 | 0 | 70 |
| gestao_pessoas | 70 | 0 | 0 | 0 | 70 |
| governanca_controle | 67 | 0 | 1 | 0 | 68 |
| matematica_financeira | 51 | 0 | 10 | 6 | 67 |
| estatistica | 44 | 0 | 11 | 12 | 67 |
| dir_consumidor | 0 | 52 | 12 | 0 | 64 |
| educacao_financeira | 63 | 0 | 1 | 0 | 64 |
| dir_ambiental | 0 | 49 | 14 | 0 | 63 |
| direitos_humanos | 0 | 42 | 21 | 0 | 63 |
| raciocinio_logico | 42 | 0 | 20 | 0 | 62 |
| quimica | 29 | 0 | 17 | 10 | 56 |
| fisica | 40 | 0 | 13 | 0 | 53 |
| logica_programacao | 23 | 0 | 20 | 5 | 48 |
| contabilidade_custos | 44 | 0 | 4 | 0 | 48 |
| adm_materiais | 35 | 0 | 5 | 0 | 40 |
| arquitetura_computadores | 30 | 0 | 10 | 0 | 40 |
| auditoria | 34 | 0 | 6 | 0 | 40 |
| ciencia_dados_ia | 34 | 0 | 6 | 0 | 40 |
| computacao_nuvem | 27 | 0 | 13 | 0 | 40 |
| conhecimentos_bancarios | 28 | 0 | 12 | 0 | 40 |
| dir_eleitoral | 0 | 24 | 16 | 0 | 40 |
| dir_empresarial | 0 | 32 | 8 | 0 | 40 |
| dir_internacional_publico | 0 | 0 | 40 | 0 | 40 |
| dir_previdenciario | 0 | 36 | 4 | 0 | 40 |
| dir_proc_trabalho | 0 | 2 | 38 | 0 | 40 |
| educacao_inclusiva | 0 | 32 | 8 | 0 | 40 |
| engenharia_software | 29 | 0 | 11 | 0 | 40 |
| gestao_escolar | 0 | 37 | 3 | 0 | 40 |
| governanca_ti | 23 | 0 | 17 | 0 | 40 |
| legislacao_especifica | 0 | 36 | 4 | 0 | 40 |
| psicologia_educacao | 28 | 0 | 12 | 0 | 40 |
| redacao | 19 | 0 | 21 | 0 | 40 |
| saude_publica_sus | 0 | 28 | 12 | 0 | 40 |
| sistemas_operacionais | 31 | 0 | 9 | 0 | 40 |
| gestao_processos_qualidade | 32 | 0 | 7 | 0 | 39 |
| logistica | 38 | 0 | 1 | 0 | 39 |
| politicas_publicas | 36 | 0 | 2 | 0 | 38 |
| contabilidade_geral | 29 | 0 | 3 | 0 | 32 |
| banco_dados | 25 | 0 | 7 | 0 | 32 |
| dir_constitucional | 0 | 28 | 3 | 0 | 31 |
| dir_administrativo | 0 | 31 | 0 | 0 | 31 |
| informatica | 25 | 0 | 6 | 0 | 31 |
| seguranca_informacao | 27 | 0 | 0 | 0 | 27 |
| portugues | 25 | 0 | 2 | 0 | 27 |
| historia | 25 | 0 | 0 | 0 | 25 |
| biologia | 22 | 0 | 3 | 0 | 25 |
| dir_penal | 0 | 22 | 1 | 0 | 23 |
| geografia | 21 | 0 | 2 | 0 | 23 |
| dir_civil | 0 | 20 | 1 | 0 | 21 |
| dir_proc_civil | 0 | 17 | 3 | 0 | 20 |
| dir_tributario | 0 | 19 | 1 | 0 | 20 |
| dir_trabalho | 0 | 18 | 2 | 0 | 20 |
| afo | 0 | 16 | 4 | 0 | 20 |
| redes | 20 | 0 | 0 | 0 | 20 |
| dir_proc_penal | 0 | 17 | 2 | 0 | 19 |
| contabilidade_publica | 0 | 14 | 4 | 0 | 18 |
| adm_geral | 18 | 0 | 0 | 0 | 18 |
| licitacoes_contratos | 0 | 18 | 0 | 0 | 18 |
| ingles | 15 | 0 | 3 | 0 | 18 |
| pedagogia | 17 | 0 | 0 | 0 | 17 |
| atualidades | 15 | 0 | 2 | 0 | 17 |
| arquivologia | 8 | 0 | 7 | 0 | 15 |
| espanhol | 13 | 0 | 2 | 0 | 15 |
| etica_servico_publico | 0 | 13 | 1 | 0 | 14 |
| legislacao_educacional | 0 | 9 | 5 | 0 | 14 |
| redacao_oficial | 0 | 2 | 12 | 0 | 14 |
