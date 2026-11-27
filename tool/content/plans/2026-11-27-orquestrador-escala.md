# Plano 2026-11-27 — orquestrador de escala (Sonnet 5.5, effort medium)

## Estado real recuperado (git + estado dos lotes)
| Lote | Estado real |
|---|---|
| lote-0001 | 305 q: 177 publicáveis (staging), 89 revisão humana pendente, 39 rejeitadas. Pendente: revisão independente de `teoria` e `redacao_propostas`. |
| lote-0002 | 655 q: 647 aguardando revisão, 8 rejeitadas no ingest; 13 enchimentos removidos (commit 647bdc3). Pendente: conferência de fontes (6 áreas normativas), reparo das 8, viés natureza_ex (36%), resolução cega, revisão independente. |
| lote-0003 | 50 Matemática: 49 aguardando, 1 rejeitada pelo dedupe (L3-mat50-036: similaridade 0,71 com L1-mat-009, mesma situação "soma 7 ou 11 em dois dados" → rejeição correta, **mantida**). Não commitado (preservado). |
| lote-0004 | 50 Matemática (`mat50c`), já exportadas para resolução cega (`em_revisao`); faltam respostas e revisão. Não commitado (preservado). |
| lote-0005 | a produzir: 24 matérias com 0 questões. |

## Entregue
`tool/content/api/orquestrador.py` (+ `test_orquestrador.py`, 14 testes sem API) e fila semeada (`api/orq/fila.json`, 145 tarefas). Prioridades: P1 lote-0002 → P2 lotes 0003/0004/0001 → P3 lote-0005 (matérias vazias) → `expandir` (menor cobertura). P4 (revisão do legado) **não semeada**: ver pendências.

## Limites honestos
- Estimativa (pré-calibração): pipeline completo ≈ US$ 0,02–0,03 por questão → com ~US$ 72 efetivos cabem **~2,5–3,5 mil questões novas validadas**, não 20 mil. Meta de 20 mil exige mais verba ou lotes menores de validação; recalibrar após a 1ª rodada (`fator_orcamento_tarefa`).
- `--max-budget-usd` é checado entre turnos; o teto real vem de reserva antecipada + margem + HALT.
- Elegibilidade dos créditos para `claude -p` com ANTHROPIC_API_KEY e o saldo de US$ 0,02 **não foram verificados** (só o Console mostra) → execução bloqueada até o dono preencher `orq/AUTORIZADO` e `consumo_externo_usd`.
