-- Questões com 4 OU 5 alternativas (A-D / A-E). Fora do escopo: certo/errado e 2, 3 ou 6+ alternativas (rejeitadas).
-- ADITIVA e REVERSÍVEL (rollback: supabase/rollbacks/20270107000100_five_options_support.down.sql). Não altera nenhuma questão existente.
--
-- 1) Staging: o check "exatamente 4" e "correct_index 0..3" vira "4 ou 5" e "0..tamanho-1" (valida o comprimento real do array).
-- 2) questions: passa a ter a mesma validação (hoje não tinha nenhuma; as 13.870 existentes têm 4 alternativas e gabarito válido).
-- 3) question_translations: tradução precisa ter o mesmo número de alternativas da original (trigger; as RPCs já caíam no PT quando divergia).
-- 4) Compatibilidade com apps antigos: questão de 5 alternativas só é SERVIDA a cliente que declara suporte (cabeçalho
--    x-aura-options-max >= 5). Sem o cabeçalho (todas as versões publicadas até hoje) a questão é tratada como oculta pelo mesmo
--    ponto central que já esconde quarentena/revisão (app_private.hidden_question_ids), que alimenta as policies de questions,
--    question_translations, question_categories e a view servable_questions: nenhuma RPC/fluxo mostra 4 de 5 alternativas.
--    service_role/postgres (importação, tradução, admin) não são afetados.

-- 1) Staging --------------------------------------------------------------------------------------------------------------
alter table content_question_staging drop constraint if exists content_question_staging_options_check;
alter table content_question_staging drop constraint if exists content_question_staging_correct_index_check;
alter table content_question_staging
  add constraint content_question_staging_options_check check (cardinality(options) in (4, 5)),
  add constraint content_question_staging_correct_index_check check (correct_index >= 0 and correct_index < cardinality(options));

-- 2) questions ------------------------------------------------------------------------------------------------------------
alter table questions drop constraint if exists questions_options_count_check;
alter table questions drop constraint if exists questions_correct_index_range_check;
alter table questions
  add constraint questions_options_count_check check (cardinality(options) in (4, 5)),
  add constraint questions_correct_index_range_check check (correct_index >= 0 and correct_index < cardinality(options));

-- 3) Traduções ------------------------------------------------------------------------------------------------------------
create or replace function app_private.check_translation_options()
returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare v_n int;
begin
  select cardinality(options) into v_n from public.questions where id = new.question_id;
  if v_n is not null and cardinality(new.options) <> v_n then
    raise exception 'tradução (%) com % alternativas; a original tem %', new.locale, cardinality(new.options), v_n
      using errcode = 'check_violation';
  end if;
  return new;
end $$;
revoke all on function app_private.check_translation_options() from public, anon, authenticated;
drop trigger if exists question_translations_options_match on question_translations;
create trigger question_translations_options_match before insert or update of options, question_id on question_translations
  for each row execute function app_private.check_translation_options();

-- 4) Proteção de clientes antigos -----------------------------------------------------------------------------------------
create index if not exists questions_five_options_idx on questions (id) where cardinality(options) > 4;

create or replace function app_private.client_supports_five_options()
returns boolean language sql stable set search_path = pg_catalog, auth as $$
  select coalesce(auth.role(), 'internal') not in ('anon', 'authenticated')
      or coalesce(
           case when (coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json ->> 'x-aura-options-max') ~ '^[0-9]{1,2}$'
                then (current_setting('request.headers', true)::json ->> 'x-aura-options-max')::int end, 0) >= 5
$$;
revoke all on function app_private.client_supports_five_options() from public, anon;
grant execute on function app_private.client_supports_five_options() to authenticated, service_role;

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
  union
  select q.id from public.questions q
  where cardinality(q.options) > 4 and not app_private.client_supports_five_options()
$$;
notify pgrst, 'reload schema';
