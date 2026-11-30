# Lote 0022: tópicos vazios + Ética Empresarial do zero (30/11/2026)

> **Atualizacao de 01/12/2026 (conciliacao):** este relatorio descreve o staging de 30/11, anterior a revisao por agentes. Depois dela, 55 dos 56 itens elegiveis deste lote estao em `questions` (46 aprovadas + 9 corrigidas_aprovadas, lotes `acervo-20261201-r001..r005`; revisao por agentes de IA, nao humana); so `etica_empresarial-prod-010` ficou retida (`revisao_humana`). Etica Empresarial: 7 promovidas, 1 retida. Ver `CONCILIACAO_2026-12-01.md`. Onde abaixo se le "nada promovido"/"humana pendente", vale o estado de 30/11.

Autorizado pelo dono nesta rodada (supera a pausa de 30/11 só para este fim). Staging local em `tool/content/batches/lote-0022/` (nada promovido, nenhuma migration, nenhum banco tocado; as 896 pendentes não foram mexidas). Custo externo: zero.

## Resultado por matéria (81 questões autoradas)
| matéria / tópico | autoradas | estado final |
|---|---:|---|
| dir_proc_civil (recursos_civeis) | 9 | 8 revisão especializada humana pendente; 1 rejeitada (reparo aplicado, aguarda nova revisão) |
| dir_tributario (processo_tributario) | 8 | 5 humana pendente; 3 rejeitadas (002 e 006 reparadas/aguardam nova revisão; 004 resolução cega ambígua) |
| dir_trabalho (estabilidades_seguranca) | 9 | 9 humana pendente |
| dir_eleitoral (propaganda_financiamento) | 8 | 7 humana pendente; 1 rejeitada (reparo aplicado, aguarda nova revisão) |
| direitos_humanos (sistema_interamericano) | 8 | 8 humana pendente |
| legislacao_especifica (leis_organicas, LC 35/1979) | 4 | 4 humana pendente |
| redacao_oficial (correspondencia_digital, pronomes_fechos) | 8 | 7 humana pendente; 1 rejeitada (reparo aplicado, aguarda nova revisão) |
| etica_empresarial (9 tópicos, ~3 cada) | 27 | 8 publicáveis (staging, SQL em `export/staging_lote-0022.sql`, não aplicado); 19 rejeitadas pelo revisor (óbvias/distratores fracos) |

Total: 51 em revisão especializada humana pendente, 8 publicáveis, 22 rejeitadas.

## Pipeline aplicado
Autoria por agentes (3 trilhas) com fontes do cache/Planalto → autocheck limpo → ingest/dedupe (0 duplicatas) → resolução cega por 2 agentes independentes → revisão pedagógica independente → verificação de fontes independente (`revisao_reforcada/lote22_fontes.jsonl`, 56 true) → `ingest-fontes`. Fontes novas registradas em `curriculum/sources.json`: `planalto-lei9504`, `planalto-decreto678`, `planalto-lei6830`, `planalto-lc35`.

## Ressalvas
- Validação por IA não é revisão humana: todo o jurídico segue `revisao_especializada_pendente`.
- Reparos aplicados após a revisão (eleitoral-007, proc_civil-009, tributario-002, redacao_oficial-008) ficaram rejeitados no estado até nova revisão independente; não foi simulada. tributario-006: o revisor apontou "parágrafo único", mas o texto vigente do CTN (LC 236/2026) tem §1º no art. 151; conferir na revisão humana.
- Resolvedores admitiram que parte das análises por alternativa foi expandida por script após a recusa por evidência curta; os gabaritos coincidiram.
- Ética empresarial: 19 de 27 rejeitadas repetem o defeito do lote 0021 (óbvias, absolutos); reescrever só com revisão humana de exemplos aprovados. OpenStax não foi conferido pelos resolvedores.
- PNE (legislacao_educacional.pne) não autorado: vigência do plano incerta em 2026. Sem tópicos de PADRAO_EDITORIAL aplicados por módulo (o módulo estava sendo criado em paralelo).
