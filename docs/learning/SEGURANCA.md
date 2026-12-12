# Segurança — Teoria e Trilhas (RLS, entitlements, isolamento)

Auditoria da migration `20270110000100_learning_theory_tracks.sql` (13 tabelas, 21 funções). Verificado em Postgres 17 descartável (Docker), com `supabase/tests/local/test_learning_theory_tracks.sql` (asserções automáticas, rodam no `run_all_tests.py`) e `test_learning_rollback.sql`. **Nada foi aplicado em produção.**

Limite do ambiente: o esqueleto de teste (`bootstrap_stub.sql`) simula `auth.uid()`/papéis do Supabase, mas não é o GoTrue/PostgREST reais; os default privileges do Supabase são reproduzidos à mão nos testes (`grant usage on schema public` e `select` para `authenticated`).

## Matriz

| # | Item | Resultado | Como foi verificado |
|---|---|---|---|
| 1 | RLS habilitada nas 13 tabelas | OK | catálogo (`pg_class.relrowsecurity`), asserção "RLS habilitada nas 13 tabelas" |
| 2 | Nenhuma policy de escrita para clientes | OK | catálogo: exatamente 1 policy por tabela, `cmd = SELECT`, `roles = {authenticated}` |
| 3 | `authenticated` sem INSERT/UPDATE/DELETE/TRUNCATE direto | OK | `has_table_privilege` nas 13 tabelas + tentativas reais (insert/update/delete em progresso, favoritos, matrícula, marcos, fichas, trilhas, etapas → `42501`) |
| 4 | `anon` sem acesso a tabelas | OK | `has_table_privilege` (7 privilégios × 13 tabelas) + `select` real → `42501` |
| 5 | `anon` sem EXECUTE em nenhuma função | OK | `has_function_privilege` nas 21 funções + chamadas reais (`list_theory_sheets`, `get_learning_track`, `get_continue_learning`, `get_learning_availability`, `mark_theory_read`, `touch_theory_sheet`, `record_track_step_progress` → `42501`) |
| 6 | Funções de serviço inacessíveis a `authenticated` | OK | `content_upsert_theory_sheet`, `content_upsert_learning_track` e `app_private.touch_enrollments_for_sheet` → sem EXECUTE (catálogo + chamada real `42501`); só `service_role` |
| 7 | Admin exige `require_admin()` | OK | `admin_set_theory_review` chama `require_admin()` (catálogo); não-admin → `42501`; admin aposenta/aprova e grava `admin_audit_log` (2 entradas) |
| 8 | SECURITY DEFINER com `search_path` fixo | OK | as 8 definer (`start_learning_track`, `mark_theory_read`, `touch_theory_sheet`, `set_theory_favorite`, `record_track_step_progress`, `content_upsert_*`, `admin_set_theory_review`) têm `search_path=public, pg_temp`; as 11 invoker (inclui `get_learning_availability` e `app_private.track_completion`) também têm `search_path` fixo |
| 9 | Leituras são invoker (RLS vale) | OK | catálogo: definer só nas escritas; leituras (`list_*`, `get_*`, auxiliares de leitura) são invoker |
| 10 | `content_access_ok` respeitado (entitlement) | OK | usuário sem acesso: leituras diretas e por RPC vazias/null; escritas (`mark`, `touch`, `favorite`, `start`, `record`) → `PT402 premium_required` (via PostgREST o gate `app_pre_request` já responde 402 antes); `get_learning_availability` → listas vazias |
| 11 | Usuário A não vê dados de B (progresso, favoritos, matrícula, marcos, fichas abertas) | OK | RLS direta (contagens 0 para U2), `list_theory_sheets` sem `is_read/is_favorite` alheios, `get_learning_track` de U2 sem estado de U1, `get_continue_learning` de U1 ignora fichas abertas por U2 |
| 12 | Usuário A não escreve dados de B | OK | escritas só por RPC com `auth.uid()`; U2 desfavoritar ficha que U1 favoritou não remove o favorito de U1; sem uid → `not authenticated` |
| 13 | Respostas isoladas (prática da etapa) | OK | `practice_answered` só conta `user_question_progress` do próprio `auth.uid()` (U2 = 0 com U1 tendo respondido) |
| 14 | Ficha não publicada/rascunho/exige humano/aposentada invisível | OK | RLS direta e RPCs (`list`, `get` = null, `continue`); escritas sobre ela → `PT409 sheet_unavailable`; check `theory_sheets_publishable` impede publicar o que exige humano |
| 15 | Trilha/etapas não publicadas invisíveis | OK | RLS direta (trilha rascunho, etapas e nós dela = 0); `get_learning_track` = null; `start`/`record` → `PT409 track_unavailable`/`step_unavailable` |
| 16 | Vínculos/categorias/traduções só de conteúdo publicado | OK (corrigido) | `learning_track_step_sheets` passou a exigir também a ficha publicada (antes vazava o **id** de ficha em rascunho vinculada a trilha publicada); asserção de RLS direta |
| 17 | Questão não servível não conta | OK | disponíveis/respondidas da etapa e `question_count` vêm de `servable_questions` (quarentena testada); marco já gravado não é desfeito |
| 18 | Cliente não forja contagem de prática | OK | `practice_done` recalcula no servidor; recusa com 2 de 3 respondidas |
| 19 | Exclusão de conta | OK | FKs `on delete cascade` para `auth.users` nas 4 tabelas de usuário (também no arquivo do rollback) |
| 20 | Rollback não expõe dados | OK | `learning_archive` sem USAGE para `anon`/`authenticated`; aluno → `42501` |
| 21 | Publicação de trilha só pelo admin e só completa (D3) | OK | `admin_set_learning_track_status` é definer com `require_admin()` (não-admin → `42501`; HTTP 403 no PostgREST 14.18), auditada em `admin_audit_log`; `publicada` exige D3 (PT409 `track_incomplete`, nada gravado), também no `content_upsert_learning_track` (só `service_role`); `app_private.assert_learning_track_complete` sem EXECUTE para `public`/`anon`/`authenticated` |

## Observações de desenho (sem ação necessária)
- As escritas definer leem tabelas como dono (sem RLS). Por isso cada uma valida explicitamente: `auth.uid()` não nulo, `content_access_ok()`, `published` da ficha/trilha, e lê respostas só de `auth.uid()`. `servable_questions` continua aplicando o gate e as exclusões dentro da definer (depende do papel da sessão, que não muda).
- `app_private.catalog_subtree`, `learning_step_practice` e `learning_steps` têm EXECUTE para `authenticated` (são chamadas pelas RPCs invoker). Chamadas diretas só retornam o que a RLS deixa ver e o progresso do próprio usuário.
- `touch_theory_sheet` aceita `p_progress` só em 0..1 e nunca diminui; não grava `read_at` (a marca de leitura continua consciente).
