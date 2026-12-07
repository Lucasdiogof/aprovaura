-- Reverte 20270107000100. Falha (de propósito) se já existir questão/staging com 5 alternativas: remova-as ou aposente-as antes.
create or replace function app_private.hidden_question_ids()
returns setof uuid
language sql stable security definer
set search_path = pg_catalog, public
as $$
  select p.question_id from public.question_provenance p
  where p.review_state in ('em_revisao', 'aposentada')
     or (p.expires_at is not null and p.expires_at < current_date)
  union
  select f.question_id from public.question_quality_flags f where f.estado = 'quarentena'
$$;
drop function if exists app_private.client_supports_five_options();
drop index if exists questions_five_options_idx;
drop trigger if exists question_translations_options_match on question_translations;
drop function if exists app_private.check_translation_options();
alter table questions drop constraint if exists questions_options_count_check;
alter table questions drop constraint if exists questions_correct_index_range_check;
alter table content_question_staging drop constraint if exists content_question_staging_options_check;
alter table content_question_staging drop constraint if exists content_question_staging_correct_index_check;
alter table content_question_staging
  add constraint content_question_staging_options_check check (cardinality(options) = 4),
  add constraint content_question_staging_correct_index_check check (correct_index between 0 and 3);
notify pgrst, 'reload schema';
