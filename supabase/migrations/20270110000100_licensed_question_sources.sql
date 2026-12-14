-- Fontes licenciadas de questões (datasets abertos como o MMMLU e futuros semelhantes).
-- ADITIVA e REVERSÍVEL (rollback: supabase/rollbacks/20270110000100_licensed_question_sources.down.sql).
-- NÃO altera nem apaga questões, catálogo ou dados de usuário. NÃO importa questões: só cria o registro de fontes e a
-- nova origem 'licenciada_aberta'. A entrada de conteúdo continua sendo staging -> content_promote_batch (só com autorização do dono).
--
-- Regras garantidas pelo banco:
--   * questão licenciada NUNCA é oficial: content_sources.is_official_exam é sempre false e a proveniência licenciada não
--     admite instituição/banca/ano (constraint já existente question_provenance_official_only);
--   * proveniência completa: fonte, versão do dataset, idioma, identificador original e licença obrigatórios;
--   * deduplicação: o mesmo item da mesma fonte e idioma entra uma única vez (em qualquer versão), no acervo e no staging ativo.

-- 1) Registro de fontes licenciadas (interno).
create table if not exists content_sources (
  id text primary key check (id ~ '^[a-z0-9_]+$'),
  name text not null,
  publisher text not null,
  homepage_url text,
  license text not null,                      -- identificador SPDX (ex.: MIT, CC-BY-4.0)
  license_url text,
  attribution text not null,                  -- aviso que precisa acompanhar o conteúdo
  third_party_notice text,                    -- restrições/avisos de terceiros conhecidos
  is_official_exam boolean not null default false check (is_official_exam = false),
  commercial_use_authorized boolean not null default false,
  authorization_ref text,                     -- decisão do dono arquivada (documento/ata), exigida para uso comercial
  created_at timestamptz not null default now(),
  constraint content_sources_authorization_documented check (not commercial_use_authorized or authorization_ref is not null)
);

-- Versões/arquivos exatos usados (reprodutibilidade): commit do dataset + idioma + hash do arquivo.
create table if not exists content_source_releases (
  source_id text not null references content_sources (id),
  version text not null,                      -- commit/tag do dataset
  locale text not null check (locale in ('pt-BR', 'en', 'es')),
  file_path text not null,
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  row_count int not null check (row_count > 0),
  retrieved_at date not null,
  created_at timestamptz not null default now(),
  primary key (source_id, version, locale)
);

alter table content_sources enable row level security;
alter table content_source_releases enable row level security;
revoke all on content_sources, content_source_releases from anon, authenticated;

-- 2) Nova origem + colunas de proveniência de fonte.
alter table question_provenance drop constraint if exists question_provenance_origin_check;
alter table question_provenance add constraint question_provenance_origin_check
  check (origin in ('legado_nao_registrado', 'autoral', 'autoral_baseada_em_referencias', 'oficial_autorizada', 'licenciada_aberta'));

alter table question_provenance
  add column if not exists source_id text,
  add column if not exists source_version text,
  add column if not exists source_locale text,
  add column if not exists source_item_id text;

alter table question_provenance drop constraint if exists question_provenance_source_release_fk;
alter table question_provenance add constraint question_provenance_source_release_fk
  foreign key (source_id, source_version, source_locale) references content_source_releases (source_id, version, locale);

alter table question_provenance drop constraint if exists question_provenance_licensed_documented;
alter table question_provenance add constraint question_provenance_licensed_documented check (
  case when origin = 'licenciada_aberta'
       then source_id is not null and source_version is not null and source_locale is not null
            and source_item_id is not null and license is not null
       else source_id is null and source_version is null and source_locale is null and source_item_id is null
  end);

create unique index if not exists question_provenance_source_item_uniq
  on question_provenance (source_id, source_locale, source_item_id) where source_id is not null;

-- 3) Staging: mesma exigência na proveniência jsonb + deduplicação entre lotes (rejeitadas não bloqueiam reentrada).
alter table content_question_staging drop constraint if exists content_question_staging_licensed_documented;
alter table content_question_staging add constraint content_question_staging_licensed_documented check (
  provenance ->> 'origin' is distinct from 'licenciada_aberta'
  or (provenance ?& array['source_id', 'source_version', 'source_locale', 'source_item_id', 'license']
      and not (provenance ?| array['institution', 'banca', 'exam_year'])
      and coalesce(provenance ->> 'is_official_exam', 'false') = 'false'
      and provenance ->> 'source_locale' = locale));

create unique index if not exists content_question_staging_source_item_uniq
  on content_question_staging ((provenance ->> 'source_id'), (provenance ->> 'source_locale'), (provenance ->> 'source_item_id'))
  where provenance ->> 'origin' = 'licenciada_aberta' and validation_state <> 'rejeitada';

-- 4) Promoção: mesma função de 20261209000100, agora copiando os campos de fonte. Continua restrita ao service_role.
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
                                     content_version, validation_state, reference_date, expires_at, batch_id,
                                     source_id, source_version, source_locale, source_item_id)
    values (v_qid, coalesce(r.provenance ->> 'origin', 'autoral'), r.provenance ->> 'institution', r.provenance ->> 'banca',
            nullif(r.provenance ->> 'exam_year', '')::int, r.provenance ->> 'source_url', r.provenance ->> 'license',
            nullif(r.provenance ->> 'consulted_at', '')::date, v_batch.version, 'publicavel', r.reference_date, r.expires_at, v_batch.id,
            r.provenance ->> 'source_id', r.provenance ->> 'source_version', r.provenance ->> 'source_locale', r.provenance ->> 'source_item_id')
    on conflict (question_id) do nothing;
    update content_question_staging set promoted_question_id = v_qid where id = r.id;
    v_n := v_n + 1;
  end loop;
  update content_batches set status = 'promovido', promoted_at = now() where id = v_batch.id;
  return v_n;
end $$;
revoke all on function content_promote_batch(text, jsonb) from public, anon, authenticated;
grant execute on function content_promote_batch(text, jsonb) to service_role;

-- 5) Registro da primeira fonte (metadados apenas; uso comercial NÃO autorizado até decisão do dono).
insert into content_sources (id, name, publisher, homepage_url, license, license_url, attribution, third_party_notice)
values ('openai_mmmlu', 'MMMLU (Multilingual Massive Multitask Language Understanding)', 'OpenAI',
        'https://huggingface.co/datasets/openai/MMMLU', 'MIT', 'https://huggingface.co/datasets/openai/MMMLU',
        'MMMLU © OpenAI (tradução profissional do MMLU); MMLU © 2020 Dan Hendrycks et al. Licença MIT.',
        'Itens do MMLU foram coletados de materiais públicos de terceiros (exames práticos, livros, sites); a licença MIT cobre o dataset, não garante a titularidade de cada item.')
on conflict (id) do nothing;
insert into content_source_releases (source_id, version, locale, file_path, sha256, row_count, retrieved_at)
values ('openai_mmmlu', '325a01dc3e173cac1578df94120499aaca2e2504', 'pt-BR', 'test/mmlu_PT-BR.csv',
        '926107573af1491c0e77df2bd6815c521f2203dd4a4a5b54fad5ea1733ce9c9c', 14042, '2026-12-10')
on conflict do nothing;
