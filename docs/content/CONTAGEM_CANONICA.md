# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)

Uma questão com várias versões conta uma vez, pela versão atual, com UM estado: publicável + humana pendente + rejeitada + em aberto = únicas (testado em `test_canonica.py`). Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline; o acervo legado (2.609) fica fora e só serve para detectar duplicidade exata. Linhas sem enunciado (fichas de teoria e complementos) e questões retiradas por família modificada não entram nas únicas.

| métrica | valor |
|---|---|
| linhas registradas | 19105 |
| nao questoes fora da contagem | 117 |
| versoes de questoes | 18988 |
| linhagens | 17723 |
| versoes antigas substituidas | 1265 |
| linhagens reescritas | 1015 |
| retiradas desatualizadas | 780 |
| rejeitadas por duplicidade semantica | 7268 |
| duplicadas entre atuais | 21 |
| duplicadas do acervo legado | 0 |
| questoes unicas | 9654 |
| publicavel | 6535 |
| aguardando revisao humana | 896 |
| rejeitadas versao atual | 1528 |
| em aberto | 106 |
| bloqueada qualidade | 589 |
| aprovadas versao atual | 7431 |
| publicadas em producao | 0 |

## Por lote (lote da versão atual)

| lote | publicável | humana pendente | rejeitada | em aberto |
|---|---|---|---|---|
| lote-0001 | 196 | 95 | 14 | 0 |
| lote-0002 | 357 | 161 | 37 | 0 |
| lote-0003 | 41 | 0 | 8 | 0 |
| lote-0004 | 38 | 0 | 12 | 0 |
| lote-0005 | 375 | 230 | 150 | 0 |
| lote-0006 | 702 | 145 | 42 | 0 |
| lote-0007 | 74 | 0 | 24 | 0 |
| lote-0008 | 831 | 0 | 9 | 0 |
| lote-0009 | 513 | 0 | 30 | 0 |
| lote-0010 | 232 | 0 | 0 | 0 |
| lote-0011 | 436 | 0 | 8 | 0 |
| lote-0012 | 193 | 0 | 0 | 0 |
| lote-0013 | 310 | 0 | 160 | 0 |
| lote-0014 | 166 | 0 | 0 | 0 |
| lote-0015 | 71 | 118 | 242 | 47 |
| lote-0016 | 124 | 0 | 0 | 0 |
| lote-0017 | 212 | 0 | 328 | 0 |
| lote-0018 | 38 | 147 | 0 | 15 |
| lote-0019 | 712 | 0 | 185 | 3 |
| lote-0020 | 788 | 0 | 147 | 21 |
| lote-0021 | 126 | 0 | 132 | 20 |

## Por matéria

| matéria | publicável | humana pendente | rejeitada | em aberto | únicas |
|---|---|---|---|---|---|
| matematica | 688 | 0 | 34 | 0 | 725 |
| estatistica | 482 | 0 | 1 | 0 | 483 |
| fisica | 329 | 0 | 17 | 1 | 347 |
| banco_dados | 292 | 0 | 1 | 0 | 294 |
| quimica | 238 | 0 | 10 | 20 | 275 |
| biologia | 230 | 0 | 9 | 0 | 248 |
| logica_programacao | 239 | 0 | 1 | 0 | 240 |
| afo | 0 | 81 | 154 | 2 | 237 |
| matematica_financeira | 223 | 0 | 1 | 0 | 224 |
| geografia | 167 | 0 | 16 | 0 | 192 |
| contabilidade_publica | 0 | 30 | 114 | 40 | 184 |
| economia | 156 | 0 | 19 | 0 | 176 |
| filosofia | 79 | 0 | 31 | 1 | 173 |
| informatica | 170 | 0 | 0 | 0 | 172 |
| gestao_projetos | 157 | 0 | 1 | 0 | 164 |
| contabilidade_geral | 150 | 0 | 0 | 0 | 161 |
| sistemas_operacionais | 121 | 0 | 0 | 0 | 144 |
| portugues | 55 | 0 | 39 | 0 | 140 |
| adm_publica | 125 | 0 | 6 | 0 | 137 |
| educacao_financeira | 129 | 0 | 1 | 0 | 131 |
| didatica | 119 | 0 | 7 | 0 | 131 |
| gestao_pessoas | 98 | 0 | 24 | 0 | 130 |
| historia | 94 | 0 | 19 | 0 | 125 |
| raciocinio_logico | 104 | 0 | 17 | 0 | 121 |
| contabilidade_custos | 85 | 0 | 8 | 2 | 121 |
| pedagogia | 87 | 0 | 24 | 0 | 117 |
| arquivologia | 25 | 0 | 87 | 0 | 115 |
| auditoria | 107 | 0 | 7 | 0 | 114 |
| redes | 110 | 0 | 0 | 0 | 110 |
| dir_eleitoral | 0 | 58 | 46 | 0 | 104 |
| conhecimentos_bancarios | 67 | 0 | 7 | 0 | 102 |
| engenharia_software | 73 | 0 | 8 | 0 | 100 |
| governanca_ti | 83 | 0 | 8 | 0 | 100 |
| psicologia_educacao | 68 | 0 | 11 | 0 | 100 |
| criminologia | 84 | 0 | 8 | 0 | 100 |
| dir_financeiro | 92 | 0 | 8 | 0 | 100 |
| dir_militar | 87 | 0 | 13 | 0 | 100 |
| marketing | 38 | 0 | 31 | 11 | 100 |
| politica_comparada | 26 | 0 | 28 | 1 | 100 |
| psicologia | 51 | 0 | 42 | 7 | 100 |
| ciencia_dados_ia | 63 | 0 | 10 | 0 | 99 |
| politicas_publicas | 68 | 0 | 12 | 0 | 98 |
| dir_proc_civil | 0 | 46 | 51 | 0 | 97 |
| dir_trabalho | 0 | 35 | 62 | 0 | 97 |
| educacao_fisica | 92 | 0 | 0 | 0 | 96 |
| legislacao_educacional | 0 | 32 | 60 | 0 | 92 |
| seguranca_informacao | 73 | 0 | 11 | 0 | 87 |
| adm_materiais | 84 | 0 | 2 | 0 | 86 |
| dir_previdenciario | 0 | 36 | 32 | 15 | 83 |
| dir_internacional_publico | 0 | 23 | 57 | 0 | 80 |
| dir_proc_trabalho | 0 | 27 | 48 | 5 | 80 |
| adm_geral | 64 | 0 | 13 | 1 | 78 |
| literatura | 72 | 0 | 0 | 0 | 75 |
| sociologia | 68 | 0 | 0 | 0 | 73 |
| dir_penal | 0 | 40 | 31 | 0 | 71 |
| artes | 62 | 0 | 1 | 0 | 71 |
| saude_publica_sus | 0 | 31 | 39 | 0 | 70 |
| governanca_controle | 64 | 0 | 0 | 0 | 68 |
| gestao_processos_qualidade | 47 | 0 | 5 | 0 | 68 |
| espanhol | 15 | 0 | 2 | 0 | 65 |
| dir_consumidor | 0 | 55 | 9 | 0 | 64 |
| dir_ambiental | 0 | 53 | 10 | 0 | 63 |
| direitos_humanos | 0 | 47 | 16 | 0 | 63 |
| dir_proc_penal | 0 | 23 | 36 | 0 | 59 |
| dir_tributario | 0 | 28 | 31 | 0 | 59 |
| arquitetura_computadores | 54 | 0 | 5 | 0 | 59 |
| atualidades | 41 | 0 | 7 | 0 | 57 |
| logistica | 54 | 0 | 1 | 0 | 57 |
| etica_servico_publico | 0 | 13 | 41 | 0 | 54 |
| redacao_oficial | 0 | 2 | 52 | 0 | 54 |
| ingles | 18 | 0 | 1 | 0 | 53 |
| computacao_nuvem | 28 | 0 | 0 | 0 | 40 |
| dir_empresarial | 0 | 32 | 8 | 0 | 40 |
| educacao_inclusiva | 0 | 32 | 8 | 0 | 40 |
| gestao_escolar | 0 | 37 | 3 | 0 | 40 |
| legislacao_especifica | 0 | 36 | 4 | 0 | 40 |
| redacao | 40 | 0 | 0 | 0 | 40 |
| dir_constitucional | 0 | 30 | 1 | 0 | 31 |
| dir_administrativo | 0 | 31 | 0 | 0 | 31 |
| dir_civil | 0 | 20 | 1 | 0 | 21 |
| licitacoes_contratos | 0 | 18 | 0 | 0 | 18 |
