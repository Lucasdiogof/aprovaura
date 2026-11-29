# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)

Uma questão com várias versões conta uma vez, pela versão atual, com UM estado: publicável + humana pendente + rejeitada + em aberto = únicas (testado em `test_canonica.py`). Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline; o acervo legado (2.609) fica fora e só serve para detectar duplicidade exata. Linhas sem enunciado (fichas de teoria e complementos) e questões retiradas por família modificada não entram nas únicas.

| métrica | valor |
|---|---|
| linhas registradas | 15635 |
| nao questoes fora da contagem | 117 |
| versoes de questoes | 15518 |
| linhagens | 14253 |
| versoes antigas substituidas | 1265 |
| linhagens reescritas | 1015 |
| retiradas desatualizadas | 780 |
| rejeitadas por duplicidade semantica | 6872 |
| duplicadas entre atuais | 17 |
| duplicadas do acervo legado | 0 |
| questoes unicas | 6584 |
| publicavel | 5092 |
| aguardando revisao humana | 749 |
| rejeitadas versao atual | 736 |
| em aberto | 7 |
| aprovadas versao atual | 5841 |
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
| lote-0007 | 74 | 0 | 24 | 0 |
| lote-0008 | 831 | 0 | 9 | 0 |
| lote-0009 | 515 | 0 | 30 | 0 |
| lote-0010 | 232 | 0 | 0 | 0 |
| lote-0011 | 554 | 0 | 8 | 0 |
| lote-0012 | 194 | 0 | 0 | 0 |
| lote-0013 | 310 | 0 | 160 | 0 |
| lote-0014 | 169 | 0 | 0 | 0 |
| lote-0015 | 72 | 118 | 242 | 7 |
| lote-0016 | 124 | 0 | 0 | 0 |

## Por matéria

| matéria | publicável | humana pendente | rejeitada | em aberto | únicas |
|---|---|---|---|---|---|
| matematica | 609 | 0 | 20 | 0 | 629 |
| estatistica | 482 | 0 | 1 | 0 | 483 |
| banco_dados | 293 | 0 | 1 | 0 | 294 |
| logica_programacao | 239 | 0 | 1 | 0 | 240 |
| fisica | 237 | 0 | 0 | 0 | 237 |
| matematica_financeira | 223 | 0 | 1 | 0 | 224 |
| economia | 157 | 0 | 19 | 0 | 176 |
| informatica | 172 | 0 | 0 | 0 | 172 |
| afo | 0 | 43 | 124 | 2 | 169 |
| gestao_projetos | 163 | 0 | 1 | 0 | 164 |
| contabilidade_geral | 161 | 0 | 0 | 0 | 161 |
| quimica | 147 | 0 | 3 | 0 | 150 |
| sistemas_operacionais | 144 | 0 | 0 | 0 | 144 |
| educacao_financeira | 130 | 0 | 1 | 0 | 131 |
| biologia | 124 | 0 | 2 | 0 | 126 |
| raciocinio_logico | 104 | 0 | 17 | 0 | 121 |
| redes | 110 | 0 | 0 | 0 | 110 |
| contabilidade_publica | 0 | 14 | 84 | 0 | 98 |
| dir_internacional_publico | 0 | 23 | 57 | 0 | 80 |
| dir_proc_trabalho | 0 | 27 | 48 | 5 | 80 |
| adm_publica | 76 | 0 | 1 | 0 | 77 |
| literatura | 75 | 0 | 0 | 0 | 75 |
| filosofia | 73 | 0 | 0 | 0 | 73 |
| sociologia | 73 | 0 | 0 | 0 | 73 |
| artes | 70 | 0 | 1 | 0 | 71 |
| didatica | 69 | 0 | 2 | 0 | 71 |
| educacao_fisica | 70 | 0 | 0 | 0 | 70 |
| gestao_pessoas | 70 | 0 | 0 | 0 | 70 |
| governanca_controle | 68 | 0 | 0 | 0 | 68 |
| espanhol | 63 | 0 | 2 | 0 | 65 |
| dir_consumidor | 0 | 55 | 9 | 0 | 64 |
| dir_ambiental | 0 | 53 | 10 | 0 | 63 |
| direitos_humanos | 0 | 47 | 16 | 0 | 63 |
| contabilidade_custos | 60 | 0 | 1 | 0 | 61 |
| dir_proc_civil | 0 | 39 | 21 | 0 | 60 |
| dir_proc_penal | 0 | 23 | 36 | 0 | 59 |
| arquitetura_computadores | 54 | 0 | 5 | 0 | 59 |
| pedagogia | 46 | 0 | 11 | 0 | 57 |
| atualidades | 50 | 0 | 7 | 0 | 57 |
| arquivologia | 18 | 0 | 37 | 0 | 55 |
| etica_servico_publico | 0 | 13 | 41 | 0 | 54 |
| legislacao_educacional | 0 | 24 | 30 | 0 | 54 |
| redacao_oficial | 0 | 2 | 52 | 0 | 54 |
| ingles | 52 | 0 | 1 | 0 | 53 |
| portugues | 45 | 0 | 1 | 0 | 46 |
| adm_materiais | 38 | 0 | 2 | 0 | 40 |
| auditoria | 40 | 0 | 0 | 0 | 40 |
| computacao_nuvem | 40 | 0 | 0 | 0 | 40 |
| conhecimentos_bancarios | 38 | 0 | 2 | 0 | 40 |
| dir_eleitoral | 0 | 24 | 16 | 0 | 40 |
| dir_empresarial | 0 | 32 | 8 | 0 | 40 |
| dir_previdenciario | 0 | 36 | 4 | 0 | 40 |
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
| geografia | 34 | 0 | 0 | 0 | 34 |
| dir_constitucional | 0 | 30 | 1 | 0 | 31 |
| dir_administrativo | 0 | 31 | 0 | 0 | 31 |
| seguranca_informacao | 27 | 0 | 0 | 0 | 27 |
| historia | 25 | 0 | 0 | 0 | 25 |
| dir_penal | 0 | 22 | 1 | 0 | 23 |
| dir_civil | 0 | 20 | 1 | 0 | 21 |
| dir_tributario | 0 | 19 | 1 | 0 | 20 |
| dir_trabalho | 0 | 18 | 2 | 0 | 20 |
| adm_geral | 18 | 0 | 0 | 0 | 18 |
| licitacoes_contratos | 0 | 18 | 0 | 0 | 18 |
