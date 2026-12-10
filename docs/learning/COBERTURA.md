# Cobertura de Teoria (gerado por `tool/content/learning/build_theory_seed.py`)

Gerado em 2026-12-10 a partir de `tool/content/batches/lote-*/autoria/*teoria*.jsonl` (versao corrigida mais recente) e de `catalog_nodes` (banco (SELECT readonly)). Nenhuma ficha esta publicada no banco; nenhuma foi aprovada por humano.

## Resumo

- Fichas normalizadas: **260** (idioma pt-BR; sem en/es).
- Fichas com `catalog_node_id`: **258**; sem no: **2** (fora do seed publicavel).
- Elegiveis para publicar (parecer IA aprovado, sem revisao humana pendente, com referencia, com no): **77**.
- Materias no catalogo: **82**; com alguma ficha: **75**; com ficha elegivel: **38**; sem ficha: **7**.
- Nos do catalogo: **998** (894 folhas, 104 intermediarios/raizes).

## Estado de publicabilidade

| publicabilidade | review_state | fichas |
|---|---|---:|
| rascunho | rascunho | 94 |
| revisao_humana_pendente | revisao_humana_pendente | 89 |
| elegivel_publicar | revisada_ia | 77 |

Motivos (uma ficha pode ter varios):

| motivo | fichas |
|---|---:|
| requer_revisao_humana | 97 |
| sem_referencia | 68 |
| verificar_fonte | 44 |
| curta | 18 |
| parecer_ia_ajustar | 8 |
| sem_catalog_node | 2 |

## Por tipo

| tipo | total | elegiveis | revisao humana | rascunho |
|---|---:|---:|---:|---:|
| ficha | 170 | 68 | 77 | 25 |
| resumo | 30 | 3 | 5 | 22 |
| exemplo_resolvido | 30 | 6 | 4 | 20 |
| erros_comuns | 30 | 0 | 3 | 27 |

## Por idioma

| idioma | fichas |
|---|---:|
| pt-BR | 260 |
| en | 0 |
| es | 0 |

Nao existe traducao de ficha (en/es). O fallback pt-BR do contrato cobre a lacuna.

## Por lote

| lote | fichas | elegiveis |
|---|---:|---:|
| lote-0001 | 8 | 4 |
| lote-0002 | 45 | 27 |
| lote-0005 | 72 | 19 |
| lote-0006 | 135 | 27 |

## Topicos (nos folha) com e sem teoria

`list_theory_sheets` devolve o no e seus descendentes; por isso uma ficha em no intermediario cobre as folhas abaixo dele.

| criterio | todas as fichas | so elegiveis |
|---|---:|---:|
| folhas com ficha direta | 196 | 70 |
| folhas cobertas so por ficha de ancestral | 0 | 0 |
| folhas sem teoria | 698 | 824 |
| total de folhas | 894 | 894 |

Onde as fichas se ligaram: folha: 258. Lista de fichas ligadas a no nao folha em `out/pendencias.json` (`no_nao_folha`).

## Materias: com e sem teoria

| materia | folhas | fichas | elegiveis | folhas c/ ficha direta | folhas cobertas via ancestral (todas) | folhas cobertas (so elegiveis) |
|---|---:|---:|---:|---:|---:|---:|
| adm_geral | 6 | 1 | 1 | 1 | 0 | 1 |
| adm_materiais | 3 | 3 | 0 | 3 | 0 | 0 |
| adm_publica | 4 | 9 | 0 | 4 | 0 | 0 |
| afo | 7 | 1 | 0 | 1 | 0 | 0 |
| arquitetura_computadores | 3 | 4 | 1 | 3 | 0 | 1 |
| arquivologia | 3 | 1 | 0 | 1 | 0 | 0 |
| artes | 20 | 9 | 0 | 7 | 0 | 0 |
| atualidades | 5 | 1 | 1 | 1 | 0 | 1 |
| auditoria | 5 | 3 | 0 | 3 | 0 | 0 |
| banco_dados | 6 | 1 | 1 | 1 | 0 | 1 |
| biologia | 71 | 1 | 1 | 1 | 0 | 1 |
| ciencia_dados_ia | 3 | 3 | 2 | 3 | 0 | 2 |
| computacao_nuvem | 2 | 4 | 3 | 2 | 0 | 2 |
| conhecimentos_bancarios | 4 | 3 | 0 | 3 | 0 | 0 |
| contabilidade_custos | 4 | 3 | 0 | 3 | 0 | 0 |
| contabilidade_geral | 6 | 1 | 1 | 1 | 0 | 1 |
| contabilidade_publica | 5 | 1 | 0 | 1 | 0 | 0 |
| criminologia | 16 | 0 | 0 | 0 | 0 | 0 |
| didatica | 3 | 9 | 0 | 3 | 0 | 0 |
| dir_administrativo | 10 | 1 | 0 | 1 | 0 | 0 |
| dir_ambiental | 5 | 9 | 0 | 5 | 0 | 0 |
| dir_civil | 8 | 1 | 0 | 1 | 0 | 0 |
| dir_constitucional | 10 | 2 | 0 | 2 | 0 | 0 |
| dir_consumidor | 4 | 9 | 1 | 4 | 0 | 1 |
| dir_eleitoral | 5 | 3 | 0 | 3 | 0 | 0 |
| dir_empresarial | 5 | 3 | 0 | 3 | 0 | 0 |
| dir_financeiro | 19 | 0 | 0 | 0 | 0 | 0 |
| dir_internacional_publico | 3 | 3 | 0 | 3 | 0 | 0 |
| dir_militar | 15 | 0 | 0 | 0 | 0 | 0 |
| dir_penal | 8 | 1 | 0 | 1 | 0 | 0 |
| dir_previdenciario | 5 | 3 | 0 | 3 | 0 | 0 |
| dir_proc_civil | 8 | 1 | 0 | 1 | 0 | 0 |
| dir_proc_penal | 7 | 1 | 0 | 1 | 0 | 0 |
| dir_proc_trabalho | 6 | 3 | 0 | 3 | 0 | 0 |
| dir_trabalho | 7 | 1 | 0 | 1 | 0 | 0 |
| dir_tributario | 7 | 1 | 0 | 1 | 0 | 0 |
| direitos_humanos | 5 | 9 | 0 | 5 | 0 | 0 |
| economia | 8 | 10 | 3 | 8 | 0 | 2 |
| educacao_financeira | 6 | 10 | 2 | 6 | 0 | 2 |
| educacao_fisica | 20 | 9 | 0 | 7 | 0 | 0 |
| educacao_inclusiva | 2 | 3 | 0 | 2 | 0 | 0 |
| engenharia_software | 5 | 3 | 3 | 3 | 0 | 3 |
| espanhol | 20 | 1 | 1 | 1 | 0 | 1 |
| estatistica | 8 | 3 | 3 | 3 | 0 | 3 |
| etica_empresarial | 9 | 0 | 0 | 0 | 0 | 0 |
| etica_servico_publico | 3 | 1 | 0 | 1 | 0 | 0 |
| filosofia | 20 | 10 | 7 | 9 | 0 | 6 |
| fisica | 35 | 1 | 1 | 1 | 0 | 1 |
| geografia | 118 | 1 | 1 | 1 | 0 | 1 |
| gestao_escolar | 2 | 3 | 0 | 2 | 0 | 0 |
| gestao_pessoas | 5 | 9 | 3 | 5 | 0 | 3 |
| gestao_processos_qualidade | 3 | 3 | 0 | 3 | 0 | 0 |
| gestao_projetos | 4 | 10 | 3 | 4 | 0 | 2 |
| governanca_controle | 4 | 10 | 1 | 4 | 0 | 1 |
| governanca_ti | 3 | 3 | 0 | 3 | 0 | 0 |
| historia | 26 | 1 | 1 | 1 | 0 | 1 |
| informatica | 7 | 2 | 1 | 2 | 0 | 1 |
| ingles | 20 | 1 | 1 | 1 | 0 | 1 |
| legislacao_educacional | 3 | 1 | 0 | 1 | 0 | 0 |
| legislacao_especifica | 3 | 3 | 0 | 2 | 0 | 0 |
| licitacoes_contratos | 6 | 1 | 0 | 1 | 0 | 0 |
| literatura | 20 | 9 | 5 | 8 | 0 | 5 |
| logica_programacao | 6 | 1 | 1 | 1 | 0 | 1 |
| logistica | 3 | 3 | 3 | 3 | 0 | 3 |
| marketing | 12 | 0 | 0 | 0 | 0 | 0 |
| matematica | 36 | 2 | 2 | 2 | 0 | 2 |
| matematica_financeira | 8 | 2 | 2 | 2 | 0 | 2 |
| pedagogia | 5 | 1 | 1 | 1 | 0 | 1 |
| politica_comparada | 10 | 0 | 0 | 0 | 0 | 0 |
| politicas_publicas | 3 | 3 | 3 | 3 | 0 | 3 |
| portugues | 25 | 1 | 1 | 1 | 0 | 1 |
| psicologia | 12 | 0 | 0 | 0 | 0 | 0 |
| psicologia_educacao | 2 | 3 | 3 | 2 | 0 | 2 |
| quimica | 41 | 1 | 1 | 1 | 0 | 1 |
| raciocinio_logico | 8 | 3 | 2 | 3 | 0 | 2 |
| redacao | 10 | 3 | 0 | 1 | 0 | 0 |
| redacao_oficial | 2 | 1 | 0 | 1 | 0 | 0 |
| redes | 5 | 1 | 1 | 1 | 0 | 1 |
| saude_publica_sus | 3 | 3 | 0 | 3 | 0 | 0 |
| seguranca_informacao | 6 | 2 | 1 | 2 | 0 | 1 |
| sistemas_operacionais | 4 | 4 | 3 | 3 | 0 | 3 |
| sociologia | 20 | 9 | 5 | 7 | 0 | 3 |

Materias **sem nenhuma ficha** (7): criminologia, dir_financeiro, dir_militar, etica_empresarial, marketing, politica_comparada, psicologia.

Materias com fichas mas **nenhuma elegivel** (37): adm_materiais, adm_publica, afo, arquivologia, artes, auditoria, conhecimentos_bancarios, contabilidade_custos, contabilidade_publica, didatica, dir_administrativo, dir_ambiental, dir_civil, dir_constitucional, dir_eleitoral, dir_empresarial, dir_internacional_publico, dir_penal, dir_previdenciario, dir_proc_civil, dir_proc_penal, dir_proc_trabalho, dir_trabalho, dir_tributario, direitos_humanos, educacao_fisica, educacao_inclusiva, etica_servico_publico, gestao_escolar, gestao_processos_qualidade, governanca_ti, legislacao_educacional, legislacao_especifica, licitacoes_contratos, redacao, redacao_oficial, saude_publica_sus.

## Fichas que precisam de atualizacao (vigencia)

Politica adotada (convencao deste pipeline, nao do contrato): ficha normativa (referencia a Planalto/ONU-OEA ou 4+ citacoes de lei/art.) vence 365 dias apos `reference_date`; atualidades, 180 dias. Todas tem `reference_date` 2026-11-27, logo nenhuma venceu em 2026-12-10.

- Fichas com `expires_at`: **82** (normas: 81; atualidades: 1).
- Com afirmacoes de vigencia a conferir (`verificar_fonte` preenchido): **35**.
- Vencidas hoje: **0**; primeiro vencimento: **2027-05-26** (atualidades) / demais a partir de 2027-11-27.

Lista nominal em `out/pendencias.json` (`atualizacao_vigencia`).

