# Flashcards — checkpoint técnico independente
Base: 2bff02bbc2b556456ef1fbc41ac2df674aab1028.
**Rascunho de implementação, não homologado. Não aplicar em produção.**

Migration proposta: 20270112000300_flashcards_srs.sql (confirmar ausência de colisões ao integrar com a frente de teoria). Nenhum arquivo compartilhado alterado. Rollback recusa apagar conteúdo/progresso; archive/restore com dados ainda pendente.

## Contrato e decisões
- ID FC estável, catálogo real (FK + validação matéria), referências e tags JSON, traduções en/es vinculadas à versão. Fallback pt-BR quando a tradução não corresponde à versão.
- Importação unitária service_role por content_upsert_flashcard(p_record); compatível com a lista flashcards de flashcards_seed.json 1.1.0. CLI independente apply_flashcards_to_db.py (dry-run por padrão, URL local explícita, --apply --confirm-disposable); depende de jsonschema e psycopg. Valida schema; para regras semânticas, sempre gerar seed via batch_to_seed.py. Campos editoriais externos não publicam; exige revisão humana sempre. Nova versão despublica até aprovação explícita; repetição idêntica é no-op. source_sheet_id guarda source_id textual para aceitar ficha ainda não importada; resolução para UUID pendente.
- Revisão explícita content_review_flashcard, restrita ao serviço; confere a identidade em auth.users e app_admins; falta integrar a autenticação editorial administrativa. Não chamar com identidades fabricadas.
- Log por (user_id, id UUID), cronológico (reviewed_at,id), deduplica mesmo payload e rejeita conflito. Lock transacional por usuário serializa sincronização/suspensão. Timestamp RFC3339 com offset, tolerância +5min/-90 dias. Replay dos cartões afetados; otimização incremental pendente.
- Sem XP, streak ou linhas pré-criadas. Suspensão explícita cria uma linha; reviews só nascem em interação.
- SM-2 v1: Errei 1 min, ease -0,20, lapse apenas em review; Difícil em aprendizado 10min e ease -0,15, em revisão 1,2x; Bom primeiro 10min, próximo 1 dia, após graduação 6 dias e depois ease x intervalo; Fácil novo 4 dias, em revisão 1,3x ease x intervalo, ease +0,15. Ease [1,30;3,50]; fuzz inteiro determinístico ±5% em intervalos >=7 dias; segundos UTC; limite de intervalo 36500 dias (não de cartões). Reps é passo quando em learning/relearning.
- Fila: vencidos primeiro, novos estáveis por id; limite padrão sessão 20/novas 10, teto de payload 100, lote review 200; orçamento diário de novas é soft (não recusa eventos offline). Categoria explícita. Nó exato, não descendentes.
- Overview agrega por nó sem textos; Home lê índice de vencimentos do usuário; histórico por cursor (reviewed_at,id). Ainda sem benchmark, resumo do catálogo deve ganhar contadores se necessário; contagem de novas do dia usa first_reviewed_at/index.
- RLS habilitada; sem grants de tabela para alunos; definer com search_path fixo, auth.uid e content_access_ok. Sem acesso direto de alunos ao conteúdo, versões ou histórico.
- Sem tocar em produção, sem conteúdo real, sem merge/deploy.

## Pontos de integração não alterados
CatalogListPage / LearningHomeSection: usar disponibilidade/resumo para abrir página de flashcards, esconder quando indisponível. learning_navigation.dart: callback por catalog_node_id. get_continue_learning: futura integração; não modificar nesta frente sem coordenação. Revisão de erros: CTA por nó. OfflineCache.clearProtectedContent hoje só remove questions/qpages públicos: antes de qualquer cache de cartas adicionar limpeza do namespace privado fc.session e estado em memória na perda de acesso; fila persistente separada sem corpo de cartão. Não habilitar cache até esse ponto estar testado.

## Pendências de homologação
SQL/RLS/concurrency/import/rollback em PostgreSQL descartável, executar testes Dart scheduler/paridade (implementação e vetores adicionados), repo/cubit/UI/i18n, sessão persistente e retomada, offline, CI/analyze, testes widgets, emulador e screenshots, performance com 100k+ sintéticos, coordenação de migrações e integração de trilhas. Nenhum teste Flutter/SQL executado no ambiente atual.

## Cliente isolado (checkpoint 3)
Implementados modelos, interface de repositório, transporte Supabase para overview/session/submit/due/history, cubit de sessão online e tela de frente/verso/notas pt/en/es. Reutiliza TheoryMarkdown, AppButton, ModernAppBar, AppAuraLoader e appHorizontalPadding sem modificar componentes compartilhados. Cubit retém UUID em memória até confirmação; troca de conta invalida o deck; não persiste texto protegido. Não roteado. Para abrir, o integrador cria FlashcardSessionCubit(repo, scope)..load() sob BlocProvider e FlashcardSessionPage(topicTitle: ...), com LocaleCubit existente. Deve conectar invalidate ao ciclo de acesso, antes de habilitar a rota. Ainda faltam página de overview/histórico, retomada persistente, fila offline durável, callbacks globais de acesso, testes e QA visual. Não se considera a experiência completa.
