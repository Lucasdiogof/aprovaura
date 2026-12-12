# Auditoria dos recursos educacionais além dos quizzes (somente leitura)

Branch `feat/learning-platform-infra` (HEAD `bdd7738a`, 2026-12-11). Fonte: código e SQL do repositório; **nada foi consultado em produção, rede ou banco**. Referências no formato `arquivo:linha`. A migration de Teoria/Trilhas (`supabase/migrations/20270110000100_learning_theory_tracks.sql`) existe na branch mas **não está aplicada em produção** (`docs/learning/PENDENCIAS.md`).

Busca por "flashcard", "spaced", "SM-2", "FSRS", "repetição espaçada" em `*.dart *.sql *.ts *.arb *.md`: só 3 ocorrências, todas irrelevantes ou decisão de escopo: `docs/ROADMAP.md:41` e `:54` ("aulas/flashcards/trilhas NÃO serão implementados agora") e `test/shared/widgets/aura/aurudo_idle_test.dart:186` (a palavra "spaced" em teste de animação). **Não existe nenhum código, tabela ou RPC de flashcard, revisão espaçada ou repetição.** (Há o rascunho de outra frente em `docs/learning/plataforma/ARQUITETURA_FLASHCARDS_E_REVISAO.md`, não lido aqui.)

## 1. Tabela-resumo

| Recurso | Estado | Dados | UI | Offline | i18n | XP | Integração possível |
|---|---|---|---|---|---|---|---|
| Redação + correção IA | Completo no código; **IA desligada** (todos os provedores `enabled=false`, `ESSAY_AI_PROVIDER=disabled`) | `essay_themes`, `essay_drafts`, `essay_submissions`, `essay_evaluations`, `essay_evaluation_quota`, `essay_ai_providers/usage`, `essay_correction_reports`; EF `evaluate-essay` | `features/essay` (4 páginas) | Online-only (sem cache nem fila) | UI pt/en/es (98 chaves); temas com `essay_theme_translations` | +50 servidor, 1x por redação | Competências C1-C5 -> teoria/trilha de reforço |
| Atualidades (dossiês) | Completo; conteúdo estático de ago/2026, sem renovação | `dossiers`, `dossier_questions`, `dossier_translations`, `dossier_question_translations` (fora de `catalog_nodes`) | `features/atualidades` (3 páginas) | Dossiês em cache público; questões do dossiê online | UI e conteúdo pt/en/es | Via quiz comum (10/acerto), sem progresso gravado | Dossiê -> ficha/tópico relacionado (P) |
| Mapas (map_quiz) | Completo (47 atividades) | `user_region_progress`, `catalog_nodes.region_count`; geojson em `lib/assets/maps` (não no banco) | `features/map_quiz` | Geojson local; registro de região online-only | UI e nomes de regiões pt/en/es | Fixo: 10 por mapa concluído | Etapa de trilha apontando para o nó do mapa (P) |
| Simulados | Completo, online-only por desenho | `mock_exams`, `mock_exam_items`, `mock_exam_subject_configs` | `features/mock_exam` (27 arquivos) | Nenhum (falha rápida) | pt/en/es (101 chaves) | Servidor: 10/acerto no `finish_mock_exam` | Etapa "avaliação/simulado" de trilha (M) |
| Revisão de erros | Completo | Derivada de `user_question_progress.is_correct=false` | `features/error_review` | Cache por usuário (`errors.<locale>.<source>.<cat>`) | pt/en/es | Quiz comum | Base natural da revisão espaçada (M) |
| Favoritos | Completo (questões); teoria só na branch | `user_question_favorites`; `user_theory_favorites` (branch, não aplicada) | `features/favorites` | Fila `PendingKind.favorite` + cache | pt/en/es | Quiz comum | Unificar favoritos questão+ficha (P) |
| Desafios / meta diária | Só meta diária local de 10/dia | Sem tabela; `get_daily_question_count` | `home` (`DailyGoalCard`) | Falha offline | pt/en/es | Nenhum | Contar atividade de teoria? (decisão de produto) |
| Streak | Completo | `user_streaks`; RPC `register_activity_completion` | `features/streak`, `home` | Fila `PendingKind.streak` (com data) | pt/en/es | n/a | Reaproveitar sem mudar |
| XP / níveis | Completo | `user_xp`, `xp_awards`; RPC `award_quiz_xp` | `features/xp`, `aurudo_reaction` | Fila `PendingKind.xp` | pt/en/es | É o próprio mecanismo | Ver seção 3 |
| Estatísticas / progresso | Completo | `user_question_progress`, `get_profile_stats(p_category)`, `catalog_node_progress_by_category`, `my_subject_activity` | `features/progress`, `profile`, `home` | Cache por usuário (barras) | pt/en/es | n/a | Somar teoria/trilhas ao perfil (P) |
| Recomendações | **Não existe motor**; só ordenação de matérias por atividade e "continuar" da branch | `my_subject_activity`; `get_continue_learning` (branch) | `practice_page`, `learning_home_section` | Cache | pt/en/es | n/a | Priorizar por erros/vencimentos (M) |
| Flashcards / revisão espaçada | **Inexistente** | Nenhuma | Nenhuma | n/a | n/a | n/a | Frente nova (G) |

## 2. Seções por recurso

### 2.1 Redação e correção (Edge Function `evaluate-essay`)
- Modelo: `essay_themes` (público para quem tem acesso; `official` exige banca+ano+fonte, `supabase/essays.sql:73-97`), `essay_drafts` (único mutável), `essay_submissions` (imutável, ciclo submitted/evaluating/evaluated/failed), `essay_evaluations` (C1-C5 de 0-200, soma 0-1000, `essays.sql:196-235`), `essay_evaluation_quota`. Tradução em `essay_theme_translations` (`supabase/i18n_essay_translations.sql`).
- Sem teto diário desde `20270104000100_essay_no_daily_limit.sql` (`essay_daily_evaluation_limit()` devolve null); anti-abuso = uma correção em voo por usuário + `commercial_config.essay_min_interval_seconds` (`supabase/functions/evaluate-essay/README.md`).
- EF `supabase/functions/evaluate-essay/index.ts`: orquestra (503 `not_configured` se `ESSAY_AI_PROVIDER` suspenso, `:57-58`); chama `essay_ai_gate` (`:82`) que exige idade conhecida e autorização `ai` para menores (`20270102000100_essay_ai_minors_gate_and_reports.sql`). Provedores em `essay_ai_providers` (groq prio 1, cloudflare 2, google 3, todos `enabled=false`, `20261207000100:47-52`); prompt `essay-enem-v4`; breaker e orçamento por provedor em `essay_ai_usage`. Gemini só para adulto.
- Estado: **desligado por flag** (provedores no banco + secret). `docs/ESTADO_CONSOLIDADO.md:9` e `docs/ROADMAP.md:100` confirmam "homologada tecnicamente, desligada".
- Denúncia de correção: `report_essay_correction` + RPCs admin (`20270102000100`).
- UI: `lib/features/essay/presentation/pages/{essay_themes_page,essay_theme_page,essay_editor_page,essay_submission_page}.dart`; reação do Aurudo por faixa (`aurudo_reaction/domain/entities/essay_reaction_tier.dart`). Entrada pela matéria especial `redacao` (`subject_catalog_repository.dart:86`, `practice_page.dart:227`). Redação **não** passa por `catalog_nodes` nem por `servable_questions`.
- Offline: nenhum (`docs/OFFLINE.md`: "essays online-only"; repo usa só `.from('essay_drafts')` e `functions.invoke`, `essay_repository_impl.dart:94,255`).
- Conteúdo no repositório: **5 temas** de prática (`essays.sql:828-863`), com tradução; contagem em produção não verificada.

### 2.2 Atualidades e dossiês
- Modelo próprio, "deliberadamente fora de `catalog_nodes`" (`supabase/dossiers_schema.sql:1`): `dossiers` (área, resumo, contexto, o que aconteceu, por quê, quem, consequências, `key_takeaways`, `sources text[]`, `status`, `reference_period_start/end`, `read_minutes`), `dossier_questions` (4 alternativas, fora do escopo de 5 alternativas: `docs/content/COMPATIBILIDADE_APP_MULTI_ALTERNATIVAS.md:49`). Tradução: `dossier_translations`, `dossier_question_translations` (`i18n_atualidades_translations.sql`, 85 linhas de insert).
- RLS: `*_premium_read` via `content_access_ok()` (`20261230000102_content_gate.sql:73-85`). RPCs `get_dossiers(p_area,p_locale)` e `get_dossier_questions` (`i18n_atualidades_rpcs.sql:18,70`), SECURITY INVOKER.
- **Sem validade efetiva**: `get_dossiers` não filtra por `status` nem por `reference_period_end` (`i18n_atualidades_rpcs.sql:43-68`); na seed quase todos `reference_period_end` são nulos. Selo "Novo/Atualizado" só por timestamps (`dossier_freshness.dart`). A validade de `20261218000100_question_validity.sql` vale para `questions`, não para `dossier_questions`.
- Conteúdo da seed: 7 dossiês (1 por área do enum Dart fixo: brasil, mundoGeopolitica, economia, meioAmbiente, cienciaTecnologia, sociedade, saude) e 35 questões (5 por dossiê), pesquisados em ago/2026 (`dossiers_seed_2026_08.sql`, `dossier_questions_seed_2026_08.sql`). Produção não verificada.
- UI: `features/atualidades` (`atualidades_areas_page`, `dossier_list_page`, `dossier_detail_page`, `dossier_practice_page`); a prática usa `MultipleChoiceView` com `trackProgress:false` e repositório nomeado `'dossierQuestions'` (`dossier_practice_page.dart:27-33`, `dossier_question_repository_impl.dart`).
- Offline: dossiês em cache público `dossiers.<locale>.<area>` (`atualidades_repository_impl.dart:20`); questões do dossiê sem cache.
- Atualidades fica fora de prática rápida e simulado (`cn.subject <> 'atualidades'`: `quick_practice.sql:9`, `mock_exams.sql:199`, `20270108000500:16`).

### 2.3 Mapas (map_quiz)
- Conteúdo = 48 `.geojson` + `viewports.json` em `lib/assets/maps` (não há tabela de regiões). Cada atividade é um nó-folha de `catalog_nodes` mapeado em código: 47 UUIDs hardcoded em `lib/features/catalog/presentation/mapped_activities.dart:37`; `CatalogListPage` desvia para `MapQuizPage` (`catalog_list_page.dart:209`).
- Dados: `user_region_progress` (unique user+nó+região; RLS só SELECT) e RPC `register_region_found` (`supabase/map_quiz_progress.sql`); total por mapa em `catalog_nodes.region_count` (seed espalhado em `map_quiz_progress.sql` e `catalog_seed_geografia_*.sql`). O progresso do nó para mapas usa `region_count` x regiões encontradas.
- Offline: assets locais, mas `registerRegionFound` é chamada direta, **sem fila** (`progress_repository_impl.dart:206-221`; `PendingKind` só tem answer/xp/favorite/streak).
- i18n: UI 21 chaves x3; nomes de região por tabela de tradução en/es sobre o `nome` pt-BR do geojson (`map_region_names.dart`, teste falha se faltar nome).
- XP: `award_quiz_xp` com valor fixo 1 "acerto" = 10 por mapa terminado, mesmo com dezenas de regiões (`map_quiz_page.dart:270-273`, chamada em `:331`).

### 2.4 Simulados (mock_exam)
- Tabelas: `mock_exams` (status in_progress/finished/abandoned, 1-180 questões), `mock_exam_items` (ordem de questões e alternativas congelada), `mock_exam_subject_configs` (`supabase/mock_exams.sql:43,79,88`). RLS só SELECT próprio.
- RPCs: `get_mock_exam_availability(p_category)` (versão em conjunto, `20270108000500`), `create_mock_exam(p_config, p_category)` (`20261217000100:38-39`), `get_active_mock_exam`, `set_mock_exam_position`, `get_mock_exam_items`, `answer_mock_exam_item`, `finish_mock_exam`, `abandon_mock_exam`, `get_mock_exam_summary/result` (`mock_exams.sql:190-765`). Modo prova: sem `is_correct`/`correct_index` durante a prova (`mock_exams.sql:7-16`); só no `finish_mock_exam` grava `user_question_progress` (source `mock_exam`, `:639-648`) e paga XP (`:650`).
- Acoplamento com catálogo: sorteia de `servable_questions` por matéria/dificuldade, exclui `atualidades`, respeita categoria (regra "sem categoria = enem/vestibular").
- UI: `features/mock_exam` (setup, sessão, resultado, revisão). Offline: **proibido por desenho** (`docs/OFFLINE.md`, seção "Simulado: online-only"; `mock_exam_repository_impl.dart:211` falha rápida). i18n: 101 chaves x3.

### 2.5 Revisão de erros
- Sem tabela própria: erro = linha de `user_question_progress` com `is_correct=false`; reresponder acerta e "resolve" (`supabase/error_review_schema.sql:1-6`). Coluna `source in ('practice','mock_exam')` (`error_review_by_source.sql:21-23`).
- RPCs vigentes: `list_pending_error_topics(p_locale,p_source,p_category)` e `get_wrong_questions_for_node(p_node,p_locale,p_category)` (`20261217000100:200-258`), SECURITY INVOKER, agrupam por nó-folha, ordenam por `last_wrong_at`.
- UI `features/error_review` (lista por tópico, prática com `'reviewQuestions'`). Cache por usuário (`error_review_repository_impl.dart:31-36`). i18n 8 chaves x3.
- **Limite estrutural**: guarda só a **última** resposta (unique user+question), sem histórico, contagem de tentativas, data de vencimento nem "intervalo". Não serve de motor de espaçamento sem tabela nova.

### 2.6 Favoritos
- Questões: `user_question_favorites` (pk user+question), única tabela com policies de escrita direta (`supabase/favorites_schema.sql:6-26`); RPCs `list_favorite_topics(p_locale,p_category)` e `get_favorite_questions_for_node` (`20261217000100:263-300`). Offline: fila `PendingKind.favorite` + cache (`favorites_repository_impl.dart:116,141`).
- Teoria (só na branch): `user_theory_favorites` (policy só SELECT, escrita por RPC `set_theory_favorite`, migration `:184,284-285,704-717`); sem fila offline.
- UI `features/favorites` (4 páginas, prática de favoritas com `MultipleChoiceView`). i18n 11 chaves x3.

### 2.7 Desafios, meta diária e recomendações
- Não há desafios, missões nem recomendações (grep em `lib` sem motor). Só: meta diária de 10 questões/dia **definida no cliente** (`daily_goal.dart:10`, `defaultTarget = 10`), computada por `get_daily_question_count` = questões distintas de `user_question_progress` com `updated_at` hoje ∪ itens de simulado respondidos hoje (`mock_exams.sql:819-840`).
- "Recomendação" real: `my_subject_activity(p_category)` ordena matérias do Praticar pelo que o aluno já estudou (`20261216000100`); na branch, `get_continue_learning` (`20270110000100:570`) e `LearningHomeSection` em `home_page.dart:117`.

### 2.8 Estatísticas e progresso
- `get_profile_stats(p_category)` devolve só total/acertos de `user_question_progress` (`20261217000100:320-321`; original `profile_stats.sql:13-22`). `catalog_node_progress_by_category` (perf em `20270109000100`) e contadores `catalog_node_question_stats` (`20270111000100`), `practice_overview`, `catalog_children_overview`, `get_catalog_questions_page` (`20270111000200`).
- UI: `features/progress` (`ProfileStatsCubit`), exibido no Perfil; barras por nó em `CatalogListPage`. Cache de barras por usuário.
- Tabelas de apoio: `user_activity` (via `touch_activity`), `user_question_progress`. Testes SQL locais: `test_subject_activity.sql`, `test_category_user_features.sql`.

### 2.9 Streak e XP
- Ver seção 3 (mecanismo). Streak: `user_streaks` + `register_activity_completion(p_activity_date)` (`streaks_schema.sql:108-165`, versão com data em `offline_sync_dates.sql:97`), fuso fixo America/Sao_Paulo, **idempotente por dia**. XP: `user_xp` + ledger `xp_awards`; nível = `totalXp ~/ 100 + 1` (`user_xp.dart:12,18`).
- Reações do Aurudo (`features/aurudo_reaction`, 20 arquivos): resolvedor compara snapshot antes/depois de XP, streak e meta (`aurudo_activity_completion.dart`); ledger local de reações já celebradas (`aurudo_reaction_ledger.dart`).

### 2.10 Acesso / paywall
- Binário, sem tiers por recurso: `content_access_ok()`; políticas `*_premium_read` em questões, dossiês e temas (`20261230000102:73-85`), em Teoria/Trilhas também (`20270110000100:242-263`). Cliente: `openPaywallIfBlocked` em `practice_page.dart:216`, `practice_options_list.dart:34` e `learning_navigation.dart`. O servidor é a verdade (`PT402 premium_required`).
- Parceiros/professores leem agregados do aluno (ver seção 3, "painel do parceiro").

## 3. Riscos de XP/pontuação ao integrar novos recursos

**Como o XP é concedido hoje (4 caminhos, todos no mesmo ledger `xp_awards`, unique `(user_id, attempt_id)`):**

| Caminho | Quem decide o valor | attempt_id | Evidência |
|---|---|---|---|
| Quiz (prática, rápida, Atualidades, favoritos, revisar erros) e mapa | **Cliente** informa `p_correct_count`; servidor multiplica por 10 | UUID gerado no cliente por deck (`generateAttemptId`, `id_generator.dart:8`; novo a cada `load()`/retry, `multiple_choice_cubit.dart:84`) | `quiz_xp_ledger.sql:46-75`; `multiple_choice_view.dart:415`; `map_quiz_page.dart:331` |
| Simulado | Servidor (correção própria) | `p_mock_exam_id` | `mock_exams.sql:650` |
| Redação corrigida | Servidor, +50 fixo | `p_submission_id` | `essays.sql:773-783` |
| Teoria/Trilhas (branch) | **Nenhum XP**; só streak em `record_track_step_progress` | n/a | `20270110000100:779` |

**Pontos de dupla contagem e fraquezas existentes (relevantes para qualquer recurso novo):**
1. `award_quiz_xp` **confia no `p_correct_count` do cliente, sem teto nem validação** (`quiz_xp_ledger.sql:46-66`; nenhuma migration posterior a redefine; só ajuste de grants em `20270105000300`). Um recurso novo que a reutilize herda a confiança; um flashcard/revisão com milhares de "acertos" poderia inflar XP.
2. **Não há deduplicação por questão**: cada nova tentativa (novo `attempt_id`) paga 10 por acerto de novo, inclusive nas mesmas questões. Revisão espaçada, que repete questões por desenho, multiplicaria XP se pagasse por acerto.
3. `attempt_id` é um namespace único por usuário compartilhado por quiz, simulado e redação: um id determinístico (ex.: hash da etapa) paga **uma única vez para sempre**, o que pode ser desejado (marco de trilha) ou um bug (revisão diária).
4. O simulado paga no servidor, mas o cliente ainda registra streak (`mock_exam_session_page.dart:184`) e só lê snapshot na tela de resultado (`mock_exam_result_page.dart:171`, `includeDailyGoal:false`): chamar `awardAndResolveReaction` também no simulado dobraria o fluxo de reação e confundiria a meta diária.
5. Mapa paga fixo por mapa, não por região; reabrir/refazer o mapa gera novo `attempt_id` e paga outra vez.
6. Dossiê (`trackProgress:false`) paga XP pelo quiz mas **não grava progresso** nem conta na meta diária: precedente de XP sem rastro em `user_question_progress`.
7. A meta diária conta **questões distintas** com `updated_at` hoje (`mock_exams.sql:826-835`); reresponder a mesma questão no mesmo dia não soma. Teoria lida e flashcard virado não contam; uma revisão que reuse `register_question_answered` só soma a primeira resposta do dia por questão.
8. Streak é idempotente por dia (`streaks_schema.sql:132-137`): chamar `register_activity_completion` de vários recursos é seguro; nunca implementar streak à parte.
9. Fila offline: `PendingKind.xp` reaproveita o `attemptId` (`xp_repository_impl.dart:35-60`), idempotente. Um novo recurso offline precisa de novo `PendingKind` + handler e RPC idempotente, senão perde ou duplica.
10. **Painel de parceiro/professor** lê respondidas, acerto, redações, XP, streak e dias ativos só de `user_question_progress`, `essay_*`, `user_xp`, `user_streaks` (`20261213000100:148-210`; `20261127000100:194-230`) e depende de consentimento de compartilhamento (`study_sharing_*`). Tabelas novas (teoria, flashcards, revisão) ficam fora e **não devem** ser expostas sem estender o consentimento (LGPD, menores).

**Regras para integrar:**
- Nenhum recurso novo deve conceder XP por conta própria nem tocar `user_xp`/`xp_awards` direto. Se conceder, só pela via servidor-calculada (como `finish_mock_exam`/`complete_essay_evaluation`) com `attempt_id` determinístico e valor derivado de dados que o servidor conhece, nunca de um contador enviado pelo cliente.
- Teoria lida, flashcard virado e etapa de trilha: **sem XP** (como na branch hoje) e só streak (`register_activity_completion`), até haver decisão de produto e correção do item 1.
- Revisão espaçada de questões: reaproveitar `register_question_answered` para o histórico atual e **não** chamar `award_quiz_xp` (ou chamar com tetos/dedup por questão/dia a criar).
- Qualquer novo "acerto" deve alimentar `user_question_progress` por `register_question_answered` (última resposta vale), preservando barras de domínio, revisão de erros e meta diária.
- A coluna `source` tem `check in ('practice','mock_exam')` (`error_review_by_source.sql:21-23`): um novo tipo (revisão, flashcard) exige alterar o check.

## 4. Oportunidades de integração (priorizadas)

| # | Recurso | Gancho concreto | Destino | Esforço |
|---|---|---|---|---|
| 1 | Revisão de erros | `user_question_progress.is_correct=false` + `updated_at` já definem "o que errei e quando"; adicionar tabela `user_review_schedule` (question_id, due_at, intervalo, facilidade, repetições) preenchida por `register_question_answered` e filtro "vencidas hoje" em `list_pending_error_topics` | Revisão espaçada | M |
| 2 | Trilhas x Simulado | `learning_track_steps.kind` já prevê `practice/review/assessment/mock` (check em `20270110000100:125`); etapa `mock` chamaria `create_mock_exam` com a config da trilha | Trilhas | M |
| 3 | Redação | Notas C1-C5 de `essay_evaluations` (`essays.sql:196-235`) apontam competência fraca; ligar `essay_themes`/competência a fichas e etapas de trilha de Redação/Português; IA desligada: ligar só a navegação de temas e fichas | Teoria/Trilhas | M |
| 4 | Favoritos | Já existe `user_theory_favorites`; unificar a aba Favoritos em questão+ficha (RPC `list_favorite_*` ganha tipo) e permitir "favorito -> flashcard" | Teoria/Flashcards | P |
| 5 | Mapas | `mappedActivities` é por UUID de nó; permitir que `learning_track_step_nodes` aponte para nó de mapa e abra `MapQuizPage` (progresso por `region_count`) | Trilhas | P |
| 6 | Atualidades | Dossiê tem `key_takeaways` e perguntas próprias: candidatos a cartões; ligar dossiê a tópico de catálogo exigiria coluna nova (hoje desacoplado); priorizar aplicar validade (`status`/`reference_period_end`) no `get_dossiers` | Flashcards/Teoria | M |
| 7 | Home/Progresso | `get_profile_stats` e `home_page.dart:117` já têm "continuar"; somar fichas lidas/etapas concluídas ao perfil e ao `HomeSummaryCubit`; decidir se teoria conta para a meta diária | Trilhas/Teoria | P |
| 8 | Recomendações | `my_subject_activity` + erros pendentes + vencimentos alimentam "o que estudar hoje" | Revisão espaçada | M |
| 9 | Flashcards | Não existe nada: unidade-card = questão (reuso de `questions`) ou ficha/dossiê; tabelas e RPCs novas, idempotentes, com fila offline própria | Flashcards | G |

## 5. Lacunas exportáveis ao ChatGPT (somente inventário, sem preencher)

- **Temas de redação**: 5 temas de prática no repositório (`essays.sql:828`), sem temas oficiais (ENEM/vestibular/concurso) e sem textos motivadores na seed (o insert não preenche `supporting_texts`, default `[]`); catálogo por objetivo não existe (a tabela não tem categoria).
- **Atualidades**: 7 dossiês/35 questões datados de ago/2026 sem `reference_period_end` e sem renovação; sem rotina de revisão; 4 alternativas fixas; área fixa em enum Dart (7).
- **Mapas**: 47 atividades; tabela de conteúdo ausente (geojson em assets); `region_count` conferir contra geojson; sem explicações pedagógicas por região.
- **Teoria/Trilhas** (já mapeado em `docs/learning/PENDENCIAS.md`): fichas sem revisão humana, 7 assuntos sem ficha, nenhuma tradução en/es, 14 trilhas em rascunho.
- **Questões de revisão**: não há marcação de questões "essenciais" para cartões nem campo de resposta curta (todas são múltipla escolha de 4-5 alternativas).
- **Metas/desafios**: sem catálogo de desafios; meta diária fixa (10) no cliente.
- **Traduções**: temas de redação e dossiês dependem de `*_translations`; novos conteúdos exigem en/es (a RPC cai no pt-BR por `coalesce`).

## 6. Não verificado

- Contagens e flags em **produção** (temas de redação, dossiês, provedores de IA, `essay_min_interval_seconds`, `commercial_config`); tudo acima vem do repositório e de docs, não do banco.
- Se a Edge Function `evaluate-essay` está implantada e com quais secrets.
- Se `offline_sync_dates.sql` e demais SQLs soltos (`supabase/*.sql`) estão aplicados no remoto; assumi que sim pelo uso em migrations e `docs/learning/_inv_supabase.md`.
- Se existe subject `atualidades` em `catalog_nodes` (o código o exclui de simulado/prática rápida; o app o trata como "extra", `subject_catalog_repository.dart:86`).
- Nenhum teste Flutter/SQL foi executado; contagens de testes por feature foram só de arquivos.
- Conteúdo de `docs/learning/plataforma/ARQUITETURA_FLASHCARDS_E_REVISAO.md` (arquivo de outra frente, não aberto).
- Comportamento real de RLS/grants por papel (leitura estática das migrations).
