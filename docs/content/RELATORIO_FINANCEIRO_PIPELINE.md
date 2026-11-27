# Relatório financeiro do pipeline (gerado por orquestrador.py relatorio)

Gerado em 2026-11-27T18:03:00. Modelo claude-sonnet-5-5, effort medium. Valores = `total_cost_usd` informado pelo Claude (não é fatura; confira o Console).

- Gasto registrado acumulado: **US$ 49.4222** · no mês 2026-11: US$ 49.4222
- Tarefas por estado: {'concluida': 328, 'sem_itens_elegiveis': 15, 'falha': 5, 'pendente': 164}

| Lote | custo US$ | autoria (linhas em tarefas concluídas) | eventos de validação (linhas das tarefas cega/revisão) | questões únicas com resolução cega | **publicáveis** | revisão especializada pendente | em andamento | rejeitadas | US$/publicável |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| lote-0001 | 0.1878 | 0 | 20 | 297 | 177 | 89 | 0 | 39 | 0.0011 |
| lote-0002 | 15.7224 | 8 | 1320 | 665 | 333 | 135 | 23 | 324 | 0.0472 |
| lote-0003 | 0.3247 | 0 | 99 | 49 | 41 | 0 | 0 | 9 | 0.0079 |
| lote-0004 | 0.3471 | 0 | 100 | 50 | 38 | 0 | 0 | 12 | 0.0091 |
| lote-0005 | 32.8401 | 960 | 1920 | 916 | 304 | 171 | 157 | 641 | 0.1080 |
| lote-0006 | 0.0000 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | n/d |

Observações: **publicável** é o único critério de aprovação (igual a COBERTURA.md). `revisao_especializada_pendente` NÃO é aprovação (exige revisor humano). 'Eventos de validação' contam linhas processadas por tarefas de validação (uma questão pode ter vários eventos); 'únicas' conta questões distintas. Autoria concluída ≠ validada. Reescritas não contam como novas.
Estimativa vs. real por tarefa: `orq/fila.json` (estimativa_usd × consumo.custo_usd) — use para calibrar `fator_orcamento_tarefa`.
