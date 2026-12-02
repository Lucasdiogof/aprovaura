-- Etapa 02 / A: o conteudo oculto (revisao, aposentada, expirada, quarentena) deixa de ser legivel pela API.
-- Criterio unico: app_private.hidden_question_ids() (ver 20270105000100). As policies de leitura de questions,
-- question_translations e question_categories passam a exigir acesso ao conteudo E que a questao nao esteja oculta.
-- Efeito nas RPCs invoker que leem questions (historico, favoritos, simulado, revisao, estatisticas): ocultas somem
-- do conteudo, mas user_question_progress/favoritos/mock_exam_items do aluno permanecem intactos (so o conteudo some).
-- service_role/postgres (importacao, traducao, admin) ignoram RLS e nao sao afetados.
drop policy if exists questions_premium_read on public.questions;
create policy questions_premium_read on public.questions for select
  using ((select public.content_access_ok()) and id not in (select app_private.hidden_question_ids()));
drop policy if exists question_translations_premium_read on public.question_translations;
create policy question_translations_premium_read on public.question_translations for select
  using ((select public.content_access_ok()) and question_id not in (select app_private.hidden_question_ids()));
drop policy if exists question_categories_premium_read on public.question_categories;
create policy question_categories_premium_read on public.question_categories for select
  using ((select public.content_access_ok()) and question_id not in (select app_private.hidden_question_ids()));
