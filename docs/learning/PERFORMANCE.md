# Performance — RPCs de Teoria e Trilhas

Medido em 10/12/2026 em Postgres 17 (imagem `postgres:17`, Docker Desktop no Windows, `shared_buffers=512MB`, `work_mem=16MB`), banco descartável montado por `run_migrations.py` com todas as migrations. **Não é o Supabase de produção** e não inclui PostgREST/rede: os números são só o tempo do banco, com cache quente.

Reproduzir:
```
cd supabase/tests/local
PGTEST_CONTAINER=<c> python run_migrations.py
PGTEST_CONTAINER=<c> python perf_learning_seed.py --seed                       # 16,6k (padrao)
PGTEST_CONTAINER=<c> python perf_learning_seed.py --seed --servable 20000 --sheets 300   # 20k
PGTEST_CONTAINER=<c> python perf_learning_seed.py --plans                      # EXPLAIN (ANALYZE, BUFFERS) de cada RPC
PGTEST_CONTAINER=<c> python perf_learning_seed.py --bench --runs 50      # tabela p50/p95/min
```
(`perf_learning_seed.py` fica fora do `run_all_tests.py`; planos aninhados capturados com `auto_explain` (`log_analyze`, `log_buffers`, `log_nested_statements`).)

## Volume usado
| Item | Quantidade |
|---|---|
| catalog_nodes | 998 em 82 matérias (estrutura real de `tool/content/learning/out/catalog_nodes_cache.json`) |
| questões | 16.600 (30% com 5 alternativas; 92% com categoria) |
| fora de `servable_questions` | 1.023 (quarentena 3% + aposentadas 3%) |
| fichas | 261 (226 publicadas; 70% com categoria; ~50% com tradução en/es) |
| trilhas | 15 publicadas × 10 etapas (+1 rascunho), 1–2 nós raiz por etapa, até 3 fichas por etapa |
| usuários | 5.000 com trial ativo e **gate comercial ligado** |
| `user_question_progress` | 1.004.018 (~200 por usuário) |
| `user_theory_progress` | 80.000 (16/usuário; 75% lidas, resto só aberta) |
| favoritos / matrículas / marcos | 16.095 / 4.437 / 11.590 |

Usuário medido: o mais "pesado" matriculado numa trilha aberta de 10 etapas (~200 respostas, fichas lidas e abertas). Cabeçalho `x-aura-options-max: 5` (app atual).

## Resultado final (ms, 50 execuções após aquecimento; 3 sessões)
| RPC | p50 (faixa nas 3 sessões) | p95 típico | antes das correções (p50) |
|---|---|---|---|
| list_theory_sheets por matéria | 0,73–0,78 | 1,0 | 0,95 |
| list_theory_sheets por nó raiz (+descendentes) | 0,87–0,90 | 1,1 | 1,00 |
| list_theory_sheets nó + categoria + en | 0,88–1,05 | 1,2 | 1,05 |
| list_theory_sheets sem filtro (226 fichas) | 1,63–1,86 | 1,9–2,3 | 4,70 |
| get_theory_sheet | 3,76–4,02 | 4,2–5,2 | 3,77 |
| get_theory_sheet (categoria enem) | 3,83–4,32 | 4,3–4,9 | 9,80 |
| list_learning_tracks | 0,83–0,94 | 1,0 | 0,82 |
| get_learning_track (10 etapas) | 9,2–11,2 (7,4–7,5 isolado) | 11–14 | 16,60 |
| get_learning_track (10 etapas, enem) | 9,8–11,0 | 12–15 | 16,73 |
| get_continue_learning | 10,3–13,5 | 12–16 | 17,67 |
| start_learning_track | 0,05 | 0,1 | 0,05 |
| mark_theory_read | 0,26–0,31 | 0,4–0,5 | 0,31 |
| set_theory_favorite | 0,21–0,27 | 0,3 | 0,23 |
| touch_theory_sheet | 0,24–0,30 | 0,3–0,4 | (nova) |
| record_track_step_progress (theory_done) | 5,4–6,3 | 5,6–7,3 | 15,97 |

Primeira chamada da sessão (planejamento a frio): ~14 ms em `get_learning_track`. Houve sessões isoladas com p50 ~15–17 ms em `get_learning_track`/`get_continue_learning` (mesmo plano; atribuído a ruído do host Docker/Windows — repetido isoladamente, 4 sessões deram 7,4–7,5 ms).

## Gargalos encontrados e correções (na própria migration, ainda não aplicada)
1. **Prática da etapa fazia seq scan em todas as questões** (`learning_step_practice`): `catalog_subtree` tinha a estimativa padrão de 1.000 linhas, então o planner varria `questions` inteira (16.600 linhas, 10.758 descartadas) e materializava todas as categorias (14.311 ids) para `IN`/`NOT IN`. Correção: `rows 30` em `app_private.catalog_subtree` e `EXISTS` por questão em `question_categories` (usa a PK). Plano novo: Bitmap Index Scan em `questions_node_difficulty_idx` por nó (48 nós → 276 questões) e Index Only Scan nas categorias. Efeito: `get_learning_track` 16,6 → ~9 ms, `record_track_step_progress` 16 → 5,5 ms, `get_continue_learning` 17,7 → ~10 ms.
2. **`get_theory_sheet` com categoria**: mesmo padrão `IN`/`NOT IN` na contagem de questões → `EXISTS`. 9,8 → 3,9 ms.
3. **`list_theory_sheets` sem filtro**: com parâmetros genéricos o planner estimava 1 ficha e fazia Nested Loop com seq scan em `catalog_nodes` por ficha (109.784 linhas descartadas). O título do nó virou subconsulta por PK. 4,7 → 1,7 ms.
4. **`get_continue_learning`** chamava `app_private.learning_steps` duas vezes; agora uma (contagem e etapa escolhida no mesmo agregado).
5. Índice parcial novo `user_theory_progress_open_idx (user_id, last_opened_at desc) where read_at is null and last_opened_at is not null` para o "continuar" por ficha.

## Custo fixo restante (fora do escopo desta feature)
O que sobra nos ~9 ms de `get_learning_track` é quase todo custo herdado do gate compartilhado das questões: `servable_questions` + RLS de `questions`/`question_categories` avaliam `app_private.hidden_question_ids()` (união de quarentena, aposentadas/expiradas e 5 alternativas) ~4 vezes por consulta, ~1,5 ms cada com 1.023 ocultas, e `content_access_ok()` em várias initplans (~0,2–0,4 ms cada). Isso **cresce com o conjunto oculto** (linear). Não foi alterado para não interferir na expansão do banco de questões; se o banco de 20 mil questões aumentar muito o conjunto oculto, o ponto a otimizar é `hidden_question_ids` (ex.: tabela/coluna materializada), não as RPCs de trilha.

## Limitações
- Postgres vanilla 17 em Docker no Windows, não o Supabase gerenciado (hardware, `pg_stat`, extensões e PostgREST diferentes); cache quente; um único cliente (sem concorrência).
- 16.600 questões (volume real atual); 20 mil servíveis medidas na seção 20k abaixo. Pela análise do plano, a prática da etapa escala com as questões dos nós da etapa (índice), não com o total; o custo fixo de `hidden_question_ids` escala com o total oculto.
- Escritas medidas em repetição (idempotentes): a primeira gravação de cada linha custa um pouco mais (insert em vez de update).
- `record_track_step_progress` medido no caminho que recusa (`theory_not_read`, PT422) — percorre o mesmo cálculo de `learning_steps` do caminho de sucesso, sem o insert/`register_activity_completion`.

## Seção 20k (10/12/2026, depois das mudanças de erros/conclusão/disponibilidade)
Mesmo ambiente (Postgres 17 Docker, `shared_buffers=512MB`, `work_mem=16MB`, container descartável `pgtest_learn3`, gate comercial ligado, `x-aura-options-max: 5`).

| Item | 16,6k (acima) | 20k |
|---|---|---|
| questões / **servíveis** | 16.600 / 15.577 | 21.322 / **20.000** |
| fora de `servable_questions` | 1.023 (6,2%) | 1.322 (6,2%: 661 quarentena + 661 aposentadas) |
| catalog_nodes / matérias | 998 / 82 | 998 / 82 |
| fichas (publicadas) | 261 (226) | 348 (**300**) |
| trilhas / etapas | 15 (+1 rascunho) / 150 | 15 (+1 rascunho) / 150 |
| usuários / respostas | 5.000 / 1.004.018 | 5.000 / 1.005.228 |
| user_theory_progress / favoritos / matrículas / marcos | 80.000 / 16.095 / 4.437 / 11.590 | 80.000 / 16.209 / 4.468 / 12.704 |

`perf_learning_seed.py --bench --runs 50`, 3 sessões (p50 faixa; p95 típico) e `--plans` (EXPLAIN ANALYZE, BUFFERS da chamada, 1 execução após aquecimento):

| RPC | p50 20k (3 sessões) | p95 20k | p50 16,6k | EXPLAIN ms | Buffers (shared hit) |
|---|---|---|---|---|---|
| list_theory_sheets por matéria | 0,69–0,71 | 0,8–0,9 | 0,73–0,78 | 1,13 | 449 |
| list_theory_sheets nó raiz (+descendentes) | 0,82–0,91 | 0,9–1,0 | 0,87–0,90 | 1,07 | 406 |
| list_theory_sheets nó + concurso + en | 0,94–1,01 | 1,1 | 0,88–1,05 | 1,10 | 461 |
| list_theory_sheets sem filtro (300 fichas) | 1,92–1,94 | 2,0–2,3 | 1,63–1,86 (226) | 1,88 | 3.321 |
| get_theory_sheet | 4,34–4,55 | 4,7–5,4 | 3,76–4,02 | 4,78 | 573 |
| get_theory_sheet (enem) | 3,99–4,22 | 4,3–4,5 | 3,83–4,32 | 4,63 | 346 |
| list_learning_tracks | 0,93–1,01 | 1,1–1,2 | 0,83–0,94 | 1,10 | 317 |
| get_learning_track (10 etapas) | 7,9–11,9 | 9–13 | 9,2–11,2 | 11,80 | 11.015 |
| get_learning_track (10 etapas, enem) | 10,3–13,4 | 11–15 | 9,8–11,0 | 12,70 | 13.243 |
| get_continue_learning | 9,0–12,3 | 11–14 | 10,3–13,5 | 11,39 | 7.948 |
| **get_learning_availability** (nova) | 0,45–0,49 | 0,6–1,0 | — | 0,55 | 255 |
| **get_learning_availability(enem)** (nova) | 0,77–0,83 | 0,9–1,1 | — | 0,80 | 324 |
| start_learning_track | 0,05 | 0,1 | 0,05 | 0,09 | 12 |
| mark_theory_read | 0,25–0,28 | 0,4–0,5 | 0,26–0,31 | 0,38 | 78 |
| set_theory_favorite | 0,22–0,25 | 0,3 | 0,21–0,27 | 0,31 | 59 |
| touch_theory_sheet | 0,24–0,26 | 0,3 | 0,24–0,30 | 0,36 | 76 |
| record_track_step_progress (theory_done, recusa PT422) | 5,2–5,8 | 5,6–6,0 | 5,4–6,3 | 5,34 | 786 |

Leitura: com +28% de questões servíveis e +33% de fichas publicadas as RPCs ficaram na mesma faixa (variação de sessão do host Docker/Windows é maior que a diferença). Os mais pesados (`get_learning_track`, `get_continue_learning`) seguem ~8–13 ms. `get_learning_availability` < 1 ms (varre só fichas/trilhas publicadas; categoria por PK de `theory_sheet_categories`). `list_theory_sheets` sem filtro cresce com o número de fichas (linear, ~6 µs/ficha).

Onde está o tempo (auto_explain aninhado, `--explain`): em `get_learning_track`, ~13 ms (com overhead de instrumentação) em `app_private.learning_step_practice` (Bitmap Index Scan por nó em `questions`, como em 16,6k) e ~1 ms por avaliação de `app_private.hidden_question_ids()` (4–5 por chamada; cresce com o conjunto oculto, 1.023 → 1.322). O novo `app_private.track_completion` custa ~1,2–2 ms instrumentado (≈0,3 ms real; contagens por índice). **Nenhum gargalo novo**: nada foi alterado na migration por performance nesta rodada; `hidden_question_ids` e as views de questões continuam intocados (pertencem à expansão do banco de questões). Se o conjunto oculto crescer muito, o ponto a otimizar segue sendo `hidden_question_ids` (fora desta feature).
