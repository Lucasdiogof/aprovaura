# Auditoria das rejeições (somente leitura, 2026-11-27)

Total rejeitadas: **1049** (lote-0001: 39, lote-0002: 333, lote-0003: 9, lote-0004: 12, lote-0005: 656). Nada foi reaprovado: é só triagem; reaprovar exige reprocessar pelos gates. Dados item a item: `tool/content/state/auditoria_rejeicoes.json` (gerado por `tool/content/api/auditoria/classificar.py`).

## Causa primária

| categoria | n |
|---|---|
| fonte_nao_verificada | 386 |
| dificuldade_inflada | 220 |
| distratores_inadequados | 97 |
| vies_alternativa_mais_longa | 86 |
| enchimento_artificial | 59 |
| topico_inexistente | 43 |
| schema | 34 |
| outros | 33 |
| referencia_normativa_incorreta | 21 |
| explicacao_insuficiente | 18 |
| gabarito_ambiguidade | 16 |
| problema_conceitual | 11 |
| duplicidade | 11 |
| explicacao_posicional | 8 |
| fonte_nao_cadastrada | 6 |

## Recuperabilidade

| grupo | n | significado |
|---|---|---|
| deterministico | 358 | ajuste local, sem IA e sem alterar gabarito/significado |
| ia_especializada | 640 | tarefa de reescrita/verificação por agente; nova validação independente se o sentido mudar |
| humano | 38 | gabarito/ambiguidade/citação normativa: decisão de pessoa |
| descartavel | 13 | duplicata ou rejeitada pelo revisor |

Não descartáveis com resolução independente correta já registrada: **940**.

## As 386 rejeições de `verificacao_fontes`

Todas têm parecer pedagógico **aprovado**; foram barradas só por `fonte_verificada != true` em matéria normativa.

| subcausa | n | diagnóstico |
|---|---|---|
| sem_ferramenta_de_consulta | 219 | AUSÊNCIA DE FERRAMENTA: `revisao_pedagogica` roda com `web=False`; o revisor declarou conferir "de memória". Resultado honesto, mas o gate era inatingível naquela tarefa. |
| verificacao_posterior_true_nao_ingerida | 134 | ERRO DE CLASSIFICAÇÃO DO PIPELINE: a tarefa `revisao_fontes` (WebFetch no Planalto) gravou `fonte_verificada=true` em `revisao_reforcada/`, mas `ingest-review` só lê `revisao/`. |
| verificacao_posterior_inconclusiva | 31 | Verificação web feita com resultado `null` (fonte genérica/especialista pendente). |
| nao_verificada_sem_nota | 1 | Sem nota esclarecedora. |
| verificacao_negativa | 1 | VERIFICAÇÃO NEGATIVA real (citação não confere). |

Outros fatores: `planalto-lei11101` (e outras fontes citadas sem cadastro) não está em `sources.json` (6 rejeições estruturais); `manual-redacao-presidencia`, `conarq`, `stn-mcasp`, `bancas-programas` não são `texto_oficial` (aviso). Esta auditoria não marcou nenhuma fonte como verificada.

## Matérias com mais rejeições

| matéria | rejeitadas / total |
|---|---|
| dir_eleitoral | 40 / 40 |
| dir_empresarial | 40 / 40 |
| dir_internacional_publico | 40 / 40 |
| dir_previdenciario | 40 / 40 |
| dir_proc_trabalho | 40 / 40 |
| educacao_inclusiva | 40 / 40 |
| gestao_escolar | 40 / 40 |
| legislacao_especifica | 40 / 40 |
| redacao | 40 / 40 |
| saude_publica_sus | 40 / 40 |
| governanca_ti | 31 / 40 |
| matematica | 25 / 127 |
| gestao_processos_qualidade | 24 / 40 |
| dir_constitucional | 22 / 31 |
| politicas_publicas | 22 / 40 |
| computacao_nuvem | 21 / 40 |
| engenharia_software | 21 / 40 |
| dir_administrativo | 20 / 31 |
| arquitetura_computadores | 19 / 40 |
| psicologia_educacao | 19 / 40 |
| arquivologia | 17 / 19 |
| sistemas_operacionais | 17 / 40 |
| afo | 16 / 20 |
| dir_penal | 15 / 23 |
| dir_civil | 15 / 21 |
| adm_materiais | 15 / 40 |
| logistica | 15 / 40 |
| dir_proc_civil | 14 / 20 |
| contabilidade_publica | 14 / 18 |
| dir_tributario | 14 / 21 |

Matérias 100% rejeitadas: dir_eleitoral, dir_empresarial, dir_internacional_publico, dir_previdenciario, dir_proc_trabalho, educacao_inclusiva, gestao_escolar, legislacao_especifica, redacao, saude_publica_sus
