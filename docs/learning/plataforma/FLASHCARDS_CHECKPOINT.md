# Flashcards — checkpoint técnico, etapa 02

**Não homologado. Não aplicar em produção.** Branch independente `feat/flashcards-spaced-repetition`. Base desta etapa: `60945e347f28f5329c07bce8535458917f481f4a`. Consulte `FLASHCARDS_HOMOLOGACAO_LOCAL.md` para execução. Nenhum worktree, Actions, deploy, merge ou migration remota nesta etapa.

## Banco e algoritmo

Migration aditiva `20270112000300_flashcards_srs.sql` (ainda não aplicada; alterações consolidadas nela). Oito tabelas: flashcards, flashcard_categories, flashcard_translations, flashcard_versions, flashcard_translation_versions, flashcard_import_batches, user_flashcard_state, user_flashcard_reviews. Catálogo real via FK e conferência de matéria; source_sheet_id textual aceita ficha ainda não importada.

Log de revisão com UUID estável por usuário; idempotência verifica o payload original. Lock transacional por usuário; ordenação (reviewed_at,id). Atualização incremental lê só o sufixo novo após watermark persistido; primeiro evento, evento atrasado ou empatado anterior ao watermark aciona replay integral. O estado derivado inclui last_review_id; suspensão é preservada. Limites de relógio +5 min/-90 dias, timestamps UTC com offset. Eventos de conteúdo despublicado/versão alterada são rejeitados; duplicatas já aceitas continuam idempotentes. Algoritmo SM-2 v1, campos algo/algo_version reservam identificação para evolução; FSRS exige migração futura e política de conversão/replay.

SM-2: Errei 1 min, ease -0,20, lapse apenas em review; Difícil em aprendizado 10min e ease -0,15, em revisão 1,2x; Bom primeiro 10min, próximo 1 dia, após graduação 6 dias e depois ease x intervalo; Fácil novo 4 dias, em revisão 1,3x ease x intervalo, ease +0,15. Ease [1,30;3,50]; fuzz inteiro determinístico ±5% em intervalos >=7 dias; segundos UTC; teto intervalo 36500 dias. Nenhum XP, streak ou progresso pré-criado.

Sessão mixed/due/new; vencidos primeiro; orçamento diário global soft = max(0, limite diário - novos já estudados no dia em America/Sao_Paulo); só então limita às vagas da sessão. Defaults 20/10, teto de payload 100, lote review 200. Limites parametrizáveis pelo escopo, sem preferência persistente de usuário ainda. Nó exato, não descendentes. Categoria null = sem filtro.

Overview agrega totais publicados por nó separadamente do progresso esparso, sem textos. Stats pessoais: studied (primeira revisão), learned (fase review, não prova de memorização definitiva), due, overdue (antes de hoje), reviews_today e grades_today. Sem porcentagem fictícia de retenção. History cursor (reviewed_at,id), 50 por página. Home pode usar get_due_summary sem carregar catálogo. Benchmark reproduzível 5k/50k/100k/500k; sem resultado medido ainda. Totais do catálogo continuam calculados em leitura; considerar contadores somente após evidência.

## Editorial e importação

Contrato 1.1.0 preservado, não altera schemas/adapter compartilhados. CLI apply_flashcards_to_db.py recebe flashcards_seed.json e --translations traducoes_fora_do_lote.json, filtra outros tipos, valida schema e prefixo ID, RPC valida catálogo e categorias. Dry-run por padrão; DB local explícito, --apply --confirm-disposable --batch-id para commit. Transação única e relatório JSON com digest SHA-256, resultados e ID de lote; lote repetido igual no-op, digest divergente rejeitado. Sem publicação automática.

Tradução tem source_version e revision independentes; nova tradução/correção volta a não aprovada, histórico preservado, não altera versão original, progresso, publicação da fonte. Repetir payload antigo não reverte revisão atual. Só serve tradução aprovada da versão atual; fallback pt-BR. RPCs editoriais restritas ao service_role, verificam admin em auth.users/app_admins; backoffice humano autenticado ainda precisa ser integrado (não passar ID arbitrário do cliente). Novas versões do conteúdo-fonte despublicam até revisão humana.

## Cache, retomada e sincronização

FlashcardRuntime usa AccessRepository/AccessCubit e ConnectionMonitor existentes. Autorização vinculada ao usuário ativo; enforcement offline exige grant assinado válido e não expirado, sem novo bypass. Conteúdo protegido em offline.v1.usr.<uid>.fc.session.<locale>.<id>; um ponteiro ativo por conta. Diário offline.v1.fc.journal.<uid> guarda metadados, cursor, frente/verso revelado e avaliações, sem Markdown. Escrita deck -> ponteiro -> limpeza do antigo. Avaliar persiste UUID original + avanço no mesmo registro antes de atualizar UI. Resposta parcial remove somente accepted/duplicates confirmados; rejeições definitivas preservadas e exibidas no hub; falhas transitórias ficam pendentes. Limite local de 10k eventos pendentes, sem descarte automático; erro se não couber. Isso não limita o catálogo. Rejeições preservadas até limpeza explícita/exclusão de conta.

Logout/troca/perda de acesso limpa textos e estado da tela; fila permanece para a mesma conta, nunca enviada como outra. Exclusão da conta remove fila. Troca de idioma invalida deck antigo, não muda o progresso. Reconexão consulta validate_flashcard_session para conferir publicação, versão base e revisão de tradução; se inválido, busca sessão nova. Offline não pode conhecer despublicação remota antes de conectar. SharedPreferences segue padrão do projeto, mas a atomicidade aqui é lógica, não garantia de fsync ou transação entre processos/abas; homologar encerramento abrupto e concorrência web. Se exigência de durabilidade for mais forte, trocar journal por storage transacional mantendo o contrato.

## UI e integração

Hub, sessão, histórico, listagem lazy por matéria e tópicos expansíveis, estatísticas, retomada, empty/loading/error, PT/EN/ES; componentes existentes e temas do app. Navegação independente via FlashcardNavigation.openHub, openSession, openHistory. (Superado pela atualização final abaixo.) Nenhum CTA inserido na Home, Catálogo, teoria, trilhas ou revisão de erros ainda. Integração após QA por disponibilidade real, scope exato, categoria; continuar estudando pode consumir resumeScope local. Não fazer consultas por cartão nem baixar deck na Home.

Arquivos compartilhados alterados de forma pontual após conferir a frente de teoria: lib/core/cache/offline_cache.dart, lib/core/di/injection_container.dart, lib/features/auth/data/auth_repository_impl.dart. Reconciliar se outra sessão os alterar. A invalidação de versão das questões não apaga a sessão de flashcards. Não alterar migrations anteriores.

## Testes e restrições

Escritos SQL SM-2, incremental/replay, RPCs/limites/grants/Premium/traduções/paginação, concorrência Python, benchmark, importador e Dart scheduler/repository/store/cubit/widget. Ainda não executados. Sem SDK Flutter, PostgreSQL ou emulador nesta sessão. Sem capturas de tela; não inventar resultados. Rollback vazio e recusa com dados devem ser verificados; não há rollback destrutivo/arquivo histórico de produção. Validar colisões de migrations ao integrar, executar analyze e suites, QA de autorização real e persistência em dispositivo, depois integrar CTAs. O roteiro detalhado é obrigatório antes de qualquer promoção.

## Atualização 12/12/2026 — homologação técnica

Base de infra integrada; analyze limpo; `flutter test` 1625 ok; SQL 27 grupos ok; benchmark com `overview` otimizado (500k: 2,8 s -> 0,38 s); multi-abas Web corrigido; testes offline ampliados; RPCs administrativas de revisão; preferências; etapas de trilha `flashcards`/`error_review`; entrada na Home. Migração única `20270112000300_flashcards_srs.sql` (rollback seguro). Detalhes e pendências em `FLASHCARDS_HOMOLOGACAO_LOCAL.md` seção 0. Não aplicado em produção.


## Atualização final 12/12/2026 — etapa de homologação e integração
Lock entre abas Web (Web Locks, 400/400 em Chrome real); critérios verificáveis para etapas `flashcards`/`error_review` (RPCs `get_study_step_status`, `next_flashcard_node`, `complete_study_step`, gatilho, sem XP/sequência); etapa multi-tópico sem baixar cartões; botão "Memorizar" na teoria por `get_flashcard_node_availability`; tela editorial no painel (`/partners/flashcard-review`, RPCs `admin_list_flashcard_reviews` com filtros/paginação e `admin_get_flashcard_history`); QA visual com repositórios falsos (achou e corrigiu `MaterialLocalizations` do pacote errado no histórico, que falharia em produção); sonda de durabilidade em emulador; desempenho em 500k (ver homologação). Sem migration em produção, merge, deploy nem Actions. O trecho "Nenhum CTA..." acima está superado.

## Fechamento da frente (12/12/2026)
Lock Web com fallback seguro (lease em localStorage que FALHA em vez de seguir sem exclusão) e pausa de 15 ms dentro do lock; prova em Chrome real com o código do app (149/299 sem lock; 299 em 16/16 rodadas com lock); diário pré-existente preservado; consultas do painel e do Memorizar medidas (Memorizar agora 1 consulta por abertura); QA com GoTrue+PostgREST reais (14/14) e teste Dart de contrato; `test_apply_to_db.py` explicado (fixture, não regressão). Detalhes e pendências reais em `FLASHCARDS_HOMOLOGACAO_LOCAL.md`.

## Acabamento (12/12)
- Hub compacto (ações lado a lado, desempenho antes das matérias), pergunta em destaque (`TheoryMarkdown.scale`), notas coloridas com ícone (error/warning/success + azul local, sem token info), CTA "Ver assinatura" no bloqueio Premium (`/assinatura`).
- Histórico: datas no idioma do app (o harness não definia `locale`; o app já definia). Testes de idioma/fallback em `flashcard_locale_test.dart`.
- Diário Web agora em IndexedDB (`flashcard_idb_web.dart`) com migração do diário antigo de localStorage (`MigratingJournalBackend`): grava, lê de volta e só então apaga a chave antiga; gravação não confirmada lança. Prova com 2 abas reais (`tool/device_probe/web_probe_journal.dart`): 10/10 rodadas, pending == avaliações confirmadas (60).
- Não feito: app autenticado no emulador contra Auth/PostgREST locais (exige proxy /auth/v1,/rest/v1 + APK + semeadura); segue só o probe e o teste de contrato real.
