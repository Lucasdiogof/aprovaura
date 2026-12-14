-- Reverte 20270110000100_licensed_question_sources.sql.
-- Seguro: RECUSA reverter se já houver questão ou staging com origem 'licenciada_aberta' (reverter antes por content_unpromote_batch
-- e removendo o staging do lote). Não toca em questões, catálogo nem dados de usuário.
do $$ begin
  if exists (select 1 from question_provenance where origin = 'licenciada_aberta')
     or exists (select 1 from content_question_staging where provenance ->> 'origin' = 'licenciada_aberta') then
    raise exception 'há conteúdo licenciado gravado; reverta os lotes antes de remover a origem licenciada_aberta';
  end if;
end $$;

-- Função de promoção volta à versão de 20261209000100 (cópia literal).
create or replace function content_promote_batch(p_batch_code text, p_topic_map jsonb)
returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_batch content_batches%rowtype;
  r content_question_staging%rowtype;
  v_node uuid;
  v_qid uuid;
  v_n int := 0;
begin
  select * into v_batch from content_batches where code = p_batch_code for update;
  if not found then raise exception 'lote % inexistente', p_batch_code; end if;
  for r in select * from content_question_staging where batch_id = v_batch.id and validation_state = 'publicavel'
           and promoted_question_id is null order by source_key loop
    v_node := nullif(p_topic_map ->> r.topic_key, '')::uuid;
    if v_node is null or not exists (select 1 from catalog_nodes where id = v_node) then
      raise exception 'tópico % sem nó de catálogo no mapa', r.topic_key;
    end if;
    -- id determinístico: reimportar o mesmo lote não duplica.
    v_qid := md5('aura-content:' || v_batch.code || ':' || r.source_key)::uuid;
    insert into questions (id, catalog_node_id, prompt, options, correct_index, explanation, difficulty, order_index)
    values (v_qid, v_node, r.prompt, r.options, r.correct_index, r.explanation, r.difficulty, 0)
    on conflict (id) do nothing;
    insert into question_categories (question_id, category)
      select v_qid, unnest(r.categories) on conflict do nothing;
    insert into question_provenance (question_id, origin, institution, banca, exam_year, source_url, license, consulted_at,
                                     content_version, validation_state, reference_date, expires_at, batch_id)
    values (v_qid, coalesce(r.provenance ->> 'origin', 'autoral'), r.provenance ->> 'institution', r.provenance ->> 'banca',
            nullif(r.provenance ->> 'exam_year', '')::int, r.provenance ->> 'source_url', r.provenance ->> 'license',
            nullif(r.provenance ->> 'consulted_at', '')::date, v_batch.version, 'publicavel', r.reference_date, r.expires_at, v_batch.id)
    on conflict (question_id) do nothing;
    update content_question_staging set promoted_question_id = v_qid where id = r.id;
    v_n := v_n + 1;
  end loop;
  update content_batches set status = 'promovido', promoted_at = now() where id = v_batch.id;
  return v_n;
end $$;
revoke all on function content_promote_batch(text, jsonb) from public, anon, authenticated;
grant execute on function content_promote_batch(text, jsonb) to service_role;

drop index if exists content_question_staging_source_item_uniq;
alter table content_question_staging drop constraint if exists content_question_staging_licensed_documented;

drop index if exists question_provenance_source_item_uniq;
alter table question_provenance drop constraint if exists question_provenance_licensed_documented;
alter table question_provenance drop constraint if exists question_provenance_source_release_fk;
alter table question_provenance
  drop column if exists source_item_id,
  drop column if exists source_locale,
  drop column if exists source_version,
  drop column if exists source_id;
alter table question_provenance drop constraint if exists question_provenance_origin_check;
alter table question_provenance add constraint question_provenance_origin_check
  check (origin in ('legado_nao_registrado', 'autoral', 'autoral_baseada_em_referencias', 'oficial_autorizada'));

drop table if exists content_source_releases;
drop table if exists content_sources;
