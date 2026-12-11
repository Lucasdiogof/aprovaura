# Praticar → Matéria → Conteúdo → Questões: arquitetura para 400 mil a 1 milhão de questões

Branch `feat/practice-performance-and-scalability` (base `4112c3bf`). **Nada foi aplicado em produção.**
Medições: `docs/perf/baseline_prod_antes.json` (produção, somente leitura) e `docs/perf/escala_local.json` (banco local, conteúdo real multiplicado).

## 1. Arquitetura anterior e gargalos

| Etapa | Antes | Custo |
|---|---|---|
| Praticar (abrir) | 3× `content_category_subjects` + `my_subject_activity` (4 requisições) | cada uma varre `servable_questions ⨝ catalog_nodes` (O(questões)) |
| Matéria / subtema | `catalog_children` e **depois** `catalog_node_progress_by_category` (2 idas sequenciais) | árvore recursiva + contagem por questão a cada abertura |
| Resolução | `get_catalog_questions` devolve o tópico **inteiro** (555 questões ≈ 378 KB) | payload e tempo O(tamanho do tópico); o cubit guarda tudo |
| Contadores | calculados na leitura | nenhum agregado |

Em produção hoje (16,5 mil questões) tudo é rápido (Praticar ≈ 70 ms por objetivo, filhos ≈ 25 ms, progresso ≈ 75 ms, deck de 557 ≈ 16–36 ms). O problema é estrutural: custo O(N) por abertura de tela, duas idas ao servidor e download do tópico inteiro. `pg_stat_statements` já registrou versões antigas do progresso com média de 14,6 s e `content_category_subjects` com máximo de 5,9 s.

## 2. Arquitetura nova

```
questions / categories / provenance / quality_flags / catalog_nodes
        │  (triggers de COMANDO só marcam nós; 1 recontagem por commit)
        ▼
 app_private.catalog_stats_dirty ──(gatilho adiado no COMMIT)──► catalog_node_question_stats
                                                                  catalog_subject_question_stats
                                                                  catalog_stats_meta.version
        ▲ leitura (INVOKER, RLS: content_access_ok())
 practice_overview() · catalog_children_overview() · get_catalog_questions_page()
```

### Tabelas (migration `20270110000100`)
- `catalog_node_question_stats (node_id, category, difficulty, five_options, expires_on, question_count)`: contagem **do próprio nó**; descendentes são somados na leitura (árvore pequena: ≤ 1 mil nós, profundidade 5). `category` = `all` ou a categoria; questão em várias categorias conta uma vez em cada; **sem categoria conta em `enem` e `vestibular`** (regra de compatibilidade). Nunca se somam categorias.
- `catalog_subject_question_stats`: o mesmo por matéria (alimenta o Praticar).
- `catalog_stats_meta.version`: sobe a cada recontagem; chave de revalidação do cache do app.
- Dimensões **decididas na leitura**, para não exigir recontagem: `five_options` (cabeçalho `x-aura-options-max`) e `expires_on` (virada de dia). Fora da contagem (recontados por trigger): `em_revisao`/`aposentada` e quarentena.
- Progresso do usuário **não** tem agregado: é esparso, calculado a partir das linhas do próprio usuário em `user_question_progress` (sem pré-criar usuário×nó; seguro para repetição, offline reenviado, vários dispositivos e correção administrativa, pois a fonte de verdade continua sendo a linha idempotente).

### Atualização dos contadores
Triggers de comando (com tabelas de transição) em `questions`, `question_categories`, `question_provenance`, `question_quality_flags` e `catalog_nodes` apenas **marcam** nós/matérias. Um gatilho de constraint `DEFERRABLE INITIALLY DEFERRED` roda no COMMIT, serializado por `pg_advisory_xact_lock`, e recalcula os nós marcados com a **mesma consulta** usada para verificar (`app_private.catalog_stats_expected`). Importação em lote de 3.000 questões = 1 recontagem. Falha na recontagem **não derruba** a importação: o erro vai a `catalog_stats_meta.last_error`, o nó permanece marcado e a próxima transação (ou `catalog_stats_rebuild_all()`) repara.
Operação: `select * from catalog_stats_verify()` (service_role; vazio = íntegro) e `select app_private.catalog_stats_rebuild_all()`. `TRUNCATE` não é coberto (rodar o rebuild).

### RPCs (migration `20270110000200`, todas `SECURITY INVOKER`, `auth.uid()` interno, sem `user_id` de entrada)
- `practice_overview()` → `{version, subjects:{enem|vestibular|concurso:[{subject,count}]}, activity:{cat:[{subject,answered,last}]}}`. Substitui 4 requisições.
- `catalog_children_overview(p_subject, p_parent, p_locale, p_category, p_difficulty)` → filhos + `total` + `completed` + `content_version`. Substitui 2 idas sequenciais. Mesma regra de visibilidade das RPCs antigas (categoria; dificuldade manual do nó ou subárvore com a dificuldade).
- `get_catalog_questions_page(node, difficulty, locale, category, after_order, after_id, limit=20)` → mesmas colunas de `get_catalog_questions` + `order_index` e `total_count` (dos contadores). Cursor por `(order_index, id)` (há 329 empates de `order_index`); sem OFFSET; índice novo `questions_node_order_id_idx`.
- As RPCs antigas **não foram alteradas** (apps publicados continuam funcionando).

### Cliente
- `SubjectCatalogRepositoryImpl`: `practice_overview` primeiro (1 requisição); troca de objetivo sai da memória; cai no caminho antigo se a RPC não existir (`PGRST202`/`42883`) ou não responder um `Map`.
- `CatalogCubit`/`CatalogRepositoryImpl.getOverview`: lista + progresso em 1 chamada; o cache público guarda **só** os campos do nó (progresso é por usuário, vai para a chave do usuário); fallback para o caminho de 2 etapas.
- `QuestionRepositoryImpl.getQuestionPage` + `MultipleChoiceCubit`: 1º bloco de 20, **pré-busca** quando restam ≤ 5 (uma requisição por vez), espera se a pessoa chegar antes, tela mostra `N de TOTAL` com o total do servidor, embaralhamento das alternativas por questão mantido, ordem das questões idêntica à anterior. Ao chegar o último bloco, o deck completo é gravado na mesma chave/limite (`writeBounded`, 40 decks) usada offline. Um tópico de 555 questões continua sendo uma sessão de 555.

## 3. Compatibilidade e segurança
- Aditivo: nenhuma tabela, view ou RPC existente alterada. Rollbacks em `supabase/rollbacks/20270110000{100,200}_*.down.sql` (testados no banco local: reverter e reaplicar).
- Tabelas de contagem: RLS com `content_access_ok()`; `anon`/`authenticated` só têm SELECT; fila `app_private.catalog_stats_dirty` e funções de manutenção sem EXECUTE para clientes; `catalog_stats_verify` só `service_role`.
- Cabeçalho de 5 alternativas, cota/entitlement (`content_access_ok`), quarentena, revisão e validade preservados (verificado por `tool/perf/equivalence_check.py`).
- `practice_overview` não é concedida a `anon` (a atividade depende de `auth.uid()`).

## 4. Verificação (todas contra Postgres local com o conteúdo real copiado; nada em produção)
- `tool/perf/equivalence_check.py`: antigo × novo, como `authenticated`, com e sem cabeçalho de 5 alternativas, usuários com 3.000/120/0 respostas — Praticar (3 objetivos + atividade), 1.920 combinações de filhos (categoria × dificuldade × nó) incluindo `completed`, 1.820 decks (conjunto, ordem, tradução `en`, `total_count`). **0 divergências.**
- `tool/perf/stats_triggers_check.py`: publicar/excluir/mover, categoria, dificuldade, 5 alternativas, quarentena e reativação, revisão/aposentadoria, validade, troca de matéria, exclusão de nó, lote (1 recontagem), várias instruções por transação, rollback, idempotência do rebuild, 8 sessões concorrentes, falha isolada com recuperação, e acesso negado a `authenticated`.
- Flutter: testes de repositório (overview, páginas, offline, fallback), cubits (lista+progresso numa chamada, paginação, prefetch único, espera, retentativa, total exato, múltiplo exato de 20) e regressão das telas.

## 5. Resultados (ver `escala_local.json`)
Tempo de servidor (mediana, ms, Postgres local com o conteúdo real multiplicado; usuário com até 50 mil respostas; contadores sempre com 0 divergências):

| Questões | Praticar novo (1 chamada) | Filhos+progresso novo (1 chamada) | 1º bloco de 20 (payload) | Deck inteiro do maior tópico antigo (questões / payload) |
|---|---|---|---|---|
| 17 mil | 1,2 | 1,8 | 10 (12 KB) | 55 (555 / 378 KB) |
| 51 mil | 1,1 | 2,1 | 12 (12 KB) | 70 (1.669 / 1,1 MB) |
| 102 mil | 1,2 | 2,7 | 82* (12 KB) | 103 (3.340 / 2,3 MB) |
| 204 mil | 1,3 | 3,4 | 15 (12 KB) | 126 (6.682 / 4,6 MB) |
| 409 mil | 2,3 | 2,5 | 17 (12 KB) | 154 (13.366 / 9,2 MB) |
| 1,0 mi | 1,2 | 2,2 | 24 (12 KB) | 256 (32.861 / 22,6 MB) |

\* ruído isolado (a repetição seguinte no mesmo ponto ficou em 75 e a página após o cursor em 75; demais pontos 10–24 ms) — não investigado.
Reconstrução completa dos contadores: 0,4 s (51 mil) · 2,4 s (204 mil) · 8,5 s (409 mil e 1 mi). Carga de 1 mi de questões clonadas: 66 s.

**As RPCs novas ficam planas (1–3 ms) e o payload do bloco é constante (≈12 KB); o deck antigo cresce linearmente (22 MB a 1 mi de questões em um único tópico, cenário extremo por multiplicação).**

**Limite desta medição:** as colunas das RPCs *antigas* de Praticar/progresso (obtidas nesta mesma execução) não são confiáveis e **não** são citadas como "antes": no ponto de 17 mil registraram 1,4 s e 120 s (estouro) contra 12–16 ms na medição limpa anterior (`baseline_prod_antes.json`: produção, Praticar ≈ 70 ms/objetivo, progresso ≈ 75 ms), indicando plano instável por estatísticas desatualizadas após cargas em lote no banco local, não o custo real da função. Para o "antes", valem a produção (`baseline_prod_antes.json`) e o histórico do `pg_stat_statements` (progresso antigo: média 14,6 s, máx. 64 s). Comparação antigo × novo em **escala** precisa ser repetida com `ANALYZE` entre as etapas (`scale_bench.py` já faz após a carga, mas não após o `heavy_user` da etapa seguinte).
Tempos de cliente (≤ 50/100 ms com cache) dependem do aparelho e não foram medidos.

## 6. Implantação (somente com autorização)
1. Aplicar `20270110000100` (cria tabelas, triggers, faz o backfill e **verifica**): `select * from catalog_stats_verify();` deve ser vazio e `catalog_stats_meta.last_error` nulo.
2. Aplicar `20270110000200` (RPCs + índice). O índice `questions_node_order_id_idx` é criado sem `CONCURRENTLY` (a tabela tem 17 mil linhas, lock de milissegundos); em volume maior criar antes, fora da migration, com `CREATE INDEX CONCURRENTLY`.
3. Publicar o app. 4. Monitorar `pg_stat_statements` das 3 RPCs novas, `catalog_stats_meta.last_error` e `catalog_stats_verify()` periodicamente.
5. Só depois (e com autorização) considerar descontinuar as RPCs antigas e o índice `questions_catalog_node_idx` (coberto pelo novo).
**Rollback:** reverter o app não exige nada no banco; para o banco, aplicar `20270110000200.down.sql` e depois `20270110000100.down.sql`.

## 7. Limites e não verificado
- Latências de rede/dispositivo real (≤ 50/100 ms com cache) não foram medidas em aparelho; a medição de servidor é do Postgres local (32 CPUs), não do plano do Supabase.
- Dados sintéticos multiplicam o conteúdo real (mesmos nós/categorias); não modelam novos nós nem tópicos de milhares de questões distintas além do multiplicado.
- Cache SWR do Praticar usa o TTL já existente; não foi criado um cache por cursor das páginas (o deck completo é salvo ao terminar a leitura).
- Auditoria de renderização Flutter (IntrinsicHeight/sombras/shaders) e prefetch consciente de conexão/memória: **não executados** nesta etapa.
- `CREATE INDEX CONCURRENTLY`/pg_cron não habilitados.
