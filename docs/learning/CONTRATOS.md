# Contratos compartilhados — Teoria e Trilhas

Fonte única para banco, dados Flutter, UI e conteúdo. Entidades Dart: `lib/features/learning/domain/` (já escritas, não mudar sem avisar). Investigações: `_inv_flutter.md`, `_inv_supabase.md`, `_inv_fichas.md`.

## Decisões
1. **Formato da ficha:** Markdown restrito em `theory_sheets.body_md`: títulos `##`/`###`, parágrafos, **negrito**/*itálico*, listas, tabelas GFM, citações `>`, código em bloco, fórmulas LaTeX entre `$...$` (inline) e `$$...$$` (bloco), imagens só por URL https do bucket público de conteúdo (nenhuma hoje). Sem HTML, sem scripts. Links externos só https, abertos fora do app com confirmação.
2. **Sem segunda matriz curricular:** toda ficha e etapa aponta para `catalog_nodes.id` real. `theory_sheets.subject` é denormalizado de `catalog_nodes.subject`.
3. **Acesso:** mesmo gate das questões (`content_access_ok()` na RLS; `openPaywallIfBlocked` na UI). Nenhum plano, preço ou entitlement novo.
4. **Publicação:** `published=false` por padrão. Só vira `true` a ficha com `review_state in ('revisada_ia','aprovada')`, `requires_human_review=false`, sem meta-texto de processo e com referência. Fichas que exigem revisão humana ficam `revisao_humana_pendente` e invisíveis ao aluno. IA nunca grava `aprovada` (reservado a revisão humana).
5. **Prática da etapa não duplica progresso:** o progresso de cada questão continua em `user_question_progress`. A etapa só guarda marcos (`theory_done_at`, `practice_done_at`). A conclusão da prática é calculada **no servidor**: respondidas (distintas, do(s) tópico(s) da etapa incl. descendentes, só `servable_questions`) ≥ `min(practice_target, disponíveis)`; o cliente não envia contagens. Disponíveis = 0 ⇒ etapa "sem questões" e não bloqueia a trilha (a etapa não conta como pendente enquanto não houver questões; a UI explica).
6. **Sessão de prática:** a UI abre o fluxo atual de questões (`MultipleChoiceView`) do tópico da etapa. Não há banco de questões paralelo nem lista fixa de IDs.
7. **Etapas bloqueadas:** só se `prerequisite_positions` não vazio; por padrão vazio (aluno pode antecipar).
8. **Escrita de progresso é online e idempotente** (fila offline fica como evolução; leitura usa cache).
9. **Idiomas:** pt-BR na tabela base; en/es em `*_translations`; fallback pt-BR no SQL com `requested_locale_served=false` quando faltar. Ficha traduzida pela metade não existe (título+corpo juntos).

## Tabelas (public, RLS ligada; escrita do aluno só via RPC definer)
`theory_sheets`, `theory_sheet_categories`, `theory_sheet_translations`, `learning_tracks`, `learning_track_translations`, `learning_track_steps`, `learning_track_step_nodes`, `learning_track_step_sheets`, `learning_track_step_translations`, `user_theory_progress`, `user_theory_favorites`, `user_track_enrollments`, `user_track_step_progress`. Colunas conforme `_inv_supabase.md` §Contratos, com os ajustes:
- `learning_track_steps`: `kind` ∈ theory|practice|mixed|review|assessment|mock; `practice_target int default 0`; `practice_difficulty text null`; `est_minutes int`; `config jsonb default '{}'`; `prerequisite_positions int[] default '{}'`.
- `learning_track_step_nodes(step_id, catalog_node_id, pk)` — nós cobertos; `learning_track_step_sheets(step_id, sheet_id, position)` — fichas da etapa (podem faltar).
- `learning_tracks`: `slug`, `category text null`, `status` ∈ rascunho|revisada_ia|publicada|aposentada, `published bool default false`, `est_minutes`, `objectives jsonb` (lista de textos), `subjects text[]`, `version int`.
- `user_track_enrollments(user_id, track_id, started_at, last_step_id, last_sheet_id, last_activity_at, completed_at)`.
- `user_theory_progress(user_id, sheet_id, read_at null, content_version, updated_at, last_opened_at null, read_progress numeric(4,3) 0..1)`: a linha existe quando a ficha foi aberta (`touch_theory_sheet`) ou marcada como lida (`mark_theory_read`). **Lida = `read_at is not null`** (marca consciente); `read_progress` é só leitura parcial (só aumenta; `mark_theory_read` grava 1).

## RPCs — contrato final (consumível sem ler o SQL)
Todas via PostgREST `POST /rest/v1/rpc/<nome>` com JSON de parâmetros nomeados. `p_locale` ∈ `pt-BR`|`en`|`es` (default `pt-BR`; texto ausente cai em pt-BR). `p_category` ∈ `enem`|`concurso`|`vestibular`|null (null = sem filtro). Leituras: `security invoker stable` (RLS + `content_access_ok`; sem acesso = vazio/null, nunca erro). Escritas: `security definer`, `auth.uid()`, idempotentes. Grants: RPCs de aluno para `authenticated` + `service_role`; `anon` nada. Datas em ISO-8601 com fuso; UUIDs como string.

**Leitura**
| RPC | Retorno |
|---|---|
| `list_theory_sheets(p_catalog_node_id uuid?, p_subject text?, p_kind text?, p_locale, p_category?)` | array de `{id, slug, title, kind, level\|null, read_minutes\|null, catalog_node_id, subject, order_index, is_read, is_favorite, node_title}` (nó + descendentes; só publicadas; ficha sem categoria vale em todas) |
| `get_theory_sheet(p_slug, p_locale, p_category?)` | `null` (inexistente/não publicada/sem acesso) ou `{id, slug, title, kind, level, read_minutes, catalog_node_id, node_title, subject, order_index, body_md, references:[{source,citation,url?}], reference_date\|null, expires_at\|null, previous_slug\|null, next_slug\|null, question_count, is_read, is_favorite, requested_locale_served}` |
| `list_learning_tracks(p_subject?, p_category?, p_locale)` | array de `{id, slug, title, description\|null, subjects[], category\|null, step_count, est_minutes, completed_steps, enrolled, completed, pending_new_steps}` |
| `get_learning_track(p_slug, p_locale, p_category?)` | `null` ou `{summary:{id, slug, title, description, subjects[], category, step_count, est_minutes, completed_steps, enrolled, completed, pending_new_steps}, objectives:[text], requested_locale_served, steps:[Step]}` |
| `get_continue_learning(p_locale, p_category?)` | `null` ou objeto `kind=track` \| `kind=sheet` (seção "Continuar estudando") |
| `get_learning_availability(p_category?)` | `{theory_subjects:[text], track_subjects:[text], has_theory:bool, has_tracks:bool}` (seção "Disponibilidade") |

`Step` = `{id, position, kind, title, objective|null, state, node_ids:[uuid], sheet_slugs:[text], theory_done, practice_target, practice_answered, practice_available, practice_correct, pass_pct|null, est_minutes|null, unlocked}`; `state` ∈ `not_started`|`in_progress`|`completed`|`locked`; `kind` ∈ theory|practice|mixed|review|assessment|mock. `sheet_slugs` só de fichas publicadas. `practice_available = 0` ⇒ etapa sem questões (não bloqueia). `pass_pct` só existe em passo `assessment` (de `config.pass_pct`): `record_track_step_progress('practice_done')` recusa com PT422 `pass_score_not_reached` (detail `correct=;answered=;required_pct=`) enquanto `practice_correct*100 < pass_pct*practice_answered`; `practice_correct` conta as respondidas hoje certas (última resposta vale).

**Escrita (aluno)**
| RPC | Retorno | Erros possíveis |
|---|---|---|
| `start_learning_track(p_track_id uuid)` | void (HTTP 204) | PT402, PT409 `track_unavailable` |
| `mark_theory_read(p_sheet_id uuid)` | void | PT402, PT409 `sheet_unavailable` |
| `touch_theory_sheet(p_sheet_id uuid, p_progress numeric? 0..1)` | void | PT402, PT409 `sheet_unavailable`, PT422 `invalid_progress` |
| `set_theory_favorite(p_sheet_id uuid, p_value bool)` | void | PT402, PT409 `sheet_unavailable` (só ao favoritar) |
| `record_track_step_progress(p_step_id uuid, p_event text, p_locale, p_category?)` | `Step` atualizado (mesmo shape de `steps[]`; enviar o mesmo locale/categoria de `get_learning_track`) | PT402, PT409 `step_unavailable`/`step_locked`, PT422 `invalid_event`/`theory_not_read`/`practice_not_reached` |

`record_track_step_progress`: `p_event` ∈ `theory_done` (todas as fichas publicadas da etapa lidas, ou etapa sem fichas) | `practice_done` (respondidas ≥ `min(practice_target, disponíveis)`, contado no servidor). Etapa já concluída devolve o `Step` sem erro (idempotente, sem revalidar). Matricula automaticamente; ao concluir todas as etapas grava `completed_at` da matrícula (uma vez) e chama `register_activity_completion`.

Serviço (não cliente): `content_upsert_theory_sheet(...)`, `content_upsert_learning_track(...)` (só `service_role`; reimportação idêntica não grava nada: `updated_at`/`content_version` e filhos — traduções, categorias, etapas, vínculos — só mudam quando o conteúdo muda, por `is distinct from`); admin: `admin_set_theory_review(p_ids, p_state, p_note?, p_publish?)` e `admin_set_learning_track_status(p_track_id uuid, p_status text, p_note?)` → integer (1 mudou, 0 no-op; `require_admin`; auditado em `admin_audit_log` como `track.status.<status>`). `p_status` ∈ `rascunho`|`revisada_ia`|`publicada`|`aposentada`; só `publicada` publica (`published=true`), os demais despublicam.

**Regra D3 (publicar só trilha completa):** etapa de tópico = `kind = 'mixed'`; cada uma precisa de ≥ 1 ficha vinculada com `review_state = 'aprovada'` **e** `published`. Trilha sem etapas também é incompleta. Vale em `admin_set_learning_track_status(..., 'publicada')` e em `content_upsert_learning_track` sempre que a trilha termina publicada (nova, publicada agora ou reimportação de trilha já publicada que perderia a teoria): PT409 `track_incomplete` e nada da chamada fica gravado. Etapas `theory`/`practice`/`review`/`assessment`/`mock` não exigem ficha. Limite: despublicar depois uma ficha de trilha publicada (`admin_set_theory_review`) não despublica a trilha. Situação do seed: `docs/learning/DEPENDENCIAS_TRILHAS.md` (gerado).

## Erros (HTTP pelo PostgREST)
Toda recusa de regra de negócio usa SQLSTATE `PTxxx`, que o PostgREST converte no status HTTP `xxx`. Corpo JSON: `{"code": "PT409", "message": "<código de máquina estável>", "details": "<chave=valor;...>" ou null, "hint": null}`. **O app decide pela `message`** (estável, minúscula); `details` traz números para a UI (`k=v` separados por `;`, listas por `,`). Conferido em PostgREST **14.18** real (versão do Supabase remoto, ver REMOTO_CONFERENCIA.md) e em 12.2.3, mesmo banco, respostas idênticas, para cada linha abaixo, exceto as de importação.

| HTTP | code | message | details | Quando |
|---|---|---|---|---|
| 402 | PT402 | `premium_required` | (do gate) | sem acesso ao conteúdo (`content_access_ok` falso). Pelo PostgREST o gate `app_pre_request` responde antes, com `details` próprio; a checagem na RPC é defesa em profundidade (mesma `message`) |
| 409 | PT409 | `step_locked` | `missing_positions=1,2` | etapa com pré-requisito(s) não concluído(s) (posições faltantes) |
| 409 | PT409 | `step_unavailable` | null | etapa inexistente ou de trilha não publicada |
| 409 | PT409 | `track_unavailable` | null | trilha inexistente/não publicada (`start_learning_track`) |
| 409 | PT409 | `sheet_unavailable` | null | ficha inexistente/não publicada/aposentada (mark, touch, favoritar) |
| 422 | PT422 | `theory_not_read` | `read=1;required=2` | `theory_done` sem todas as fichas publicadas da etapa lidas |
| 422 | PT422 | `practice_not_reached` | `answered=3;required=10;target=10;available=10` | `practice_done` abaixo da meta (`required = min(target, available)`) |
| 422 | PT422 | `invalid_event` | `event=bogus;allowed=theory_done,practice_done` | `p_event` fora da lista (nulo: `event=`) |
| 422 | PT422 | `invalid_progress` | `progress=1.5;min=0;max=1` | `touch_theory_sheet` com `p_progress` fora de 0..1 |
| 409 | PT409 | `sheet_not_publishable` | `slug=…;state=…;requires_human_review=t` | admin: publicar ficha em estado não publicável |
| 422 | PT422 | `invalid_state` / `invalid_ids` | `state=…` / `count=N;min=1;max=500` | admin: estado ou lista de ids inválidos |
| 409 | PT409 | `track_incomplete` | `slug=…;missing_theory_positions=1,4` ou `slug=…;steps=0` | publicar trilha que viola a D3 (admin ou serviço) |
| 422 | PT422 | `invalid_status` | `status=…;allowed=rascunho,revisada_ia,publicada,aposentada` | admin: status de trilha inválido |
| 409 | PT409 | `track_unavailable` | null | admin: trilha inexistente em `admin_set_learning_track_status` |
| 422 | PT422 | `catalog_node_not_found` / `batch_not_found` / `invalid_steps` / `invalid_prerequisite` | `catalog_node_id=…` / `batch_code=…` / texto / `position=N;prerequisites={…}` | importação (service_role; testado só em SQL) |

Fora da tabela: sem `auth.uid()` = `P0001 not authenticated` (o app sempre envia sessão); sem EXECUTE = `42501`. **Flutter:** `request_guard.dart` mapeia PT409/PT422 para `LearningRuleFailure(code = message, details cru)` (`lib/core/error/failures.dart`; `fields`/`intField`/`intList` leem `details`), sem derrubar a sessão. `TrackDetailCubit` guarda a recusa em `TrackDetailLoaded.ruleError` (sem recarregar nem virar erro genérico) e a folha da etapa mostra `TrailsStrings.ruleError` (pt/en/es: etapas faltantes, fichas lidas, questões que faltam; `*_unavailable` = conteúdo indisponível; demais = genérico). PT402/PT403 e falhas de rede seguem como antes.

**Flutter — conclusão e disponibilidade:** `LearningTrackSummary.completed`/`pendingNewSteps` e `ContinueLearning.completed`/`pendingNewSteps` vêm do servidor (o app não deriva de etapas). Trilha concluída com etapas novas fica em "Concluídas" com selo + "N etapas novas" e o botão Continuar volta no detalhe. `LearningRepository.availability()` (cache offline por conta, chave `learning.availability.<categoria>`; envia só `p_category`) alimenta `LearningAvailabilityCubit`: abas Teoria/Trilhas da matéria só se a matéria está nas listas (uma aba só = sem barra; aba que some volta para Questões; recarrega ao voltar para a tela), `TopicTheoryButton` só com teoria na matéria, Home mostra "Continuar" se `get_continue_learning` não for nulo e "Explorar trilhas"/"Ver trilhas" só com `has_tracks`. Falha/offline sem cópia = tudo oculto.

## Recaptura das fixtures no PostgREST 14.18 (10/12)
As 39 fixtures de `test/fixtures/learning/rpc/` foram regravadas de respostas reais do PostgREST 14.18 (Docker, rede própria) sobre Postgres 17 com todas as migrations, 998 nós, o seed final importado (`apply_to_db.py --apply --allow-missing-refs`) e fichas/trilhas publicadas só no banco de teste (as duas trilhas reais por SQL direto, porque nenhuma passa na D3 ainda). Sem JWT/e-mail nos arquivos. Comparação com as anteriores (forma de cada corpo, status, content-type e parâmetros):
- 36 sem divergência de forma (inclui as que eram escritas à mão: `record_track_step_progress__locked` = PT409 `missing_positions=1,2` idêntico; `get_learning_availability__enem`/`__vazia`, `list_learning_tracks__pt-BR__concluida_etapas_novas` e `get_continue_learning__track_concluida_etapas_novas` com os mesmos campos e tipos; nesta última o `step_title` real é o da etapa nova pendente).
- `record_track_step_progress__practice_nao_atingida`: escrito à mão dizia `available=12` com `p_category=enem`; o real é `answered=3;required=10;target=10;available=10` (com objetivo ENEM só contam enem + legado). Teste ajustado.
- `get_learning_availability__sem_acesso`: escrito à mão tinha `details: null, hint: null`; o gate real (`app_pre_request`) devolve `details` em JSON (`code`, `action`, `min_client`, `update_url`) e `hint` em texto. Mesmo `code`/`message`; o app continua mapeando para `PremiumRequiredFailure`. Teste passou a conferir o JSON de `details`.
- Nova: `admin_set_learning_track_status__incompleta` (HTTP 409, PT409 `track_incomplete`, `slug=educacao-financeira-pessoal;missing_theory_positions=1,2,3,4,6,7`).

## Conclusão de trilha (servidor = fonte de verdade)
Campos calculados só em `app_private.track_completion` e repetidos iguais em `list_learning_tracks`, `get_learning_track.summary` e `get_continue_learning` (kind=track). **O app não deriva conclusão das etapas.**
- `completed` = a matrícula tem `completed_at` (marco histórico, gravado uma vez quando todas as etapas existentes estavam concluídas). **Nunca é apagado.**
- `step_count` = etapas atuais da trilha; `completed_steps` = dessas, as concluídas pelo aluno.
- `pending_new_steps` = `step_count - completed_steps` se `completed`, senão 0 (etapas adicionadas depois da conclusão).
- **Trilha concluída que ganha etapas** (reimportação com posições novas): continua `completed=true`, com `pending_new_steps>0`; os estados das etapas novas são calculados normalmente (pré-requisito, fichas lidas, prática); a trilha **volta ao `get_continue_learning`** enquanto houver etapa pendente; concluídas as novas, `pending_new_steps=0` e o `completed_at` original fica. UI sugerida: selo "concluída" + "N etapas novas".
- **Reimportação** (`content_upsert_learning_track`): etapas são identificadas por posição → mesma posição = mesmo id e progresso intacto; reimportar o mesmo conteúdo não muda nada para o aluno.
- **Trilha que perde etapas**: as etapas cujas posições sumiram são apagadas junto com os marcos delas; as demais ficam intactas. Matrícula já concluída continua concluída. Matrícula não concluída cujas etapas restantes já estão todas concluídas passa a `completed` (marco = momento da reimportação) e sai do "continuar".
- `get_continue_learning` (track) = matrícula mais recente com ao menos uma etapa não concluída (concluída ou não), de trilha publicada e da categoria.

## Disponibilidade (mostrar/ocultar Teoria e Trilhas)
`get_learning_availability(p_category text default null)` → `{"theory_subjects":["biologia",…], "track_subjects":["matematica",…], "has_theory":true, "has_tracks":true}`. `theory_subjects` = matérias (`catalog_nodes.subject`) com ≥1 ficha publicada visível na categoria (ficha sem categoria vale em todas); `track_subjects` = matérias em `subjects` de ≥1 trilha publicada da categoria ou sem categoria; `has_theory` = `theory_subjects` não vazio; `has_tracks` = existe trilha publicada visível (mesmo sem `subjects`). Listas ordenadas, sem repetição. Rascunho, despublicada e aposentada não contam; sem acesso = listas vazias e `false`. Mesmo gate/grants das leituras. ~0,5–0,8 ms com 300 fichas.

## Continuar estudando (inclusive sem trilha)
`touch_theory_sheet(p_sheet_id uuid, p_progress numeric default null)` — `authenticated`, security definer, mesmo gate das escritas (`content_access_ok`, só ficha `published`; erros na tabela acima; sem login `P0001`). Upsert idempotente por (usuário, ficha): `last_opened_at = now()`; `read_progress = max(atual, p_progress)` (nulo = mantém; fora de 0..1 = `PT422 invalid_progress`). **Não** marca como lida. A UI chama ao abrir a ficha e, opcionalmente, com a fração rolada.

`get_continue_learning(p_locale text default 'pt-BR', p_category text default null)` → `null` ou um destes objetos:
```json
{"kind": "track", "track_slug": "…", "track_title": "…", "step_title": "…", "completed_steps": 1, "step_count": 10,
 "completed": false, "pending_new_steps": 0, "sheet_slug": "… ou null", "last_activity_at": "2026-12-10T12:00:00Z"}
{"kind": "sheet", "sheet_slug": "…", "sheet_title": "…", "node_title": "…", "subject": "matematica",
 "read_progress": 0.4, "last_opened_at": "2026-12-10T12:05:00Z"}
```
Regras: candidata `track` = matrícula mais recente com etapa não concluída (inclui trilha concluída com etapas novas) de trilha publicada (e da categoria, ou sem categoria), com etapa liberada e não concluída; candidata `sheet` = ficha aberta (`last_opened_at`) e **não lida** (`read_at is null`), publicada e válida para `p_category` (mesma regra de `list_theory_sheets`: sem categoria = neutra). Vence a mais recente (`last_activity_at` × `last_opened_at`); empate = trilha. Títulos (`track_title`, `step_title`, `sheet_title`, `node_title`) em `p_locale` com fallback pt-BR. Ficha lida, despublicada ou aposentada nunca aparece. **Compatibilidade:** `kind='track'` mantém todos os campos anteriores; o cliente precisa tratar `kind='sheet'` (sem `track_slug`).

## Rollback e restauração
- `supabase/rollbacks/20270110000100_learning_theory_tracks.down.sql` é **não destrutivo**: remove RPCs, auxiliares, policies e triggers e move as 13 tabelas para o schema `learning_archive` (sem acesso para `anon`/`authenticated`). Fichas, trilhas, traduções e progresso/favoritos/matrículas/marcos ficam intactos. Transação única; reexecutável.
- Restaurar = reaplicar a migration: o bloco 0 devolve as tabelas de `learning_archive` ao `public` antes dos `create table if not exists`, e o restante recria policies, triggers, grants e RPCs. Se houver tabelas da feature nos dois schemas ao mesmo tempo, a migration aborta sem mexer em nada.
- Apagar de vez: `…destroy.sql` (só apaga `learning_archive`; exige `set learning.confirm_destroy = 'APAGAR_TEORIA_E_TRILHAS'` na mesma execução e recusa se as tabelas ainda estiverem no `public`).
- O down remove também `get_learning_availability` e `app_private.track_completion`.
- Testado em `test_learning_rollback.sql` (dados das 13 tabelas sobrevivem ao down e voltam idênticos após reaplicar, inclusive `get_continue_learning`).

## Arquivos por responsável (sem sobreposição)
- Banco: `supabase/migrations/20270110000100_learning_theory_tracks.sql`, `supabase/rollbacks/…down.sql` e `…destroy.sql`, `supabase/tests/local/test_learning_theory_tracks.sql`, `test_learning_rollback.sql` (+ `learning_rollback_after_*.part.sql`), `perf_learning_seed.py`; docs `PERFORMANCE.md` e `SEGURANCA.md`. Importador: `tool/content/learning/apply_to_db.py` (+ `test_apply_to_db.py`).
- Dados Flutter: `lib/features/learning/data/**`, registro em `lib/core/di/injection_container.dart`, `test/features/learning/data/**`.
- UI Teoria: `lib/features/learning/presentation/theory/**`, `lib/features/learning/l10n/theory_strings.dart`, `pubspec.yaml` (único a editá-lo), `test/features/learning/presentation/theory/**`.
- UI Trilhas: `lib/features/learning/presentation/trails/**`, `lib/features/learning/l10n/trails_strings.dart`, `test/features/learning/presentation/trails/**`.
- Conteúdo: `tool/content/learning/**`, `docs/learning/COBERTURA.md`.
- Integração (agente principal): Home, `CatalogListPage`, `MultipleChoiceView`, strings comuns.
