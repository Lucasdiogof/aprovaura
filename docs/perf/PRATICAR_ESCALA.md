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

### Tabelas (migration `20270111000100`)
- `catalog_node_question_stats (node_id, category, difficulty, five_options, expires_on, question_count)`: contagem **do próprio nó**; descendentes são somados na leitura (árvore pequena: ≤ 1 mil nós, profundidade 5). `category` = `all` ou a categoria; questão em várias categorias conta uma vez em cada; **sem categoria conta em `enem` e `vestibular`** (regra de compatibilidade). Nunca se somam categorias.
- `catalog_subject_question_stats`: o mesmo por matéria (alimenta o Praticar).
- `catalog_stats_meta.version`: sobe a cada recontagem; chave de revalidação do cache do app.
- Dimensões **decididas na leitura**, para não exigir recontagem: `five_options` (cabeçalho `x-aura-options-max`) e `expires_on` (virada de dia). Fora da contagem (recontados por trigger): `em_revisao`/`aposentada` e quarentena.
- Progresso do usuário **não** tem agregado: é esparso, calculado a partir das linhas do próprio usuário em `user_question_progress` (sem pré-criar usuário×nó; seguro para repetição, offline reenviado, vários dispositivos e correção administrativa, pois a fonte de verdade continua sendo a linha idempotente).

### Atualização dos contadores
Triggers de comando (com tabelas de transição) em `questions`, `question_categories`, `question_provenance`, `question_quality_flags` e `catalog_nodes` apenas **marcam** nós/matérias. Um gatilho de constraint `DEFERRABLE INITIALLY DEFERRED` roda no COMMIT, serializado por `pg_advisory_xact_lock`, e recalcula os nós marcados com a **mesma consulta** usada para verificar (`app_private.catalog_stats_expected`). Importação em lote de 3.000 questões = 1 recontagem. Falha na recontagem **não derruba** a importação: o erro vai a `catalog_stats_meta.last_error`, o nó permanece marcado e a próxima transação (ou `catalog_stats_rebuild_all()`) repara.
Operação: `select * from catalog_stats_verify()` (service_role; vazio = íntegro) e `select app_private.catalog_stats_rebuild_all()`. `TRUNCATE` não é coberto (rodar o rebuild).

### RPCs (migration `20270111000200`, todas `SECURITY INVOKER`, `auth.uid()` interno, sem `user_id` de entrada)
- `practice_overview()` → `{version, subjects:{enem|vestibular|concurso:[{subject,count}]}, activity:{cat:[{subject,answered,last}]}}`. Substitui 4 requisições.
- `catalog_children_overview(p_subject, p_parent, p_locale, p_category, p_difficulty)` → filhos + `total` + `completed` + `content_version`. Substitui 2 idas sequenciais. Mesma regra de visibilidade das RPCs antigas (categoria; dificuldade manual do nó ou subárvore com a dificuldade).
- `get_catalog_questions_page(node, difficulty, locale, category, after_order, after_id, limit=20)` → mesmas colunas de `get_catalog_questions` + `order_index` e `total_count` (dos contadores). Cursor por `(order_index, id)` (há 329 empates de `order_index`); sem OFFSET; índice novo `questions_node_order_id_idx`.
- As RPCs antigas **não foram alteradas** (apps publicados continuam funcionando).

### Cliente
- `SubjectCatalogRepositoryImpl`: `practice_overview` primeiro (1 requisição); troca de objetivo sai da memória; cai no caminho antigo se a RPC não existir (`PGRST202`/`42883`) ou não responder um `Map`.
- `CatalogCubit`/`CatalogRepositoryImpl.getOverview`: lista + progresso em 1 chamada; o cache público guarda **só** os campos do nó (progresso é por usuário, vai para a chave do usuário); fallback para o caminho de 2 etapas.
- `QuestionRepositoryImpl.getQuestionPage` + `MultipleChoiceCubit`: 1º bloco de 20, **pré-busca** quando restam ≤ 5 (uma requisição por vez), espera se a pessoa chegar antes, tela mostra `N de TOTAL` com o total do servidor, embaralhamento das alternativas por questão mantido, ordem das questões idêntica à anterior. Ao chegar o último bloco, o deck completo é gravado na mesma chave/limite (`writeBounded`, 40 decks) usada offline. Um tópico de 555 questões continua sendo uma sessão de 555.

## 3. Compatibilidade e segurança
- Aditivo: nenhuma tabela, view ou RPC existente alterada. Rollbacks em `supabase/rollbacks/20270111000{100,200}_*.down.sql` (testados no banco local: reverter e reaplicar).
- Tabelas de contagem: RLS com `content_access_ok()`; `anon`/`authenticated` só têm SELECT; fila `app_private.catalog_stats_dirty` e funções de manutenção sem EXECUTE para clientes; `catalog_stats_verify` só `service_role`.
- Cabeçalho de 5 alternativas, cota/entitlement (`content_access_ok`), quarentena, revisão e validade preservados (verificado por `tool/perf/equivalence_check.py`).
- `practice_overview` não é concedida a `anon` (a atividade depende de `auth.uid()`).

## 4. Verificação (todas contra Postgres local com o conteúdo real copiado; nada em produção)
- `tool/perf/equivalence_check.py`: antigo × novo, como `authenticated`, com e sem cabeçalho de 5 alternativas, usuários com 3.000/120/0 respostas — Praticar (3 objetivos + atividade), 1.920 combinações de filhos (categoria × dificuldade × nó) incluindo `completed`, 1.820 decks (conjunto, ordem, tradução `en`, `total_count`). **0 divergências.**
- `tool/perf/stats_triggers_check.py`: publicar/excluir/mover, categoria, dificuldade, 5 alternativas, quarentena e reativação, revisão/aposentadoria, validade, troca de matéria, exclusão de nó, lote (1 recontagem), várias instruções por transação, rollback, idempotência do rebuild, 8 sessões concorrentes, falha isolada com recuperação, e acesso negado a `authenticated`.
- Flutter: testes de repositório (overview, páginas, offline, fallback), cubits (lista+progresso numa chamada, paginação, prefetch único, espera, retentativa, total exato, múltiplo exato de 20) e regressão das telas.

## 5. Resultados (ver `escala_local.json`, `commit_cost_local.json`)

> **Erro registrado do benchmark anterior.** A rodada antiga foi feita num banco local contaminado: o `shrink()` do script apagava os clones de `questions` com triggers/FKs desligados, então o `ON DELETE CASCADE` não rodava e sobraram **~2,7 milhões de linhas órfãs em `question_categories`** (mais traduções), além de estatísticas desatualizadas. As colunas "antigo" daquela rodada (1,4 s e 120 s em 17 mil questões) eram artefato e **não devem ser reutilizadas**. O script agora apaga os órfãos explicitamente, roda `VACUUM ANALYZE` entre etapas e **aborta se encontrar órfãos** (`orfas_question_categories` = 0 registrado em cada ponto).

**Rodada definitiva** (Postgres local 32 CPUs, conteúdo real multiplicado, ambiente íntegro: 0 órfãos, 0 divergências de agregados, estatísticas atualizadas; usuário com até 50 mil respostas; tempo de EXECUÇÃO NO SERVIDOR via `EXPLAIN ANALYZE`, sem rede/desserialização/renderização). 30 amostras aquecidas por consulta (1M: 9 no Praticar antigo, 0 no progresso antigo, que estourou 120 s); a 1ª execução (frio) fica no JSON (`primeira_ms`). Com n=30 o p99 é praticamente o máximo. Observação: a escala nominal "20 mil" ficou com 34 mil questões (o multiplicador é o conteúdo real inteiro, 17 mil).

Mediana (p95) em ms:

| Questões | Praticar antigo (3 objetivos não somados; só `enem`) | Praticar novo | Progresso antigo | Filhos+progresso novo | Deck antigo do maior tópico | 1º bloco novo (20) |
|---|---|---|---|---|---|---|
| 34 mil | 35,8 (38,6) | 1,2 (1,5) | 38,4 (40,4) | 1,7 (1,9) | 4,6 (5,4) · 761 KB | 3,4 (3,8) · 12 KB |
| 51 mil | 56,7 (62,2) | 1,2 (1,3) | 57,4 (62,1) | 1,8 (2,1) | 6,2 (7,4) · 1,1 MB | 3,4 (4,2) |
| 102 mil | 139 (157) | 1,9 (2,6) | 139,5 (185) | 2,1 (2,3) | 12,9 (14,9) · 2,3 MB | 7,2 (8,2) |
| 204 mil | 309 (403) | 1,2 (1,3) | 392 (455) | 2,5 (2,9) | 28,1 (34,3) · 4,6 MB | 3,4 (4,5) |
| 409 mil | 571 (671) | 1,6 (1,8) | 653 (752) | 2,0 (2,2) | 75,6 (92,4) · 9,2 MB | 6,5 (7,3) |
| 1,0 mi | 2.137 (2.389) | 1,1 (1,4) | **>120.000 (estouro)** | 1,6 (1,8) | 159 (165) · 22,6 MB | 11,7 (12,9) |

- Antigo cresce ~linear (Praticar e progresso) e estoura em 1 mi; novo fica em 1–3 ms e o bloco é ≈12 KB constante (11,7 ms a 1 mi, crescendo com o índice, não com o tópico).
- Filhos antigo (`catalog_children`): 11 → 92 ms (34 mil → 1 mi) contra 1,6–2,5 ms.
- Sob uma importação de 50 mil questões, leituras do Praticar tiveram pior caso de 8 ms (415 leituras).
- Manutenção: reconstrução completa dos contadores 0,35 s (51 mil) · 1,3 s (204 mil) · 5,4 s (1 mi). Carga sintética de 1 mi: ~53 s (não é custo de produção).
- **Custo no COMMIT** (`commit_cost_check.py`): importar 1.000 / 3.000 / 10.000 / 50.000 questões custa +0,04 / +0,04 / +0,07 / +0,35 s (INSERT sem contadores 0,02 / 0,04 / 0,12 / 0,44 s); remover 50.000 = 1,8 s. Concorrência sem erro, deadlock ou linha perdida: 4×3.000 e 8×3.000 em nós distintos (0,27 / 0,39 s), 8×3.000 e 4×10.000 no mesmo conjunto de nós (0,78 / 0,80 s de parede; o advisory lock serializa só a recontagem). Contadores consistentes em todos os casos. A recontagem no COMMIT **não é problemática** nesses volumes; alternativa não necessária.
- Limites desta medição: tempo de servidor local (não do plano do Supabase), sem rede nem aparelho; dados multiplicados (sem tópicos distintos de milhares de questões além do multiplicado); 4/5 alternativas, quarentena, traduções e categorias sobrepostas vêm do conteúdo real, não de distribuição sintética própria.
Tempos de cliente (≤ 50/100 ms com cache) dependem do aparelho e **não** foram medidos.

### Recuperação automática dos contadores
- `catalog_stats_health()` (service_role): versão, último erro, nós/matérias pendentes. `catalog_stats_heal(p_full)` (service_role): `false` reaplica a fila; `true` também compara TODOS os agregados (nós e matérias) com a contagem ao vivo e recontagem os divergentes (0,2 s com 17 mil). Falhas repetidas não geram laço; ao remover a causa, a próxima escrita ou o heal recupera. TRUNCATE de `questions`/categorias/proveniência/quarentena marca todos os nós.
- Rotina periódica **opcional**, não ativada: `supabase/ops/catalog_stats_heal_cron.sql` (pg_cron; só com autorização). Monitorar `dirty_nodes > 0` persistente ou `last_error` não nulo.
- Validade que expira com o tempo não exige recontagem (decidida na leitura por `expires_on`).

### Rollbacks (`tool/perf/rollback_check.py`, só local)
aplicar 1 e 2 → rollback 2 (RPCs novas somem, antigas funcionam: app novo com backend revertido cai no fallback PGRST202/42883) → rollback 1 (0 objetos residuais) → reaplicar 1 e 2 → verify vazio, saúde ok, grants corretos: **tudo OK**.

### Teste instável `answer_progress_flow_test`
Causa: o teste tocava a *primeira opção na tela*, mas o app embaralha as opções (desde 19/08, commit 39a2b213), então o nº de respostas erradas (esperado 2) variava (2, 3 ou 4). Defeito do teste, anterior a esta frente. Correção: escolher a opção pelo texto da opção armazenada; asserções e timeouts intactos. 6/6 execuções isoladas passam.

## 6. Implantação (somente com autorização)
1. Aplicar `20270111000100` (cria tabelas, triggers, faz o backfill e **verifica**): `select * from catalog_stats_verify();` deve ser vazio e `catalog_stats_meta.last_error` nulo.
2. Aplicar `20270111000200` (RPCs + índice). O índice `questions_node_order_id_idx` é criado sem `CONCURRENTLY` (a tabela tem 17 mil linhas, lock de milissegundos); em volume maior criar antes, fora da migration, com `CREATE INDEX CONCURRENTLY`.
3. Publicar o app. 4. Monitorar `pg_stat_statements` das 3 RPCs novas, `catalog_stats_meta.last_error` e `catalog_stats_verify()` periodicamente.
5. Só depois (e com autorização) considerar descontinuar as RPCs antigas e o índice `questions_catalog_node_idx` (coberto pelo novo).
**Rollback:** reverter o app não exige nada no banco; para o banco, aplicar `20270111000200.down.sql` e depois `20270111000100.down.sql`.

## 7. Limites e não verificado
- Latências de rede/dispositivo real (≤ 50/100 ms com cache) não foram medidas em aparelho; a medição de servidor é do Postgres local (32 CPUs), não do plano do Supabase.
- Dados sintéticos multiplicam o conteúdo real (mesmos nós/categorias); não modelam novos nós nem tópicos de milhares de questões distintas além do multiplicado.
- Cache: blocos de 20 persistidos por nó/idioma/categoria/dificuldade/cursor (máx. 150 blocos / 2,5 MB, mais antigo sai primeiro), rede primeiro (nunca serve bloco salvo com o servidor respondendo). O cache de questões é **público** (sem progresso): não vaza progresso entre contas, mas, como o do deck antigo, sobrevive ao logout/perda de Premium e só é lido OFFLINE. Endurecer (limpar `qpages.*` ao perder o acesso) é decisão de produto, não feita.
- Sessão em andamento não é um snapshot: blocos novos usam cursor `(order_index,id)` e descartam IDs repetidos; questão despublicada/movida durante a sessão pode fazer o total mudar (o fim é onde o servidor parou). Não há versão lógica por sessão.
- Auditoria Flutter: `IntrinsicHeight` só em 3 pontos pequenos (grade do Praticar com poucas linhas, linha de estatísticas do perfil e do resultado); sem alteração. Não medi FPS/jank em aparelho físico (instruções: `flutter run --profile` + DevTools Performance na tela Praticar e na sessão de 555 questões).
- Suíte Flutter completa: 1.428 testes passam; `flutter analyze` sem erros nem warnings (51 infos pré-existentes).
- `CREATE INDEX CONCURRENTLY`/pg_cron não habilitados.
