# Investigação Supabase (somente leitura) para Teoria e Trilhas — AprovAura

Data: 2026-12-10. Projeto remoto `cesuqfgrtcitatxvokez` consultado só com SELECT (conexão readonly). Nada foi alterado.

## 1. Convenções das migrations

- Pasta `supabase/migrations/`, 71 arquivos, nome `AAAAMMDDHHMMSS_slug_snake.sql` (ex.: `20270109000100_node_progress_by_category_perf.sql`). Última: `20270109000100`. Cada migration tem rollback em `supabase/rollbacks/<mesmo nome>.down.sql`. Aplicação por `tool/db/apply_migration.py` (uma vez; nunca `db push`).
- Cabeçalho em português com comentário do porquê, "ADITIVA e REVERSÍVEL", e o que NÃO toca. Idempotência: `create table if not exists`, `create index if not exists`, `create or replace function`, `drop policy if exists` + `create policy`, `insert ... on conflict do nothing`.
- Funções: sempre `set search_path = public, pg_temp` (ou `pg_catalog, public` para as de `app_private`). RPCs de leitura de conteúdo são `language sql stable` SECURITY INVOKER (RLS vale); RPCs de escrita do usuário são `plpgsql security definer set search_path = public` com `auth.uid()` e `raise exception 'not authenticated'`. Erros de negócio usam `errcode = 'P0060'`.
- Grants: `select app_grant_functions(array['fn'], array['authenticated','service_role'])` (faz revoke de public/anon/authenticated e concede só aos papéis listados). Padrão da migration `20270105000300`: funções que exigem `auth.uid()` ficam só com `authenticated, service_role` (sem anon). Leituras de catálogo/conteúdo mantêm anon+authenticated EXECUTE e o gate fica na RLS. Fecha com `notify pgrst, 'reload schema';`.
- Grants de tabela: anon/authenticated/service_role têm ALL (default do Supabase); a proteção real é RLS ligada em todas as tabelas, sem policy de escrita para clientes. Escrita só por RPC security definer ou service_role.
- Triggers: `updated_at` via `set_profiles_updated_at()` (usada em `dossiers`, não existe `set_updated_at`).
- Admin: `is_admin(uuid)`, `require_admin()` (levanta 42501 `forbidden`), `admin_assert()`, `audit_event(acao, tipo, alvo, jsonb)`. Tabela `app_admins` (1 admin hoje). Não há policies com "admin" nas tabelas; admin age por RPC `admin_*` SECURITY DEFINER (ex.: `admin_review_questions`, valida e chama `audit_event`).
- Schema `app_private`: só 3 funções (`hidden_question_ids`, `client_supports_five_options`, `check_translation_options`). Sem tabelas.
- Sem enum de matéria no banco: `catalog_nodes.subject` é `text` livre (o enum fixo `Subject` está no Flutter; `docs/content/ANALISE_ENUM_SUBJECT.md`).

## 2. Tabelas de conteúdo (produção)

**catalog_nodes** (998 linhas): `id uuid pk default gen_random_uuid()`, `subject text not null`, `parent_id uuid null → catalog_nodes(id) on delete cascade`, `title text`, `description text null`, `icon text null` (998 preenchidos), `order_index int default 0`, `created_at`, `manual_difficulty text null check in (facil,medio,dificil)`, `region_count int null` (47 nós, só mapas/quiz de mapa). Índice `(subject, parent_id, order_index)`. RLS: select `true` (público, inclusive anon). Hierarquia: 519 raízes, 302 nível 2, 155 nível 3, 16 nível 4, 6 nível 5; 87 matérias (geografia 130 nós, biologia 84...). Não há `slug`/chave estável: o pipeline mapeia `topico` ("materia.chave") para o uuid via `p_topic_map` jsonb na promoção. Um mesmo tópico pode ficar em raiz ou em filho (12.121 questões em nós raiz; 917 nós distintos têm questão).
**catalog_node_translations**: pk `(catalog_node_id, locale)`, `title`, `description`; check `locale in ('en','es')` (pt-BR é a coluna base); 998 en e 998 es; RLS select true.
**catalog_node_categories** (`catalog_node_id, category`, pk composta, fk `content_categories`): 611 nós sem linha; na prática a categoria de um nó é derivada das questões descendentes (ver `catalog_children`).
**content_categories**: `code in ('enem','vestibular','concurso')`, `name`, `order_index`; select público.
**questions** (16.652; 16.577 servíveis): `id, catalog_node_id fk cascade, prompt, options text[] (4 ou 5), correct_index, explanation, order_index, created_at, difficulty (facil|medio|dificil)`. Índices `(catalog_node_id, order_index)`, `(catalog_node_id, difficulty)`. RLS `questions_premium_read`: `content_access_ok() AND id NOT IN hidden_question_ids()`.
**question_categories**: pk `(question_id, category)`; ENEM 4.735, vestibular 7.897, concurso 10.295. Regra: questão sem nenhuma categoria conta como `enem`/`vestibular` (legado).
**question_translations**: pk `(question_id, locale)`, `prompt, options, explanation`; locale en/es (16.592 cada); RPCs só usam a tradução se `array_length(options)` bate com o original, senão caem no pt-BR.
**question_provenance** (sem acesso anon/authenticated, só service_role e RPCs definer): `origin` (legado_nao_registrado | autoral | autoral_baseada_em_referencias | oficial_autorizada), `institution/banca/exam_year` só se oficial, `source_url, license, consulted_at`, `content_version`, `validation_state` (rascunho..publicavel), `reference_date`, `expires_at`, `batch_id fk`, `review_state` (vigente|renovada|em_revisao|aposentada), `reviewed_at/by/note`.
**content_batches** (`code` unique, `version`, `status` em_preparo|em_staging|promovido|revertido, `promoted_at`) e **content_question_staging** (invisível ao app, `source_key` unique por lote, `topic_key`, `categories text[]`, `validation_state`, `provenance jsonb`, `promoted_question_id`); só service_role. Promoção por `content_promote_batch(p_batch_code, p_topic_map)` (security definer, só service_role; id determinístico `md5('aura-content:'||lote||':'||source_key)::uuid`) e `content_unpromote_batch`. Há também `content_review_registry`, `question_quality_flags` (estado `quarentena`), `question_category_classification`, `question_reports`.

**servable_questions** (view, `security_invoker=true`): 
```
SELECT id, catalog_node_id, prompt, options, correct_index, explanation, order_index, created_at, difficulty
FROM questions q
WHERE (SELECT content_access_ok()) AND NOT (id IN (SELECT app_private.hidden_question_ids()))
```
**app_private.hidden_question_ids()** (security definer, STABLE, `search_path pg_catalog, public`): questões com `review_state in ('em_revisao','aposentada')` OU `expires_at < current_date`; mais as com flag `estado='quarentena'`; mais as de 5 alternativas quando `not app_private.client_supports_five_options()` (cabeçalho do cliente). Todas as RPCs de questões do app leem `servable_questions`.

## 3. Progresso do usuário (reutilizar nas trilhas)

| Tabela | Colunas | RLS |
|---|---|---|
| `user_question_progress` (444 linhas) | `id, user_id fk auth.users cascade, question_id fk cascade, is_correct, answered_at, updated_at, source in (practice, mock_exam)`; unique `(user_id, question_id)` (última resposta vale) | só SELECT próprio (`auth.uid() = user_id`); escrita só via RPC |
| `user_question_favorites` | pk `(user_id, question_id)`, `created_at` | select/insert/delete próprios (única com policy de escrita direta; app usa `.from().insert/delete`) |
| `user_streaks` | `user_id pk, current_streak, longest_streak, last_activity_date, last_broken_streak, streak_break_version, seen_streak_break_version, timestamps` | select próprio |
| `user_xp` (`user_id pk, total_xp`) + `xp_awards` (`user_id, attempt_id` unique, `amount`) | | select próprio |
| `user_region_progress` | `user_id, catalog_node_id, region_id` unique | select próprio |
| `user_activity` | `first_seen_at, last_seen_at, platform...` | via `touch_activity` |

Não existe tabela de progresso por nó: o progresso do nó é calculado (`catalog_node_progress_by_category(p_node_ids uuid[], p_difficulty, p_category)` retorna `node_id, total, completed`, recursivo nos descendentes, `completed` = respostas corretas; migration de perf `20270109000100` e `catalog_node_progress` sem categoria). Ambas SECURITY INVOKER.
RPCs de escrita a reutilizar (todas security definer, `authenticated` apenas):
- `register_question_answered(p_question_id, p_is_correct, p_answered_at)`: upsert em `user_question_progress`, aceita data só nos últimos 7 dias, last-write-wins por `updated_at`.
- `register_activity_completion(p_activity_date)`: streak (fuso fixo America/Sao_Paulo), retorna streak atual.
- `award_quiz_xp(p_attempt_id, p_correct_count)`: 10 XP por acerto, idempotente por `(user, attempt_id)`.
- `get_or_refresh_user_streak()`, `mark_streak_break_seen()`, `register_region_found()`.
Leituras: `get_favorite_questions_for_node`, `list_favorite_topics(p_locale,p_category)`, `get_wrong_questions_for_node`, `list_pending_error_topics`, `my_subject_activity(p_category)`, `get_daily_question_count(p_timezone)`, `get_profile_stats`, `get_quick_practice_questions`.
Lição: favoritos e progresso são keyed por `question_id`; fichas e trilhas ainda não têm nenhuma tabela equivalente.

## 4. Como o Flutter lê catálogo e questões (`lib/`)

RPCs: `catalog_children(p_subject,p_parent,p_locale,p_category)` e `catalog_children_with_difficulty(..., p_difficulty, ...)` (árvore; com categoria só devolve ramos que têm questão servível na categoria), `catalog_node_progress(_by_category)`, `get_catalog_questions(p_catalog_node_id,p_difficulty,p_locale,p_category)` (tradução com fallback), `get_quick_practice_questions`, `content_category_subjects(p_category)` (matérias da categoria + contagem), `get_dossiers(p_area,p_locale)`/`get_dossier_questions`, mock exam (`create_mock_exam`, `get_mock_exam_items`...), ensaio (`list_essay_themes_for_user`...). `.from()` direto: `catalog_nodes` (ping de conexão), `user_question_favorites`, `user_question_progress`, `user_xp`, `profiles`, `mock_exams`, `essay_drafts`, `question_reports`.
Cliente: `lib/features/catalog/data/catalog_repository_impl.dart` (cache offline por locale+matéria+pai+dificuldade+categoria, via `core/cache/offline_cache.dart`, chaves `pub.` públicas e `usr.<uid>.` pessoais; timeout 12 s / 8 s questões em `core/network/request_guard.dart`), `features/questions/data/question_repository_impl.dart`, `features/content_category/data/category_rpc.dart` (injeta `p_category`), `core/sync/pending_sync_queue.dart` (só favoritos de questão são enfileirados offline; respostas não — `docs/OFFLINE.md`). Locale vem de `LocaleCubit.databaseLocale`.

## 5. Traduções e idiomas

Padrão único: coluna base em pt-BR na tabela principal; tabela `<entidade>_translations` com pk `(<entidade>_id, locale)` e `check (locale in ('en','es'))` (nunca 'pt-BR'); RLS de leitura igual à da entidade (premium onde a base é premium; `true` no catálogo); RPC recebe `p_locale text default 'pt-BR'` e faz `left join ... t on t.id = x.id and t.locale = p_locale` com `coalesce(t.campo, base.campo)`. Questões validam também a cardinalidade das opções. Existem: `catalog_node_translations`, `question_translations`, `dossier_translations`, `dossier_question_translations`, `essay_theme_translations`. Pipeline: `docs/content/PLANO_TRADUCAO.md`, `GLOSSARIO_TRADUCAO.md`, `tool/content/traducao`. Fichas ainda não têm tradução (só pt-BR).

## 6. Acesso / entitlements

Modelo binário, sem tiers por item: `content_access_ok()` (security definer; retorna true para service_role/postgres; para anon/authenticated chama `access_allowed(auth.uid())` = `not commercial_enforced() or compute_access(uid).has_access`). `compute_access` soma fontes: admin, parceiro, `entitlements` (state active/grace/canceled, não expirado, ignorando refs `sandbox:`), e `transition` (legado até `legacy_grace_until`). Trial vira entitlement (`maybe_grant_trial`, `trial_hours`). `commercial_config.enforcement_enabled` está `true` em produção (`emergency_disable=false`). Resultado: todo conteúdo premium usa a policy `(select content_access_ok())` (ex.: `questions_premium_read`, `dossiers_premium_read`); catálogo/árvore e categorias são públicos. O app obtém o estado com `get_my_access()` (inclui `offline_grant` assinado). Não existe flag "gratuito" por questão/ficha: o paywall é do acesso inteiro. Para uma amostra grátis de teoria seria preciso coluna própria (ver riscos). Há também gate de cliente antigo (`app_pre_request`, `legacy_client_policy`).

## 7. Onde estão as fichas teóricas hoje

Nada no banco: não há tabelas `theory/fichas/lessons/tracks`. Existe só o conteúdo em arquivos:
- Fichas: `tool/content/batches/lote-*/autoria/*teoria*.jsonl` (+ `*_teoria_compl.jsonl`): 350 registros em 75 matérias (260 fichas completas + 90 complementares de `tipo` resumo|exemplo_resolvido|erros_comuns, 30 de cada). Campos: `id` (ex.: `L5-0005-auditoria-teoria-T01`), `materia`, `topico` (chave "materia.topico", sem uuid de nó), `titulo`, `conteudo` (markdown; os lotes 0001/0002 usam `conteudo_md` + `nivel` + `categorias`), `referencias` (lista `{fonte, citacao}`), `origem`, `data_referencia`, e em 85 casos `revisao_status`, `requer_revisao_humana`, `verificar_fonte`. Dois esquemas coexistem (AUDITORIA_TEORIA.md recomenda padronizar em `conteudo`).
- Trilhas: `tool/content/curriculum/trilhas/<materia>.json` (15 matérias: adm_publica, artes, didatica, direitos_humanos, dir_ambiental, dir_consumidor, economia, educacao_financeira, educacao_fisica, filosofia, gestao_pessoas, gestao_projetos, governanca_controle, literatura, sociologia). Formato: `{materia, versao, status 'revisada_ia_pendente_humana', revisao, etapas:[{ordem, topico, nivel fundamental|intermediario|avancado, objetivo, subtopicos[], prerequisitos[topico], estimativa_horas}]}`. Validador: `tool/content/pipeline/validar_trilhas.py` (ordem sequencial, pré-requisito anterior, sem ciclo, nível coerente).
- Status (`docs/content/TEORIA_STATUS.md`, gerado por `pipeline/teoria_status.py`): 260 fichas = 248 aprovada_ia, 8 do lote 1 (revisão anterior), 4 corrigidas aguardando nova revisão IA; 97 requerem revisão humana especializada (conteúdo normativo/jurídico); nenhuma passou por revisão humana. `FICHAS_REVISAO_PENDENCIAS.md`: das 90 complementares, 65 aprovadas, 25 a ajustar (várias vazam meta-texto do processo como "WebFetch", "dossiê", "rascunho de IA" no corpo — não podem ir ao aluno sem limpeza), 13 requerem humano; nada publicado, nenhuma corrigida. `AUDITORIA_TEORIA.md` (27/11): fontes não cadastradas e não oficiais em muitas fichas. `PLANO_FUTURO_APP.md` menciona: estado `selectedCategory`, trilhas por categoria, matérias dirigidas por dados, paginação keyset por `order_index, id`, contadores por categoria, offline sob demanda com teto/LRU.

## 8. Testes SQL de RLS hoje

- `supabase/tests/local/test_*.sql` (25 arquivos) com `run_all_tests.py` + `run_migrations.py`: sobem Postgres 17 descartável em Docker (`PGTEST_CONTAINER`, nunca remoto), aplicam todas as migrations (`bootstrap_stub.sql` simula auth/roles) e executam cada teste em banco novo (grupos encadeados). Padrão: função `t_ok(bool, msg)` com `raise notice 'ok - ...'`, `set request.jwt.claim.sub = '<uuid>'` para simular usuário, `reset` para anônimo, insere em `auth.users`, valida isolamento entre usuários e `PASSARAM` no fim (ex.: `test_subject_activity.sql`, `test_quarentena.sql`, `test_category_rpcs.sql`).
- `tool/db/sql_tests.py`, `rest_negative_tests.py` (testes REST negativos), `content_classification_tests.sql`/`.sh`, `empty_db_check.sh`, `backfill_check.sh`, `concurrency_tests.py`; `tool/qa/*` (e2e de parceria, edge smoke).
- Novos testes devem ser `supabase/tests/local/test_<feature>.sql` seguindo o padrão `t_ok`.

## Contratos propostos

Convenção: tudo em `public`, nomes `snake_case` no plural das entidades de conteúdo (como `catalog_nodes`, `essay_themes`), `user_*` para tabelas do usuário, `*_translations` com check en/es, RLS ligada, leitura por `content_access_ok()`, escrita só por RPC definer/service_role. Migration sugerida: `2027MMDD000100_learning_theory_tracks.sql` + `.down.sql` + `test_learning_theory_tracks.sql`.

### Tabelas

```
theory_sheets            -- ficha (pt-BR base)
  id uuid pk default gen_random_uuid()
  slug text not null unique            -- estável para deep link e import idempotente (ex.: 'adm_publica-modelos-gestao-publica')
  source_id text not null unique       -- id do jsonl (L5-...-T01); upsert idempotente do pipeline
  catalog_node_id uuid not null fk catalog_nodes(id) on delete restrict  -- via topic_map (topico -> uuid)
  subject text not null                -- denormalizado de catalog_nodes para filtro rápido (matéria)
  kind text not null default 'ficha' check in ('ficha','resumo','exemplo_resolvido','erros_comuns')
  level text null check in ('fundamental','intermediario','avancado')
  title text not null
  body_md text not null                -- markdown ("## Ideia central ...")
  references jsonb not null default '[]'     -- [{fonte,citacao}] 
  read_minutes int, order_index int default 0
  origin text, reference_date date, expires_at date
  review_state text not null default 'rascunho'
       check in ('rascunho','revisada_ia','revisao_humana_pendente','aprovada','em_revisao','aposentada')
  requires_human_review boolean not null default false
  published boolean not null default false     -- só true após limpeza/revisão; governa visibilidade
  content_version int not null default 1, batch_id uuid null fk content_batches(id)
  created_at, updated_at (trigger set_profiles_updated_at)
  index (catalog_node_id, order_index), (subject, kind, order_index) where published
theory_sheet_categories  -- espelha question_categories: (sheet_id, category fk content_categories), pk composta
theory_sheet_translations -- (sheet_id, locale in en/es), title, body_md
learning_tracks          -- trilha
  id, slug unique, subject text, category text null fk content_categories(code),
  version int, status text check in ('rascunho','revisada_ia','publicada','aposentada'), published boolean,
  title, description, est_hours numeric, order_index, created_at, updated_at
learning_track_translations -- (track_id, locale), title, description
learning_track_steps     -- etapa
  id, track_id fk cascade, position int not null, unique(track_id, position)
  catalog_node_id uuid not null fk catalog_nodes   -- o tópico da etapa
  sheet_id uuid null fk theory_sheets               -- ficha principal (opcional; resolvida por nó se nula)
  level text, objective text, subtopics text[], est_hours numeric
  prerequisite_positions int[] not null default '{}' -- checado no import com validar_trilhas.py (ciclos)
  practice_size int default 10 check (practice_size between 5 and 30)
  practice_difficulty text null check in (facil,medio,dificil)   -- questões NÃO são fixadas: seleção dinâmica
learning_track_step_translations -- (step_id, locale), objective, subtopics
-- usuário
user_theory_progress     -- pk (user_id, sheet_id): status ('lida'), read_at, updated_at; RLS select próprio, escrita por RPC
user_theory_favorites    -- pk (user_id, sheet_id), created_at; policies próprias (select/insert/delete) como user_question_favorites
user_track_enrollments   -- pk (user_id, track_id): started_at, last_step_position, completed_at
user_track_step_progress -- pk (user_id, step_id): theory_done_at, practice_done_at, best_correct, best_total, updated_at
```
Progresso de prática da etapa: não duplicar resposta; reaproveitar `user_question_progress` (via `register_question_answered`) e calcular `completed/total` da etapa com a mesma lógica de `catalog_node_progress_by_category` para `catalog_node_id`. `user_track_step_progress` guarda só o marco (teoria lida, prática concluída, melhor placar).

RLS: tabelas de conteúdo `for select using ((select content_access_ok()) and published)` (como `dossiers_premium_read`); traduções idem via exists na ficha; tabelas `user_*` `auth.uid() = user_id` só select/delete onde cabe; sem policies de insert/update (RPC definer). Sem RLS exposta para `review_state`/`requires_human_review` ao cliente: RPC projeta só colunas do aluno.

### RPCs (`security invoker stable` para leitura, `security definer` para escrita; `p_locale text default 'pt-BR'`, `p_category text default null`)

- `list_theory_sheets(p_catalog_node_id uuid default null, p_subject text default null, p_kind text default null, p_locale, p_category, p_limit int default 50, p_after_order int default null)` -> `id, slug, title, kind, level, read_minutes, catalog_node_id, subject, order_index, is_read boolean, is_favorite boolean` (sem `body_md`; keyset por `(order_index, id)`; filtra `published`; usa tradução com `coalesce`). Aceita nó raiz e inclui descendentes (CTE recursiva como `catalog_children`).
- `get_theory_sheet(p_slug text, p_locale)` -> ficha completa (`body_md`, `references`, `reference_date`, `expires_at`, nó e matéria, ids de ficha anterior/próxima, `question_count` servível do nó).
- `list_learning_tracks(p_subject text default null, p_category text default null, p_locale)` -> `id, slug, title, subject, est_hours, step_count, completed_steps, enrolled` (progresso agregado do usuário).
- `get_learning_track(p_slug text, p_locale, p_category)` -> trilha + etapas com: ficha(s) do nó, `unlocked boolean` (todos os pré-requisitos concluídos), `theory_done`, `practice_total` e `practice_completed` calculados a partir de `servable_questions` do nó (+ descendentes) e `user_question_progress`, filtrando `p_category` com a regra `question_in_category`.
- `get_track_step_questions(p_step_id uuid, p_locale, p_category, p_limit int default null)` -> seleção dinâmica: de `servable_questions` do nó da etapa (descendentes incluídos), priorizar não respondidas, depois erradas, `order by random()` limitado por `practice_size`/`practice_difficulty`; mesmas colunas e tradução de `get_catalog_questions` (inclui `correct_index` e `explanation`, como hoje). Sempre via `servable_questions` para herdar quarentena/expiração/5 alternativas e o gate de acesso.
- `mark_theory_read(p_sheet_id uuid)`, `set_theory_favorite(p_sheet_id uuid, p_value boolean)` (ou policies diretas como as de favoritos de questão), `start_learning_track(p_track_id uuid)`, `record_track_step_progress(p_step_id uuid, p_event text check in ('theory_done','practice_done'), p_correct int default null, p_total int default null)` (idempotente; valida limites e que a etapa está desbloqueada; chama internamente `register_activity_completion` para streak; XP opcional via `award_quiz_xp` com attempt id determinístico por etapa).
- Admin (v2): `admin_set_theory_review(p_ids uuid[], p_state text, p_note text)` no molde de `admin_review_questions` (require_admin + audit_event); import/promoção por RPC service_role `content_promote_theory(p_batch_code, p_topic_map jsonb)`, igual a `content_promote_batch`, com id determinístico (`md5('aura-theory:'||source_id)::uuid` ou upsert por `source_id`).
- Grants: `app_grant_functions(array['...'], array['authenticated','service_role'])` nas de escrita; leituras com `anon, authenticated` (gate na RLS, padrão do repo) ou só authenticated.
- Reuso: favoritos de ficha seguem o modelo de `user_question_favorites`; filtro por categoria reaproveita `question_in_category`; cache offline por `pub.` (conteúdo público por locale) e `usr.<uid>.` (progresso).

### Riscos e decisões pendentes

1. **Qualidade/legal do conteúdo**: nenhuma ficha teve revisão humana; 97 exigem especialista (normativo); 25 das complementares têm meta-texto vazado e erros. Não promover sem `published=false` por padrão e uma etapa de limpeza; nada de `published=true` automático.
2. **Sem chave estável de nó**: `topico` ("materia.chave") não existe no banco; o mapeamento para `catalog_nodes.id` depende de um `topic_map` curado (como na promoção de questões). Tópicos podem estar em raiz ou em filho, e a hierarquia pode mudar; usar `on delete restrict` e conferir órfãs.
3. **Gate binário**: todo conteúdo exige `content_access_ok()`; amostra gratuita de teoria exige novo campo (`is_free_sample`) e policy extra, e conflita com a política atual (paywall total). Decidir antes.
4. **Categoria**: nós quase não têm `catalog_node_categories` (611 de 998 sem). Fichas devem herdar categoria das questões do nó ou ter `theory_sheet_categories` próprio; sem fallback entre categorias (regra de `PLANO_FUTURO_APP.md`); trilhas por categoria precisam de decisão para legado sem categoria (hoje conta como enem/vestibular).
5. **Seleção dinâmica de questões**: ordem aleatória por requisição não é estável (se o app reabrir a etapa, as questões mudam); considerar `seed` determinístico por `(user, step, dia)`. Etapas cujo nó tem poucas questões servíveis (quarentena, expiração, 5 alternativas para cliente antigo) devem retornar menos que `practice_size` sem quebrar; etapa sem questões = "em breve".
6. **Performance**: CTE recursiva por nó sob RLS estourou timeout antes (`catalog_node_progress_by_category`, ~8 s, corrigida em `20270109000100`); evitar `question_in_category()` por linha, usar conjuntos (padrão in_cat/any_cat). Medir `get_learning_track` com 15 trilhas × etapas.
7. **Escrita de progresso**: só online hoje (sem fila offline de respostas); manter online e idempotente (`on conflict`), com limite de datas como `register_question_answered`.
8. **Tradução**: 260+ fichas só em pt-BR; RPC deve cair em pt-BR sem erro; custo de tradução de textos longos e risco de divergência quando `body_md` muda (adicionar `source_hash`/versão na tradução).
9. **Dois esquemas de jsonl** (`conteudo` vs `conteudo_md/nivel/categorias`) e `referencias` heterogêneas: normalizar no importador, não no banco.
10. **Operação**: migration só por `apply_migration.py` com rollback e teste local em Docker; não rodar contra produção sem autorização; regenerar tipos/`notify pgrst`. Produção tem 1 admin e 444 respostas: base pequena, mas sem staging remoto.
11. **Estrutura de conteúdo versionado**: se a ficha mudar depois que o aluno marcou "lida", decidir se o progresso expira (`content_version` no registro de progresso).
