-- Validade e revisão de questões (Atualidades envelhece): questão vencida/em revisão/aposentada deixa de ser SERVIDA.
-- Depende de: 20261214000100 e 20261217000100 (aplicar nesta ordem; esta recria as RPCs de simulado e progresso por objetivo com servable_questions).
-- ADITIVA e REVERSÍVEL (rollback: supabase/rollbacks/20261218000100_question_validity.down.sql).
-- NÃO apaga nem altera `questions`, progresso, favoritos, erros, simulados já criados ou histórico: só some do que é SORTEADO/LISTADO.
--
-- Modelo (sobre question_provenance, que já guarda expires_at):
--   review_state  : 'vigente' | 'renovada' | 'em_revisao' | 'aposentada'  (gravado)
--   estado efetivo: aposentada > em_revisao > 'expirada' (expires_at < hoje) > renovada/vigente
--   servível      : efetivo em (vigente, renovada). Questão SEM linha de proveniência (as 2.609 antigas) é sempre servível.
-- Expiração é derivada de current_date na leitura (UTC): não depende de cron. O dia expires_at ainda vale; vence no dia seguinte.
--
-- Filtro CENTRAL: view `servable_questions` (dona = postgres, lê question_provenance que é fechada a anon/authenticated).
-- Toda RPC que sorteia/lista/conta para estudo usa a view no lugar de `questions` (inclui as de 20261217: simulados com p_category e catalog_node_progress_by_category).
-- get_mock_exam_items/finish_mock_exam (simulado já criado), favoritos, erros, my_subject_activity, painéis admin/parceiro.

alter table question_provenance
  add column if not exists review_state text not null default 'vigente'
    check (review_state in ('vigente', 'renovada', 'em_revisao', 'aposentada')),
  add column if not exists reviewed_at timestamptz,
  add column if not exists reviewed_by uuid,
  add column if not exists review_note text;
create index if not exists question_provenance_review_idx on question_provenance (review_state, expires_at);

create or replace view servable_questions as
select q.*
from questions q
where not exists (
  select 1 from question_provenance p
  where p.question_id = q.id
    and (p.review_state in ('em_revisao', 'aposentada')
         or (p.expires_at is not null and p.expires_at < current_date))
);
-- Mesma exposição de `questions` (leitura pública); a view só esconde linhas.
grant select on servable_questions to anon, authenticated, service_role;

-- Estado efetivo (para o painel admin e testes).
create or replace function question_effective_state(p_review_state text, p_expires_at date)
returns text language sql stable set search_path = public, pg_temp as $$
  select case
    when p_review_state in ('em_revisao', 'aposentada') then p_review_state
    when p_expires_at is not null and p_expires_at < current_date then 'expirada'
    else p_review_state end;
$$;

-- Lista questões com validade (admin). p_days: vencem em até N dias (inclui já vencidas); null = todas com validade.
-- p_state: filtra por estado efetivo (vigente|renovada|expirada|em_revisao|aposentada).
create or replace function admin_list_question_validity(
  p_days integer default 30, p_state text default null, p_subject text default null,
  p_limit integer default 50, p_offset integer default 0
) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pg integer[] := _page(p_limit, p_offset, 200); v_res jsonb;
begin
  perform require_admin();
  if p_state is not null and p_state not in ('vigente', 'renovada', 'expirada', 'em_revisao', 'aposentada') then
    raise exception 'invalid state filter' using errcode = 'P0060';
  end if;
  with rows as (
    select p.question_id, cn.subject, left(q.prompt, 160) as prompt, p.expires_at, p.review_state,
           question_effective_state(p.review_state, p.expires_at) as effective_state,
           (p.expires_at - current_date) as days_left, p.reviewed_at, p.review_note,
           count(*) over () as total
    from question_provenance p
    join questions q on q.id = p.question_id
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where p.expires_at is not null
      and (p_days is null or p.expires_at <= current_date + p_days)
      and (p_subject is null or cn.subject = p_subject)
      and (p_state is null or question_effective_state(p.review_state, p.expires_at) = p_state)
    order by p.expires_at, p.question_id
    limit v_pg[1] offset v_pg[2]
  )
  select jsonb_build_object(
    'total', coalesce(max(total), 0),
    'items', coalesce(jsonb_agg(jsonb_build_object(
      'question_id', question_id, 'subject', subject, 'prompt', prompt, 'expires_at', expires_at,
      'days_left', days_left, 'review_state', review_state, 'effective_state', effective_state,
      'reviewed_at', reviewed_at, 'review_note', review_note) order by expires_at, question_id), '[]'::jsonb))
  into v_res from rows;
  return v_res;
end $$;

-- Ação de revisão em lote (admin). p_action:
--   'em_revisao' : retira de circulação para revisão   | 'renovar' : nova validade (p_new_expires obrigatório, futura, <= 400 dias)
--   'aposentar'  : retira em definitivo (reversível por 'renovar') | 'vigente' : volta a vigente sem mudar a data (se a data já passou, continua expirada)
-- Retorna quantas questões mudaram. Uma entrada de auditoria por questão (admin_audit_log). Nunca apaga a questão.
create or replace function admin_review_questions(
  p_ids uuid[], p_action text, p_new_expires date default null, p_note text default null
) returns integer language plpgsql security definer set search_path = public, pg_temp as $$
declare v_n integer := 0; r question_provenance%rowtype; v_state text; v_exp date; v_val text;
begin
  perform require_admin();
  if p_ids is null or cardinality(p_ids) = 0 or cardinality(p_ids) > 500 then
    raise exception 'ids: 1 a 500' using errcode = 'P0060';
  end if;
  if p_action not in ('em_revisao', 'renovar', 'aposentar', 'vigente') then
    raise exception 'invalid action' using errcode = 'P0060';
  end if;
  if p_action = 'renovar' and (p_new_expires is null or p_new_expires <= current_date or p_new_expires > current_date + 400) then
    raise exception 'renovar exige p_new_expires futura (até 400 dias)' using errcode = 'P0060';
  end if;
  v_state := case p_action when 'renovar' then 'renovada' when 'vigente' then 'vigente' when 'aposentar' then 'aposentada' else p_action end;
  v_val := case p_action when 'em_revisao' then 'em_revisao' when 'aposentar' then 'desatualizada' else 'publicavel' end;
  for r in select * from question_provenance where question_id = any(p_ids) order by question_id for update loop
    v_exp := case when p_action = 'renovar' then p_new_expires else r.expires_at end;
    update question_provenance
       set review_state = v_state, expires_at = v_exp, validation_state = v_val,
           reviewed_at = now(), reviewed_by = auth.uid(), review_note = nullif(btrim(p_note), ''), updated_at = now()
     where question_id = r.question_id;
    perform audit_event('question.review.' || p_action, 'question', r.question_id::text,
      jsonb_build_object('review_state', r.review_state, 'expires_at', r.expires_at, 'validation_state', r.validation_state),
      jsonb_build_object('review_state', v_state, 'expires_at', v_exp, 'validation_state', v_val),
      nullif(btrim(p_note), ''));
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;

revoke all on function admin_list_question_validity(integer, text, text, integer, integer),
  admin_review_questions(uuid[], text, date, text), question_effective_state(text, date) from public, anon;
grant execute on function admin_list_question_validity(integer, text, text, integer, integer),
  admin_review_questions(uuid[], text, date, text) to authenticated;
grant execute on function question_effective_state(text, date) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- RPCs de leitura: `questions` -> `servable_questions` (recriadas das versões vigentes em produção).
-- ---------------------------------------------------------------------------

-- Matérias que têm questões servíveis na categoria (a UI mostra só o que tem conteúdo; sem fallback entre categorias).
create or replace function content_category_subjects(p_category text)
returns table (subject text, question_count bigint)
language sql stable
as $$
  select cn.subject, count(*)::bigint as question_count
  from servable_questions q
  join catalog_nodes cn on cn.id = q.catalog_node_id
  where exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
     or (p_category in ('enem', 'vestibular')
         and not exists (select 1 from question_categories qc where qc.question_id = q.id))
  group by cn.subject
  order by question_count desc, cn.subject;
$$;

drop function if exists catalog_children(text, uuid, text);
create or replace function catalog_children(
  p_subject text,
  p_parent uuid,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, subject text, parent_id uuid, title text, description text, icon text,
  order_index int, created_at timestamptz, manual_difficulty text
)
language sql stable
as $$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where p_category is not null and n.subject = p_subject and n.parent_id is not distinct from p_parent
    union all
    select c.id, d.branch_root
    from catalog_nodes c join descendants d on c.parent_id = d.id
  )
  select cn.id, cn.subject, cn.parent_id,
         coalesce(t.title, cn.title), coalesce(t.description, cn.description),
         cn.icon, cn.order_index, cn.created_at, cn.manual_difficulty
  from catalog_nodes cn
  left join catalog_node_translations t on t.catalog_node_id = cn.id and t.locale = p_locale
  where cn.subject = p_subject
    and cn.parent_id is not distinct from p_parent
    and (p_category is null or exists (
      select 1
      from descendants d
      join servable_questions q on q.catalog_node_id = d.id
      where d.branch_root = cn.id
        and (exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
             or (p_category in ('enem', 'vestibular')
                 and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
    ))
  order by cn.order_index;
$$;

drop function if exists catalog_children_with_difficulty(text, uuid, text, text);
create or replace function catalog_children_with_difficulty(
  p_subject text,
  p_parent uuid,
  p_difficulty text,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, subject text, parent_id uuid, title text, description text, icon text,
  order_index int, created_at timestamptz, manual_difficulty text
)
language sql stable
as $$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where n.subject = p_subject and n.parent_id is not distinct from p_parent
    union all
    select c.id, d.branch_root
    from catalog_nodes c join descendants d on c.parent_id = d.id
  )
  select cn.id, cn.subject, cn.parent_id,
         coalesce(t.title, cn.title), coalesce(t.description, cn.description),
         cn.icon, cn.order_index, cn.created_at, cn.manual_difficulty
  from catalog_nodes cn
  left join catalog_node_translations t on t.catalog_node_id = cn.id and t.locale = p_locale
  where cn.subject = p_subject
    and cn.parent_id is not distinct from p_parent
    and (p_category is null or exists (
      select 1
      from descendants d
      join servable_questions q on q.catalog_node_id = d.id
      where d.branch_root = cn.id
        and (exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
             or (p_category in ('enem', 'vestibular')
                 and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
    ))
    and (
      cn.manual_difficulty = p_difficulty
      or exists (
        select 1
        from descendants d
        join servable_questions q on q.catalog_node_id = d.id
        where d.branch_root = cn.id
          and q.difficulty = p_difficulty
          and (p_category is null
               or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
               or (p_category in ('enem', 'vestibular')
                   and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
      )
    )
  order by cn.order_index;
$$;

drop function if exists get_catalog_questions(uuid, text, text);
create or replace function get_catalog_questions(
  p_catalog_node_id uuid,
  p_difficulty text default null,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, prompt text, options text[], correct_index int, explanation text, difficulty text
)
language sql stable
as $$
  select
    q.id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.difficulty
  from servable_questions q
  left join question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where q.catalog_node_id = p_catalog_node_id
    and (p_difficulty is null or q.difficulty = p_difficulty)
    and (p_category is null
         or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
         or (p_category in ('enem', 'vestibular')
             and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  order by q.order_index;
$$;

drop function if exists get_quick_practice_questions(integer, text);
create or replace function get_quick_practice_questions(
  p_limit integer default 10,
  p_locale text default 'pt-BR',
  p_category text default null
)
returns table (
  id uuid, catalog_node_id uuid, prompt text, options text[], correct_index int,
  explanation text, difficulty text, subject text
)
language sql stable
as $$
  with unanswered as (
    select q.id, q.catalog_node_id, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty,
           cn.subject,
           row_number() over (partition by cn.subject order by random()) as round_index
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where not exists (
      select 1 from user_question_progress up where up.user_id = auth.uid() and up.question_id = q.id
    )
      and (p_category is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select u.id, u.catalog_node_id,
         case when v.ok then qt.prompt else u.prompt end,
         case when v.ok then qt.options else u.options end,
         u.correct_index,
         coalesce(case when v.ok then qt.explanation end, u.explanation),
         u.difficulty, u.subject
  from unanswered u
  left join question_translations qt on qt.question_id = u.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(u.options, 1) as ok
  ) v
  order by u.round_index, random()
  limit greatest(p_limit, 1);
$$;

-- Sobrecargas obsoletas: a de 1 argumento é coberta pela de 3 (p_limit com defaults) e causava chamada ambígua.
drop function if exists get_quick_practice_questions(integer);

-- catalog_node_progress (definição vigente em produção em 30/11/2026, conferida): só o FROM muda.
CREATE OR REPLACE FUNCTION catalog_node_progress(p_node_ids uuid[], p_difficulty text DEFAULT NULL::text)
 RETURNS TABLE(node_id uuid, total integer, completed integer)
 LANGUAGE sql
 STABLE
AS $function$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where n.id = any(p_node_ids)
    union all
    select c.id, d.branch_root
    from catalog_nodes c
    join descendants d on c.parent_id = d.id
  )
  select d.branch_root as node_id,
         count(q.id)::int as total,
         count(*) filter (where up.is_correct)::int as completed
  from descendants d
  join servable_questions q on q.catalog_node_id = d.id
  left join user_question_progress up
    on up.question_id = q.id and up.user_id = auth.uid()
  where p_difficulty is null or q.difficulty = p_difficulty
  group by d.branch_root;
$function$;
-- Recriadas sobre a 20261217000100 (assinaturas com p_category): servable_questions + question_in_category.
drop function if exists get_mock_exam_availability();
create or replace function get_mock_exam_availability(p_category text default null)
returns table (subject text, difficulty text, available_count integer)
language sql stable
as $$
  with counts as (
    select cn.subject, q.difficulty, count(*)::int as n
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject <> 'atualidades' and question_in_category(q.id, p_category)
    group by cn.subject, q.difficulty
  )
  select c.subject, c.difficulty, c.n from counts c
  union all
  select c.subject, 'misto', sum(c.n)::int from counts c group by c.subject
  order by 1, 2;
$$;


drop function if exists create_mock_exam(jsonb);
create or replace function create_mock_exam(p_config jsonb, p_category text default null)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_exam_id uuid;
  v_active_id uuid;
  v_entry record;
  v_total integer;
  v_available integer;
  v_inserted integer;
begin
  if v_user_id is null then
    raise exception 'not authenticated';
  end if;

  -- Checagem amigável antes do trabalho todo. A garantia de verdade é o
  -- índice único parcial (tratado no insert abaixo).
  select e.id into v_active_id
  from mock_exams e
  where e.user_id = v_user_id and e.status = 'in_progress';
  if v_active_id is not null then
    raise exception using
      message = 'mock_exam_already_active',
      detail = v_active_id::text;
  end if;

  if p_config is null
     or jsonb_typeof(p_config) <> 'array'
     or jsonb_array_length(p_config) = 0 then
    raise exception using
      message = 'mock_exam_invalid_config',
      detail = 'config must be a non-empty array';
  end if;

  for v_entry in
    select c.subject, c.difficulty, c.question_count
    from jsonb_to_recordset(p_config)
      as c(subject text, difficulty text, question_count integer)
  loop
    if v_entry.subject is null
       or v_entry.subject = 'atualidades'
       or v_entry.difficulty is null
       or v_entry.difficulty not in ('facil', 'medio', 'dificil', 'misto')
       or v_entry.question_count is null
       or v_entry.question_count < 1 then
      raise exception using
        message = 'mock_exam_invalid_config',
        detail = format(
          'invalid entry %s:%s:%s',
          v_entry.subject, v_entry.difficulty, v_entry.question_count
        );
    end if;

    select count(*)::int into v_available
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject = v_entry.subject
      and (v_entry.difficulty = 'misto' or q.difficulty = v_entry.difficulty)
      and question_in_category(q.id, p_category);

    if v_available < v_entry.question_count then
      raise exception using
        message = 'mock_exam_insufficient_questions',
        detail = format(
          '%s:%s:%s', v_entry.subject, v_entry.difficulty, v_available
        );
    end if;
  end loop;

  if (
    select count(*) <> count(distinct c.subject)
    from jsonb_to_recordset(p_config) as c(subject text)
  ) then
    raise exception using
      message = 'mock_exam_invalid_config',
      detail = 'each subject can appear only once';
  end if;

  select sum(c.question_count)::int into v_total
  from jsonb_to_recordset(p_config) as c(question_count integer);
  if v_total > 180 then
    raise exception using
      message = 'mock_exam_total_exceeded',
      detail = v_total::text;
  end if;

  begin
    insert into mock_exams (user_id, status, question_count)
    values (v_user_id, 'in_progress', v_total)
    returning id into v_exam_id;
  exception when unique_violation then
    -- Outra criação ganhou a corrida entre a checagem lá em cima e aqui.
    select e.id into v_active_id
    from mock_exams e
    where e.user_id = v_user_id and e.status = 'in_progress';
    raise exception using
      message = 'mock_exam_already_active',
      detail = coalesce(v_active_id::text, '');
  end;

  insert into mock_exam_subject_configs
    (mock_exam_id, subject, difficulty, question_count)
  select v_exam_id, c.subject, c.difficulty, c.question_count
  from jsonb_to_recordset(p_config)
    as c(subject text, difficulty text, question_count integer);

  -- Sorteio: dentro de cada matéria, ordem aleatória no pool daquela
  -- dificuldade (ou no pool inteiro da matéria, para 'misto' -- aleatório
  -- de verdade, sem cota por dificuldade), fica com as N primeiras. Depois
  -- o conjunto todo recebe posições em ordem aleatória, para as matérias
  -- saírem misturadas. A ordem das alternativas de cada questão é sorteada
  -- aqui também. Nada disso é sorteado de novo depois.
  insert into mock_exam_items
    (mock_exam_id, item_position, question_id, subject, difficulty, option_order)
  select v_exam_id,
         row_number() over (order by random()),
         picked.id,
         picked.subject,
         picked.difficulty,
         array(
           select g
           from generate_series(0, cardinality(picked.options) - 1) g
           order by random()
         )
  from (
    select q.id,
           q.options,
           q.difficulty,
           cn.subject,
           c.question_count,
           row_number() over (
             partition by cn.subject order by random()
           ) as rn
    from jsonb_to_recordset(p_config)
      as c(subject text, difficulty text, question_count integer)
    join catalog_nodes cn on cn.subject = c.subject
    join servable_questions q
      on q.catalog_node_id = cn.id
     and (c.difficulty = 'misto' or q.difficulty = c.difficulty)
     and question_in_category(q.id, p_category)
  ) picked
  where picked.rn <= picked.question_count;

  -- Cinto e suspensório: se o banco mudou entre a checagem e o sorteio,
  -- falha em vez de devolver um simulado menor fingindo sucesso.
  get diagnostics v_inserted = row_count;
  if v_inserted <> v_total then
    raise exception using
      message = 'mock_exam_insufficient_questions',
      detail = format('requested %s, drew %s', v_total, v_inserted);
  end if;

  return v_exam_id;
end;
$$;


-- Função NOVA (catalog_node_progress atual fica intacta): totais/concluídas por nó só com questões do objetivo.
-- "Concluída" = acertada (regra de progress_domain_only.sql). Sem regiões de mapa.
create or replace function catalog_node_progress_by_category(
  p_node_ids uuid[], p_difficulty text default null, p_category text default null
)
returns table (node_id uuid, total integer, completed integer)
language sql stable
as $$
  with recursive descendants as (
    select n.id, n.id as branch_root from catalog_nodes n where n.id = any(p_node_ids)
    union all
    select c.id, d.branch_root from catalog_nodes c join descendants d on c.parent_id = d.id
  )
  select d.branch_root, count(q.id)::int, count(*) filter (where up.is_correct)::int
  from descendants d
  join servable_questions q on q.catalog_node_id = d.id
  left join user_question_progress up on up.question_id = q.id and up.user_id = auth.uid()
  where (p_difficulty is null or q.difficulty = p_difficulty)
    and question_in_category(q.id, p_category)
  group by d.branch_root;
$$;
