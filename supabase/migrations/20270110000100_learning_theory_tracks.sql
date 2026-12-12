-- Teoria e Trilhas (back-end). Contrato: docs/learning/CONTRATOS.md.
-- ADITIVA e REVERSIVEL (rollback: supabase/rollbacks/20270110000100_learning_theory_tracks.down.sql). So cria objetos novos:
-- 13 tabelas, 2 funcoes auxiliares em app_private e as RPCs de teoria/trilhas. NAO toca em questoes, catalogo, progresso de
-- questoes, acesso nem em qualquer funcao existente (apenas as le: servable_questions, content_access_ok, register_activity_completion).
-- Regras: conteudo so e lido com (select content_access_ok()) AND published; tabelas user_* so por auth.uid() e escrita so por RPC
-- security definer; nada de banco de questoes paralelo (a pratica da etapa e calculada no servidor sobre user_question_progress x
-- servable_questions, respeitando quarentena/aposentadas/expiracao/5 alternativas); sem fallback entre categorias.
-- Rollback NAO destrutivo: o .down move as 13 tabelas para o schema learning_archive. Reaplicar esta migration devolve as
-- tabelas arquivadas ao public (com fichas, trilhas e progresso) antes dos "create table if not exists" (bloco 0 abaixo).

-- ---------------------------------------------------------------------------------------------------------------------
-- 0. Restauracao do arquivo do rollback (no-op se learning_archive nao existe)
-- ---------------------------------------------------------------------------------------------------------------------
do $$
declare
  v_tables text[] := array['theory_sheets', 'theory_sheet_categories', 'theory_sheet_translations', 'learning_tracks',
    'learning_track_translations', 'learning_track_steps', 'learning_track_step_nodes', 'learning_track_step_sheets',
    'learning_track_step_translations', 'user_theory_progress', 'user_theory_favorites', 'user_track_enrollments',
    'user_track_step_progress'];
  t text;
begin
  if to_regnamespace('learning_archive') is null
     or not exists (select 1 from unnest(v_tables) x where to_regclass('learning_archive.' || x) is not null) then
    return;
  end if;
  -- arquivo e public ao mesmo tempo = alguem recriou as tabelas a mao: nao mistura, decide manualmente
  if exists (select 1 from unnest(v_tables) x where to_regclass('public.' || x) is not null) then
    raise exception 'learning_archive e public tem tabelas de Teoria/Trilhas ao mesmo tempo; resolva manualmente antes de reaplicar';
  end if;
  foreach t in array v_tables loop
    if to_regclass('learning_archive.' || t) is not null then
      execute format('alter table learning_archive.%I set schema public', t);
    end if;
  end loop;
  drop schema if exists learning_archive;  -- restrict: so sai se ficou vazio
end $$;

-- ---------------------------------------------------------------------------------------------------------------------
-- 1. Conteudo: fichas
-- ---------------------------------------------------------------------------------------------------------------------
create table if not exists theory_sheets (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  source_id text not null unique,
  catalog_node_id uuid not null references catalog_nodes (id) on delete restrict,
  subject text not null,
  kind text not null default 'ficha' check (kind in ('ficha', 'resumo', 'exemplo_resolvido', 'erros_comuns')),
  level text check (level in ('fundamental', 'intermediario', 'avancado')),
  title text not null check (btrim(title) <> ''),
  body_md text not null check (btrim(body_md) <> ''),
  refs jsonb not null default '[]'::jsonb check (jsonb_typeof(refs) = 'array'),  -- [{source, citation, url}]
  read_minutes int check (read_minutes is null or read_minutes > 0),
  order_index int not null default 0,
  origin text,
  reference_date date,
  expires_at date,
  review_state text not null default 'rascunho'
    check (review_state in ('rascunho', 'revisada_ia', 'revisao_humana_pendente', 'aprovada', 'em_revisao', 'aposentada')),
  requires_human_review boolean not null default false,
  published boolean not null default false,
  content_version int not null default 1 check (content_version >= 1),
  batch_id uuid references content_batches (id) on delete set null,
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users (id) on delete set null,
  review_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- defesa em profundidade: nada que exija humano ou esteja em rascunho/revisao/aposentado chega ao aluno
  constraint theory_sheets_publishable check (not published or (review_state = 'aprovada' and not requires_human_review))
);
create index if not exists theory_sheets_node_idx on theory_sheets (catalog_node_id, order_index);
create index if not exists theory_sheets_subject_idx on theory_sheets (subject, kind, order_index) where published;
create index if not exists theory_sheets_batch_idx on theory_sheets (batch_id) where batch_id is not null;

create table if not exists theory_sheet_categories (
  sheet_id uuid not null references theory_sheets (id) on delete cascade,
  category text not null references content_categories (code),
  primary key (sheet_id, category)
);

create table if not exists theory_sheet_translations (
  sheet_id uuid not null references theory_sheets (id) on delete cascade,
  locale text not null check (locale in ('en', 'es')),
  title text not null check (btrim(title) <> ''),
  body_md text not null check (btrim(body_md) <> ''),  -- titulo e corpo juntos: ficha traduzida pela metade nao existe
  source_version int,
  primary key (sheet_id, locale)
);

-- ---------------------------------------------------------------------------------------------------------------------
-- 2. Conteudo: trilhas
-- ---------------------------------------------------------------------------------------------------------------------
create table if not exists learning_tracks (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null check (btrim(title) <> ''),
  description text,
  subjects text[] not null default '{}',
  category text references content_categories (code),
  status text not null default 'rascunho' check (status in ('rascunho', 'revisada_ia', 'publicada', 'aposentada')),
  published boolean not null default false,
  est_minutes int check (est_minutes is null or est_minutes >= 0),
  objectives jsonb not null default '[]'::jsonb check (jsonb_typeof(objectives) = 'array'),
  version int not null default 1 check (version >= 1),
  order_index int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint learning_tracks_publishable check (not published or status = 'publicada')
);
create index if not exists learning_tracks_list_idx on learning_tracks (order_index, slug) where published;

create table if not exists learning_track_translations (
  track_id uuid not null references learning_tracks (id) on delete cascade,
  locale text not null check (locale in ('en', 'es')),
  title text not null check (btrim(title) <> ''),
  description text,
  objectives jsonb check (objectives is null or jsonb_typeof(objectives) = 'array'),
  primary key (track_id, locale)
);

create table if not exists learning_track_steps (
  id uuid primary key default gen_random_uuid(),
  track_id uuid not null references learning_tracks (id) on delete cascade,
  position int not null check (position >= 1),
  kind text not null default 'mixed' check (kind in ('theory', 'practice', 'mixed', 'review', 'assessment', 'mock')),
  title text not null check (btrim(title) <> ''),
  objective text,
  practice_target int not null default 0 check (practice_target between 0 and 100),
  practice_difficulty text check (practice_difficulty in ('facil', 'medio', 'dificil')),
  est_minutes int check (est_minutes is null or est_minutes >= 0),
  config jsonb not null default '{}'::jsonb,
  prerequisite_positions int[] not null default '{}',
  unique (track_id, position)
);

create table if not exists learning_track_step_nodes (
  step_id uuid not null references learning_track_steps (id) on delete cascade,
  catalog_node_id uuid not null references catalog_nodes (id) on delete cascade,
  primary key (step_id, catalog_node_id)
);
create index if not exists learning_track_step_nodes_node_idx on learning_track_step_nodes (catalog_node_id);

create table if not exists learning_track_step_sheets (
  step_id uuid not null references learning_track_steps (id) on delete cascade,
  sheet_id uuid not null references theory_sheets (id) on delete cascade,
  position int not null default 0,
  primary key (step_id, sheet_id)
);
create index if not exists learning_track_step_sheets_sheet_idx on learning_track_step_sheets (sheet_id);

create table if not exists learning_track_step_translations (
  step_id uuid not null references learning_track_steps (id) on delete cascade,
  locale text not null check (locale in ('en', 'es')),
  title text not null check (btrim(title) <> ''),
  objective text,
  primary key (step_id, locale)
);

-- ---------------------------------------------------------------------------------------------------------------------
-- 3. Usuario (escrita so por RPC definer)
-- ---------------------------------------------------------------------------------------------------------------------
-- Linha existe quando o aluno abriu (touch_theory_sheet) ou marcou como lida (mark_theory_read). read_at null = aberta e
-- nao lida; read_at preenchido = marca consciente de leitura (so mark_theory_read grava). read_progress (0..1) so aumenta.
create table if not exists user_theory_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  sheet_id uuid not null references theory_sheets (id) on delete cascade,
  read_at timestamptz,
  content_version int not null default 1,
  updated_at timestamptz not null default now(),
  last_opened_at timestamptz,
  read_progress numeric(4, 3) not null default 0 check (read_progress between 0 and 1),
  primary key (user_id, sheet_id)
);
-- reexecucao sobre versao anterior desta migration (read_at obrigatorio, sem colunas de abertura)
alter table user_theory_progress alter column read_at drop not null, alter column read_at drop default;
alter table user_theory_progress add column if not exists last_opened_at timestamptz;
alter table user_theory_progress add column if not exists read_progress numeric(4, 3) not null default 0
  check (read_progress between 0 and 1);
create index if not exists user_theory_progress_sheet_idx on user_theory_progress (sheet_id);
-- "continuar estudando": ultima ficha aberta e nao lida do usuario
create index if not exists user_theory_progress_open_idx on user_theory_progress (user_id, last_opened_at desc)
  where read_at is null and last_opened_at is not null;

create table if not exists user_theory_favorites (
  user_id uuid not null references auth.users (id) on delete cascade,
  sheet_id uuid not null references theory_sheets (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, sheet_id)
);
create index if not exists user_theory_favorites_sheet_idx on user_theory_favorites (sheet_id);

create table if not exists user_track_enrollments (
  user_id uuid not null references auth.users (id) on delete cascade,
  track_id uuid not null references learning_tracks (id) on delete cascade,
  started_at timestamptz not null default now(),
  last_step_id uuid references learning_track_steps (id) on delete set null,
  last_sheet_id uuid references theory_sheets (id) on delete set null,
  last_activity_at timestamptz not null default now(),
  completed_at timestamptz,
  primary key (user_id, track_id)
);
create index if not exists user_track_enrollments_recent_idx on user_track_enrollments (user_id, last_activity_at desc);
create index if not exists user_track_enrollments_track_idx on user_track_enrollments (track_id);
create index if not exists user_track_enrollments_step_idx on user_track_enrollments (last_step_id) where last_step_id is not null;
create index if not exists user_track_enrollments_sheet_idx on user_track_enrollments (last_sheet_id) where last_sheet_id is not null;

create table if not exists user_track_step_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  step_id uuid not null references learning_track_steps (id) on delete cascade,
  theory_done_at timestamptz,
  practice_done_at timestamptz,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  primary key (user_id, step_id)
);
create index if not exists user_track_step_progress_step_idx on user_track_step_progress (step_id);

drop trigger if exists theory_sheets_set_updated_at on theory_sheets;
create trigger theory_sheets_set_updated_at before update on theory_sheets for each row execute function set_profiles_updated_at();
drop trigger if exists learning_tracks_set_updated_at on learning_tracks;
create trigger learning_tracks_set_updated_at before update on learning_tracks for each row execute function set_profiles_updated_at();
drop trigger if exists user_track_step_progress_set_updated_at on user_track_step_progress;
create trigger user_track_step_progress_set_updated_at before update on user_track_step_progress for each row execute function set_profiles_updated_at();

-- ---------------------------------------------------------------------------------------------------------------------
-- 4. RLS: conteudo = acesso + published; usuario = auth.uid(); sem policy de escrita (so RPC definer / service_role)
-- ---------------------------------------------------------------------------------------------------------------------
alter table theory_sheets enable row level security;
alter table theory_sheet_categories enable row level security;
alter table theory_sheet_translations enable row level security;
alter table learning_tracks enable row level security;
alter table learning_track_translations enable row level security;
alter table learning_track_steps enable row level security;
alter table learning_track_step_nodes enable row level security;
alter table learning_track_step_sheets enable row level security;
alter table learning_track_step_translations enable row level security;
alter table user_theory_progress enable row level security;
alter table user_theory_favorites enable row level security;
alter table user_track_enrollments enable row level security;
alter table user_track_step_progress enable row level security;

drop policy if exists theory_sheets_premium_read on theory_sheets;
create policy theory_sheets_premium_read on theory_sheets for select to authenticated
  using ((select content_access_ok()) and published);

drop policy if exists theory_sheet_categories_premium_read on theory_sheet_categories;
create policy theory_sheet_categories_premium_read on theory_sheet_categories for select to authenticated
  using ((select content_access_ok()) and exists (select 1 from theory_sheets s where s.id = sheet_id and s.published));

drop policy if exists theory_sheet_translations_premium_read on theory_sheet_translations;
create policy theory_sheet_translations_premium_read on theory_sheet_translations for select to authenticated
  using ((select content_access_ok()) and exists (select 1 from theory_sheets s where s.id = sheet_id and s.published));

drop policy if exists learning_tracks_premium_read on learning_tracks;
create policy learning_tracks_premium_read on learning_tracks for select to authenticated
  using ((select content_access_ok()) and published);

drop policy if exists learning_track_translations_premium_read on learning_track_translations;
create policy learning_track_translations_premium_read on learning_track_translations for select to authenticated
  using ((select content_access_ok()) and exists (select 1 from learning_tracks t where t.id = track_id and t.published));

drop policy if exists learning_track_steps_premium_read on learning_track_steps;
create policy learning_track_steps_premium_read on learning_track_steps for select to authenticated
  using ((select content_access_ok()) and exists (select 1 from learning_tracks t where t.id = track_id and t.published));

drop policy if exists learning_track_step_nodes_premium_read on learning_track_step_nodes;
create policy learning_track_step_nodes_premium_read on learning_track_step_nodes for select to authenticated
  using ((select content_access_ok()) and exists (
    select 1 from learning_track_steps st join learning_tracks t on t.id = st.track_id where st.id = step_id and t.published));

drop policy if exists learning_track_step_sheets_premium_read on learning_track_step_sheets;
create policy learning_track_step_sheets_premium_read on learning_track_step_sheets for select to authenticated
  using ((select content_access_ok()) and exists (
    select 1 from learning_track_steps st join learning_tracks t on t.id = st.track_id where st.id = step_id and t.published)
    and exists (select 1 from theory_sheets s where s.id = sheet_id and s.published));  -- nem o id de ficha nao publicada vaza

drop policy if exists learning_track_step_translations_premium_read on learning_track_step_translations;
create policy learning_track_step_translations_premium_read on learning_track_step_translations for select to authenticated
  using ((select content_access_ok()) and exists (
    select 1 from learning_track_steps st join learning_tracks t on t.id = st.track_id where st.id = step_id and t.published));

drop policy if exists user_theory_progress_own_read on user_theory_progress;
create policy user_theory_progress_own_read on user_theory_progress for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists user_theory_favorites_own_read on user_theory_favorites;
create policy user_theory_favorites_own_read on user_theory_favorites for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists user_track_enrollments_own_read on user_track_enrollments;
create policy user_track_enrollments_own_read on user_track_enrollments for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists user_track_step_progress_own_read on user_track_step_progress;
create policy user_track_step_progress_own_read on user_track_step_progress for select to authenticated using ((select auth.uid()) = user_id);

-- Privilegios de tabela: anon nada; authenticated so SELECT (as policies filtram); service_role tudo.
do $$
declare t text;
begin
  foreach t in array array['theory_sheets', 'theory_sheet_categories', 'theory_sheet_translations', 'learning_tracks',
    'learning_track_translations', 'learning_track_steps', 'learning_track_step_nodes', 'learning_track_step_sheets',
    'learning_track_step_translations', 'user_theory_progress', 'user_theory_favorites', 'user_track_enrollments',
    'user_track_step_progress'] loop
    execute format('revoke all on table public.%I from public, anon, authenticated', t);
    execute format('grant select on table public.%I to authenticated', t);
    execute format('grant all on table public.%I to service_role', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------
-- 5. Auxiliares (app_private): subarvore do catalogo e pratica da etapa
-- ---------------------------------------------------------------------------------------------------------------------
-- Nos e descendentes de cada raiz (catalog_nodes tem ~1.000 linhas, leitura publica: a recursao e barata; o custo
-- historico estava em question_in_category() por linha, evitado abaixo).
create or replace function app_private.catalog_subtree(p_roots uuid[])
returns table (root_id uuid, node_id uuid)
language sql stable set search_path = public, pg_temp
rows 30  -- subarvore tipica: dezenas de nos (o default 1000 levava a seq scan em questions)
as $$
  with recursive t as (
    select n.id as root_id, n.id as node_id from catalog_nodes n where n.id = any (p_roots)
    union
    select t.root_id, c.id from t join catalog_nodes c on c.parent_id = t.node_id
  )
  select root_id, node_id from t;
$$;

-- Pratica por etapa, em conjunto: disponiveis = questoes SERVIVEIS (servable_questions: quarentena, aposentadas, expiracao,
-- 5 alternativas, gate de acesso) dos nos da etapa e descendentes, com a dificuldade da etapa e a categoria pedida (mesma regra
-- de catalog_node_progress_by_category, em conjunto e sem fallback); respondidas = dessas, as que o usuario ja respondeu
-- (user_question_progress). Etapas sem questoes nao aparecem no resultado (o chamador usa 0).
create or replace function app_private.learning_step_practice(p_step_ids uuid[], p_category text default null)
returns table (step_id uuid, available int, answered int)
language sql stable set search_path = public, pg_temp
as $$
  with sn as (
    select x.step_id, x.catalog_node_id from learning_track_step_nodes x where x.step_id = any (p_step_ids)
  ), tree as (
    select distinct sn.step_id, st.node_id
    from sn join app_private.catalog_subtree(array(select distinct catalog_node_id from sn)) st on st.root_id = sn.catalog_node_id
  ), qs as (
    -- exists por questao (indice da PK de question_categories) em vez de materializar todas as categorias
    select distinct tr.step_id, q.id as question_id
    from tree tr
    join learning_track_steps s on s.id = tr.step_id
    join servable_questions q on q.catalog_node_id = tr.node_id
    where (s.practice_difficulty is null or q.difficulty = s.practice_difficulty)
      and (p_category is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select qs.step_id, count(*)::int, count(up.question_id)::int
  from qs
  left join user_question_progress up on up.question_id = qs.question_id and up.user_id = auth.uid()
  group by qs.step_id;
$$;

-- Etapas de uma trilha (ou so uma, p_only_step) no shape de get_learning_track.steps[] + colunas de apoio para as RPCs de escrita.
-- Fichas nao publicadas nao contam. Estado: completed (marco gravado, definitivo) > locked (pre-requisito pendente) >
-- in_progress (ficha lida, teoria marcada ou questao respondida) > not_started.
create or replace function app_private.learning_steps(p_track_id uuid, p_locale text, p_category text, p_only_step uuid default null)
returns table (step_id uuid, step_position int, unlocked boolean, sheets_total int, sheets_read int, available int, answered int,
               target int, theory_done_at timestamptz, practice_done_at timestamptz, completed_at timestamptz, step jsonb)
language sql stable set search_path = public, pg_temp
as $$
  with st as (
    select s.* from learning_track_steps s where s.track_id = p_track_id
  ), want as (
    select s.id from st s where p_only_step is null or s.id = p_only_step
  ), pr as (
    select * from app_private.learning_step_practice(array(select id from want), p_category)
  ), prog as (
    select p.* from user_track_step_progress p where p.user_id = auth.uid() and p.step_id in (select id from st)
  ), nodes as (
    select sn.step_id, array_agg(sn.catalog_node_id order by sn.catalog_node_id) as ids
    from learning_track_step_nodes sn where sn.step_id in (select id from want) group by sn.step_id
  ), sh as (
    select ss.step_id, array_agg(x.slug order by ss.position, x.slug) as slugs, count(*)::int as n, count(utp.read_at)::int as n_read
    from learning_track_step_sheets ss
    join theory_sheets x on x.id = ss.sheet_id and x.published
    left join user_theory_progress utp on utp.sheet_id = x.id and utp.user_id = auth.uid()
    where ss.step_id in (select id from want) group by ss.step_id
  )
  select s.id, s.position, u.unlocked, coalesce(sh.n, 0), coalesce(sh.n_read, 0), u.av, u.an, s.practice_target,
         g.theory_done_at, g.practice_done_at, g.completed_at,
         jsonb_build_object(
           'id', s.id, 'position', s.position, 'kind', s.kind,
           'title', coalesce(tr.title, s.title), 'objective', coalesce(tr.objective, s.objective),
           'state', case when g.completed_at is not null then 'completed'
                         when not u.unlocked then 'locked'
                         when g.theory_done_at is not null or u.an > 0 or coalesce(sh.n_read, 0) > 0 then 'in_progress'
                         else 'not_started' end,
           'node_ids', to_jsonb(coalesce(nodes.ids, '{}'::uuid[])),
           'sheet_slugs', to_jsonb(coalesce(sh.slugs, '{}'::text[])),
           'theory_done', g.theory_done_at is not null,
           'practice_target', s.practice_target, 'practice_answered', u.an, 'practice_available', u.av,
           'est_minutes', s.est_minutes, 'unlocked', u.unlocked)
  from st s
  join want w on w.id = s.id
  left join learning_track_step_translations tr on tr.step_id = s.id and tr.locale = p_locale
  left join prog g on g.step_id = s.id
  left join pr on pr.step_id = s.id
  left join nodes on nodes.step_id = s.id
  left join sh on sh.step_id = s.id
  cross join lateral (select
    coalesce(pr.available, 0) as av, coalesce(pr.answered, 0) as an,
    (cardinality(s.prerequisite_positions) = 0 or not exists (
       select 1 from st p
       where p.position = any (s.prerequisite_positions)
         and not exists (select 1 from prog g2 where g2.step_id = p.id and g2.completed_at is not null))) as unlocked) u
  order by s.position;
$$;

-- Atualiza "continuar de onde parou" nas matriculas das trilhas que contem a ficha (inclusive concluidas: se ganharem
-- etapas novas, voltam ao "continuar"; sem etapa pendente o get_continue_learning as ignora).
create or replace function app_private.touch_enrollments_for_sheet(p_user uuid, p_sheet uuid)
returns void language sql set search_path = public, pg_temp as $$
  update user_track_enrollments e
     set last_step_id = x.step_id, last_sheet_id = p_sheet, last_activity_at = now()
    from (select distinct on (s.track_id) s.track_id, s.id as step_id
            from learning_track_step_sheets ss join learning_track_steps s on s.id = ss.step_id
           where ss.sheet_id = p_sheet order by s.track_id, s.position) x
   where e.user_id = p_user and e.track_id = x.track_id;
$$;

-- FONTE UNICA dos campos de conclusao de trilha (list_learning_tracks, get_learning_track e get_continue_learning usam so isto):
--   completed = matricula com completed_at (marco historico: nunca e apagado, nem quando a trilha ganha etapas novas);
--   completed_steps = etapas ATUAIS da trilha com marco de conclusao do usuario; step_count = etapas atuais;
--   pending_new_steps = step_count - completed_steps se completed (etapas adicionadas depois da conclusao), senao 0.
create or replace function app_private.track_completion(p_track_ids uuid[])
returns table (track_id uuid, step_count int, step_minutes int, completed_steps int, enrolled boolean, completed boolean,
               pending_new_steps int)
language sql stable set search_path = public, pg_temp
rows 20
as $$
  select t.id, coalesce(sc.n, 0), sc.minutes, coalesce(cs.n, 0), e.track_id is not null, e.completed_at is not null,
         case when e.completed_at is not null then greatest(coalesce(sc.n, 0) - coalesce(cs.n, 0), 0) else 0 end
  from unnest(p_track_ids) t (id)
  left join lateral (select count(*)::int as n, sum(s.est_minutes)::int as minutes from learning_track_steps s where s.track_id = t.id) sc on true
  left join lateral (select count(*)::int as n from user_track_step_progress p join learning_track_steps s on s.id = p.step_id
                      where s.track_id = t.id and p.user_id = auth.uid() and p.completed_at is not null) cs on true
  left join user_track_enrollments e on e.track_id = t.id and e.user_id = auth.uid();
$$;

revoke all on function app_private.catalog_subtree(uuid[]), app_private.learning_step_practice(uuid[], text),
  app_private.learning_steps(uuid, text, text, uuid), app_private.touch_enrollments_for_sheet(uuid, uuid),
  app_private.track_completion(uuid[]) from public, anon;
grant execute on function app_private.catalog_subtree(uuid[]), app_private.learning_step_practice(uuid[], text),
  app_private.learning_steps(uuid, text, text, uuid), app_private.track_completion(uuid[]) to authenticated, service_role;
grant execute on function app_private.touch_enrollments_for_sheet(uuid, uuid) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------
-- 6. RPCs de leitura (security invoker: a RLS vale)
-- ---------------------------------------------------------------------------------------------------------------------
drop function if exists list_theory_sheets(uuid, text, text, text, text);  -- retorno ganhou node_title (reexecucao segura)
create or replace function list_theory_sheets(
  p_catalog_node_id uuid default null, p_subject text default null, p_kind text default null,
  p_locale text default 'pt-BR', p_category text default null
)
returns table (id uuid, slug text, title text, kind text, level text, read_minutes int, catalog_node_id uuid, subject text,
               order_index int, is_read boolean, is_favorite boolean, node_title text)
language sql stable set search_path = public, pg_temp
as $$
  select s.id, s.slug, coalesce(t.title, s.title), s.kind, s.level, s.read_minutes, s.catalog_node_id, s.subject, s.order_index,
         up.read_at is not null, uf.sheet_id is not null,
         -- subconsulta por PK: com parametros genericos o planner estimava 1 ficha e varria catalog_nodes por ficha
         (select coalesce(nt.title, n.title) from catalog_nodes n
            left join catalog_node_translations nt on nt.catalog_node_id = n.id and nt.locale = p_locale
           where n.id = s.catalog_node_id)
  from theory_sheets s
  left join theory_sheet_translations t on t.sheet_id = s.id and t.locale = p_locale
    and coalesce(t.source_version, 0) >= s.content_version  -- traducao desatualizada nao e servida: cai no portugues vigente
  left join user_theory_progress up on up.sheet_id = s.id and up.user_id = auth.uid()
  left join user_theory_favorites uf on uf.sheet_id = s.id and uf.user_id = auth.uid()
  where s.published
    and (p_catalog_node_id is null
         or s.catalog_node_id in (select node_id from app_private.catalog_subtree(array[p_catalog_node_id])))
    and (p_subject is null or s.subject = p_subject)
    and (p_kind is null or s.kind = p_kind)
    -- ficha sem categoria e neutra (vale em todas); com categorias, so nas listadas
    and (p_category is null
         or exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id and c.category = p_category)
         or not exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id))
  order by s.order_index, s.title, s.id;
$$;

create or replace function get_theory_sheet(p_slug text, p_locale text default 'pt-BR', p_category text default null)
returns jsonb
language plpgsql stable set search_path = public, pg_temp
as $$
declare
  s theory_sheets; t theory_sheet_translations; v_prev text; v_next text; v_qc int; v_node_title text;
begin
  select * into s from theory_sheets x where x.slug = p_slug and x.published;
  if not found then return null; end if;
  select * into t from theory_sheet_translations x where x.sheet_id = s.id and x.locale = p_locale
     and coalesce(x.source_version, 0) >= s.content_version;  -- desatualizada: serve o portugues vigente (requested_locale_served = false)
  select coalesce(nt.title, n.title) into v_node_title
    from catalog_nodes n left join catalog_node_translations nt on nt.catalog_node_id = n.id and nt.locale = p_locale
   where n.id = s.catalog_node_id;
  select x.prev_slug, x.next_slug into v_prev, v_next from (
    select y.id, lag(y.slug) over w as prev_slug, lead(y.slug) over w as next_slug
      from theory_sheets y where y.published and y.catalog_node_id = s.catalog_node_id
        and (p_category is null
             or exists (select 1 from theory_sheet_categories c where c.sheet_id = y.id and c.category = p_category)
             or not exists (select 1 from theory_sheet_categories c where c.sheet_id = y.id))
      window w as (order by y.order_index, y.id)) x where x.id = s.id;
  select count(*)::int into v_qc from servable_questions q
   where q.catalog_node_id in (select node_id from app_private.catalog_subtree(array[s.catalog_node_id]))
     and (p_category is null
          or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
          or (p_category in ('enem', 'vestibular') and not exists (select 1 from question_categories qc where qc.question_id = q.id)));
  return jsonb_build_object(
    'id', s.id, 'slug', s.slug, 'title', coalesce(t.title, s.title), 'kind', s.kind, 'level', s.level,
    'read_minutes', s.read_minutes, 'catalog_node_id', s.catalog_node_id, 'node_title', v_node_title, 'subject', s.subject,
    'order_index', s.order_index, 'body_md', coalesce(t.body_md, s.body_md), 'references', s.refs,
    'reference_date', s.reference_date, 'expires_at', s.expires_at, 'previous_slug', v_prev, 'next_slug', v_next,
    'question_count', v_qc,
    'is_read', exists (select 1 from user_theory_progress p where p.sheet_id = s.id and p.user_id = auth.uid() and p.read_at is not null),
    'is_favorite', exists (select 1 from user_theory_favorites f where f.sheet_id = s.id and f.user_id = auth.uid()),
    'requested_locale_served', p_locale = 'pt-BR' or t.sheet_id is not null,
    'translation_stale', exists (select 1 from theory_sheet_translations x where x.sheet_id = s.id and x.locale = p_locale
                                  and coalesce(x.source_version, 0) < s.content_version));
end $$;

drop function if exists list_learning_tracks(text, text, text);  -- retorno ganhou pending_new_steps (reexecucao segura)
create or replace function list_learning_tracks(p_subject text default null, p_category text default null, p_locale text default 'pt-BR')
returns table (id uuid, slug text, title text, description text, subjects text[], category text, step_count int,
               est_minutes int, completed_steps int, enrolled boolean, completed boolean, pending_new_steps int)
language sql stable set search_path = public, pg_temp
as $$
  select t.id, t.slug, coalesce(tr.title, t.title), coalesce(tr.description, t.description), t.subjects, t.category,
         c.step_count, coalesce(t.est_minutes, c.step_minutes, 0),
         c.completed_steps, c.enrolled, c.completed, c.pending_new_steps
  from learning_tracks t
  left join learning_track_translations tr on tr.track_id = t.id and tr.locale = p_locale
  join app_private.track_completion(array(select x.id from learning_tracks x where x.published)) c on c.track_id = t.id
  where t.published
    and (p_subject is null or p_subject = any (t.subjects))
    and (p_category is null or t.category is null or t.category = p_category)
  order by t.order_index, t.slug;
$$;

create or replace function get_learning_track(p_slug text, p_locale text default 'pt-BR', p_category text default null)
returns jsonb
language plpgsql stable set search_path = public, pg_temp
as $$
declare
  t learning_tracks; tr learning_track_translations; v_c record; v_steps jsonb;
begin
  select * into t from learning_tracks x where x.slug = p_slug and x.published;
  if not found then return null; end if;
  select * into tr from learning_track_translations x where x.track_id = t.id and x.locale = p_locale;
  select * into v_c from app_private.track_completion(array[t.id]);
  select coalesce(jsonb_agg(ls.step order by ls.step_position), '[]'::jsonb) into v_steps
    from app_private.learning_steps(t.id, p_locale, coalesce(p_category, t.category)) ls;
  return jsonb_build_object(
    'summary', jsonb_build_object(
      'id', t.id, 'slug', t.slug, 'title', coalesce(tr.title, t.title), 'description', coalesce(tr.description, t.description),
      'subjects', to_jsonb(t.subjects), 'category', t.category, 'step_count', v_c.step_count,
      'est_minutes', coalesce(t.est_minutes, v_c.step_minutes, 0), 'completed_steps', v_c.completed_steps, 'enrolled', v_c.enrolled,
      'completed', v_c.completed, 'pending_new_steps', v_c.pending_new_steps),
    'objectives', coalesce(tr.objectives, t.objectives),
    'requested_locale_served', p_locale = 'pt-BR' or tr.track_id is not null,
    'steps', v_steps);
end $$;

-- Continuar estudando. Retorno: null (nada a continuar) ou jsonb com 'kind':
--   'track': {kind, track_slug, track_title, step_title, completed_steps, step_count, completed, pending_new_steps,
--            sheet_slug|null, last_activity_at}
--            matricula mais recente com alguma etapa nao concluida (inclui trilha ja concluida que ganhou etapas novas);
--            etapa = ultima tocada se nao concluida, senao a primeira liberada; sheet_slug = ultima ficha tocada da etapa,
--            senao a primeira nao lida. Contagens/conclusao de app_private.track_completion.
--   'sheet': {kind, sheet_slug, sheet_title, node_title, subject, read_progress (0..1), last_opened_at}
--            ficha aberta (touch_theory_sheet) e ainda nao marcada como lida, sem trilha envolvida.
-- Vence a atividade mais recente: matricula (last_activity_at) x ficha (last_opened_at); empate = trilha. Fichas lidas,
-- despublicadas ou fora de p_category (mesma regra de list_theory_sheets) nao entram; titulos em p_locale com fallback pt-BR.
create or replace function get_continue_learning(p_locale text default 'pt-BR', p_category text default null)
returns jsonb
language plpgsql stable set search_path = public, pg_temp
as $$
declare
  e user_track_enrollments; t learning_tracks; ttl text; v_step uuid; v_step_title text; v_slug text; v_c record;
  v_track jsonb; sh record;
begin
  -- candidata: matricula com etapa pendente (completed_at da matricula nao decide: e marco historico)
  select x.* into e from user_track_enrollments x join learning_tracks lt on lt.id = x.track_id and lt.published
     and (p_category is null or lt.category is null or lt.category = p_category)
   where x.user_id = auth.uid()
     and exists (select 1 from learning_track_steps s where s.track_id = x.track_id and not exists (
           select 1 from user_track_step_progress p where p.user_id = x.user_id and p.step_id = s.id and p.completed_at is not null))
   order by x.last_activity_at desc limit 1;
  if found then
    select * into t from learning_tracks where id = e.track_id;
    select coalesce(tr.title, t.title) into ttl from (select 1) d left join learning_track_translations tr on tr.track_id = t.id and tr.locale = p_locale;
    select * into v_c from app_private.track_completion(array[t.id]);
    select (array_agg(x.step_id order by coalesce(x.step_id = e.last_step_id, false) desc, x.step_position)
              filter (where x.completed_at is null and x.unlocked))[1],
           (array_agg(x.step->>'title' order by coalesce(x.step_id = e.last_step_id, false) desc, x.step_position)
              filter (where x.completed_at is null and x.unlocked))[1]
      into v_step, v_step_title
      from app_private.learning_steps(t.id, p_locale, coalesce(p_category, t.category)) x;
    if v_step is not null then
      select x.slug into v_slug
        from learning_track_step_sheets ss join theory_sheets x on x.id = ss.sheet_id and x.published
        left join user_theory_progress up on up.sheet_id = x.id and up.user_id = auth.uid()
       where ss.step_id = v_step
       order by coalesce(x.id = e.last_sheet_id, false) desc, (up.read_at is not null), ss.position, x.slug limit 1;
      v_track := jsonb_build_object('kind', 'track', 'track_slug', t.slug, 'track_title', ttl, 'step_title', v_step_title,
        'completed_steps', v_c.completed_steps, 'step_count', v_c.step_count, 'completed', v_c.completed,
        'pending_new_steps', v_c.pending_new_steps, 'sheet_slug', v_slug, 'last_activity_at', e.last_activity_at);
    end if;
  end if;

  select s.slug, coalesce(st.title, s.title) as title, coalesce(nt.title, n.title) as node_title, s.subject,
         p.read_progress, p.last_opened_at
    into sh
    from user_theory_progress p
    join theory_sheets s on s.id = p.sheet_id and s.published
    join catalog_nodes n on n.id = s.catalog_node_id
    left join catalog_node_translations nt on nt.catalog_node_id = n.id and nt.locale = p_locale
    left join theory_sheet_translations st on st.sheet_id = s.id and st.locale = p_locale
      and coalesce(st.source_version, 0) >= s.content_version
   where p.user_id = auth.uid() and p.read_at is null and p.last_opened_at is not null
     and (p_category is null
          or exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id and c.category = p_category)
          or not exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id))
   order by p.last_opened_at desc, s.slug limit 1;
  if found and (v_track is null or sh.last_opened_at > e.last_activity_at) then
    return jsonb_build_object('kind', 'sheet', 'sheet_slug', sh.slug, 'sheet_title', sh.title, 'node_title', sh.node_title,
      'subject', sh.subject, 'read_progress', sh.read_progress, 'last_opened_at', sh.last_opened_at);
  end if;
  return v_track;
end $$;

-- Disponibilidade para a interface (mostrar/ocultar abas e atalhos por materia). Mesma visibilidade das listas: fichas
-- publicadas validas para p_category (regra de list_theory_sheets: sem categoria = neutra) e trilhas publicadas da categoria
-- ou sem categoria (regra de list_learning_tracks). Sem acesso (RLS) = listas vazias e false.
-- has_tracks = existe trilha publicada visivel (mesmo se ela nao listar materias); has_theory = theory_subjects nao vazio.
create or replace function get_learning_availability(p_category text default null)
returns jsonb
language sql stable set search_path = public, pg_temp
as $$
  with th as (
    select distinct s.subject from theory_sheets s
    where s.published
      and (p_category is null
           or exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id and c.category = p_category)
           or not exists (select 1 from theory_sheet_categories c where c.sheet_id = s.id))
  ), tk as (
    select t.subjects from learning_tracks t
    where t.published and (p_category is null or t.category is null or t.category = p_category)
  )
  select jsonb_build_object(
    'theory_subjects', coalesce((select jsonb_agg(subject order by subject) from th), '[]'::jsonb),
    'track_subjects', coalesce((select jsonb_agg(distinct u order by u) from tk, unnest(tk.subjects) u), '[]'::jsonb),
    'has_theory', exists (select 1 from th),
    'has_tracks', exists (select 1 from tk));
$$;

-- ---------------------------------------------------------------------------------------------------------------------
-- 7. RPCs de escrita do aluno (security definer, auth.uid(), mesmo gate de acesso das questoes, idempotentes)
-- ---------------------------------------------------------------------------------------------------------------------
create or replace function start_learning_track(p_track_id uuid)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  if not exists (select 1 from learning_tracks where id = p_track_id and published) then
    raise sqlstate 'PT409' using message = 'track_unavailable';
  end if;
  insert into user_track_enrollments (user_id, track_id) values (v_uid, p_track_id) on conflict do nothing;
end $$;

create or replace function mark_theory_read(p_sheet_id uuid)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_ver int;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select content_version into v_ver from theory_sheets where id = p_sheet_id and published;
  if not found then raise sqlstate 'PT409' using message = 'sheet_unavailable'; end if;
  insert into user_theory_progress (user_id, sheet_id, content_version, read_at, read_progress)
  values (v_uid, p_sheet_id, v_ver, now(), 1)
  on conflict (user_id, sheet_id) do update
    set content_version = excluded.content_version, read_at = coalesce(user_theory_progress.read_at, now()),
        read_progress = 1, updated_at = now();
  perform app_private.touch_enrollments_for_sheet(v_uid, p_sheet_id);
end $$;

-- Abertura/leitura parcial de ficha (sem marcar como lida): grava last_opened_at = now() e read_progress (0..1, so aumenta;
-- nulo = manter). Idempotente por (usuario, ficha). Alimenta get_continue_learning kind='sheet'. Erros: CONTRATOS.md (PT402/PT409/PT422).
create or replace function touch_theory_sheet(p_sheet_id uuid, p_progress numeric default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_ver int;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_progress is not null and (p_progress < 0 or p_progress > 1) then
    raise sqlstate 'PT422' using message = 'invalid_progress', detail = format('progress=%s;min=0;max=1', p_progress);
  end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select content_version into v_ver from theory_sheets where id = p_sheet_id and published;
  if not found then raise sqlstate 'PT409' using message = 'sheet_unavailable'; end if;
  insert into user_theory_progress (user_id, sheet_id, content_version, read_at, last_opened_at, read_progress)
  values (v_uid, p_sheet_id, v_ver, null, now(), round(coalesce(p_progress, 0), 3))
  on conflict (user_id, sheet_id) do update
    set last_opened_at = now(), updated_at = now(),
        read_progress = greatest(user_theory_progress.read_progress, round(coalesce(p_progress, 0), 3));
  perform app_private.touch_enrollments_for_sheet(v_uid, p_sheet_id);
end $$;

create or replace function set_theory_favorite(p_sheet_id uuid, p_value boolean)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  if p_value is true then
    if not exists (select 1 from theory_sheets where id = p_sheet_id and published) then
      raise sqlstate 'PT409' using message = 'sheet_unavailable';
    end if;
    insert into user_theory_favorites (user_id, sheet_id) values (v_uid, p_sheet_id) on conflict do nothing;
    perform app_private.touch_enrollments_for_sheet(v_uid, p_sheet_id);
  else
    delete from user_theory_favorites where user_id = v_uid and sheet_id = p_sheet_id;
  end if;
end $$;

-- Eventos: 'theory_done' (todas as fichas publicadas da etapa lidas, ou etapa sem fichas) e 'practice_done' (respondidas >=
-- min(practice_target, disponiveis), contado AQUI; o cliente nao envia contagem). Marcos ja gravados nao sao revalidados
-- (questao que deixa de ser servivel nao desfaz nem quebra a trilha). Etapa so conclui quando: teoria ok (se ha fichas) e
-- pratica ok (alvo 0, sem questoes disponiveis, ou marco gravado). Erros: CONTRATOS.md (PT409 step_locked/step_unavailable,
-- PT422 theory_not_read/practice_not_reached/invalid_event, PT402 premium_required).
create or replace function record_track_step_progress(
  p_step_id uuid, p_event text, p_locale text default 'pt-BR', p_category text default null
)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_uid uuid := auth.uid(); v_track learning_tracks; v_step_track uuid; r record; v_cat text;
  v_theory_at timestamptz; v_practice_at timestamptz; v_done boolean;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_event is null or p_event not in ('theory_done', 'practice_done') then
    raise sqlstate 'PT422' using message = 'invalid_event', detail = format('event=%s;allowed=theory_done,practice_done', p_event);
  end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select track_id into v_step_track from learning_track_steps where id = p_step_id;
  select * into v_track from learning_tracks where id = v_step_track and published;
  if not found then raise sqlstate 'PT409' using message = 'step_unavailable'; end if;
  v_cat := coalesce(p_category, v_track.category);

  insert into user_track_enrollments (user_id, track_id) values (v_uid, v_track.id) on conflict do nothing;
  select * into r from app_private.learning_steps(v_track.id, p_locale, v_cat, p_step_id);

  if r.completed_at is null then
    if not r.unlocked then
      raise sqlstate 'PT409' using message = 'step_locked', detail = 'missing_positions=' || (
        select string_agg(p.position::text, ',' order by p.position) from learning_track_steps s join learning_track_steps p
            on p.track_id = s.track_id and p.position = any (s.prerequisite_positions)
         where s.id = p_step_id and not exists (select 1 from user_track_step_progress g
            where g.user_id = v_uid and g.step_id = p.id and g.completed_at is not null));
    end if;
    if p_event = 'theory_done' and r.theory_done_at is null and r.sheets_read < r.sheets_total then
      raise sqlstate 'PT422' using message = 'theory_not_read', detail = format('read=%s;required=%s', r.sheets_read, r.sheets_total);
    end if;
    if p_event = 'practice_done' and r.practice_done_at is null and r.answered < least(r.target, r.available) then
      raise sqlstate 'PT422' using message = 'practice_not_reached',
        detail = format('answered=%s;required=%s;target=%s;available=%s', r.answered, least(r.target, r.available), r.target, r.available);
    end if;
    v_theory_at := case when p_event = 'theory_done' then coalesce(r.theory_done_at, now()) else r.theory_done_at end;
    v_practice_at := case when p_event = 'practice_done' then coalesce(r.practice_done_at, now()) else r.practice_done_at end;
    v_done := (r.sheets_total = 0 or v_theory_at is not null)
          and (r.target = 0 or r.available = 0 or v_practice_at is not null);
    insert into user_track_step_progress (user_id, step_id, theory_done_at, practice_done_at, completed_at)
    values (v_uid, p_step_id, v_theory_at, v_practice_at, case when v_done then now() end)
    on conflict (user_id, step_id) do update
      set theory_done_at = excluded.theory_done_at, practice_done_at = excluded.practice_done_at,
          completed_at = excluded.completed_at;
    update user_track_enrollments
       set last_step_id = p_step_id, last_activity_at = now(),
           completed_at = case when not exists (
             select 1 from learning_track_steps s where s.track_id = v_track.id and not exists (
               select 1 from user_track_step_progress p
                where p.user_id = v_uid and p.step_id = s.id and p.completed_at is not null))
             then coalesce(completed_at, now()) else completed_at end
     where user_id = v_uid and track_id = v_track.id;
    perform register_activity_completion();
  end if;
  return (select ls.step from app_private.learning_steps(v_track.id, p_locale, v_cat, p_step_id) ls);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------
-- 8. Servico (importacao idempotente por source_id/slug; so service_role) e admin
-- ---------------------------------------------------------------------------------------------------------------------
-- Regra D3 (publicar so trilha completa). "Etapa de topico" = kind 'mixed' (teoria + pratica de um topico); practice/review/
-- assessment/mock nao exigem ficha. Cada etapa de topico precisa de >= 1 ficha vinculada com review_state 'aprovada' E published.
-- Trilha sem etapas tambem e incompleta. Erro: PT409 track_incomplete, detail 'slug=..;missing_theory_positions=1,4' ou 'slug=..;steps=0'.
-- Limite conhecido: despublicar uma ficha depois (admin_set_theory_review) nao despublica a trilha; a etapa so perde a teoria visivel.
create or replace function app_private.assert_learning_track_complete(p_track_id uuid)
returns void language plpgsql stable set search_path = public, pg_temp as $$
declare v_slug text; v_missing text;
begin
  select slug into v_slug from learning_tracks where id = p_track_id;
  if not exists (select 1 from learning_track_steps where track_id = p_track_id) then
    raise sqlstate 'PT409' using message = 'track_incomplete', detail = format('slug=%s;steps=0', v_slug);
  end if;
  select string_agg(s.position::text, ',' order by s.position) into v_missing from learning_track_steps s
   where s.track_id = p_track_id and s.kind = 'mixed' and not exists (
     select 1 from learning_track_step_sheets ss join theory_sheets t on t.id = ss.sheet_id
      where ss.step_id = s.id and t.published and t.review_state = 'aprovada');
  if v_missing is not null then
    raise sqlstate 'PT409' using message = 'track_incomplete', detail = format('slug=%s;missing_theory_positions=%s', v_slug, v_missing);
  end if;
end $$;
revoke all on function app_private.assert_learning_track_complete(uuid) from public, anon, authenticated;

-- p_review_state/p_requires_human_review/p_published nulos = manter o valor atual (novo registro: rascunho/false/false), para que
-- reimportar nunca despublique nem publique sozinho. p_categories nulo = nao mexe; '{}' = limpa. p_translations:
-- {"en":{"title":..,"body_md":..},"es":{...}}. Retorna o id da ficha.
create or replace function content_upsert_theory_sheet(
  p_source_id text, p_slug text, p_catalog_node_id uuid, p_title text, p_body_md text,
  p_kind text default 'ficha', p_level text default null, p_references jsonb default '[]'::jsonb,
  p_read_minutes int default null, p_order_index int default 0, p_origin text default null,
  p_reference_date date default null, p_expires_at date default null,
  p_review_state text default null, p_requires_human_review boolean default null, p_published boolean default null,
  p_categories text[] default null, p_translations jsonb default null, p_batch_code text default null
) returns uuid
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_subject text; v_id uuid; v_batch uuid; k text; v jsonb; v_ver int; v_sv int;
begin
  select subject into v_subject from catalog_nodes where id = p_catalog_node_id;
  if not found then raise sqlstate 'PT422' using message = 'catalog_node_not_found', detail = format('catalog_node_id=%s', p_catalog_node_id); end if;
  if p_batch_code is not null then
    select id into v_batch from content_batches where code = p_batch_code;
    if not found then raise sqlstate 'PT422' using message = 'batch_not_found', detail = format('batch_code=%s', p_batch_code); end if;
  end if;
  insert into theory_sheets (source_id, slug, catalog_node_id, subject, kind, level, title, body_md, refs, read_minutes,
    order_index, origin, reference_date, expires_at, review_state, requires_human_review, published, batch_id)
  values (p_source_id, p_slug, p_catalog_node_id, v_subject, coalesce(p_kind, 'ficha'), p_level, p_title, p_body_md,
    coalesce(p_references, '[]'::jsonb), p_read_minutes, coalesce(p_order_index, 0), p_origin, p_reference_date, p_expires_at,
    coalesce(p_review_state, 'rascunho'), coalesce(p_requires_human_review, false), coalesce(p_published, false), v_batch)
  on conflict (source_id) do update set
    slug = excluded.slug, catalog_node_id = excluded.catalog_node_id, subject = excluded.subject, kind = excluded.kind,
    level = excluded.level, title = excluded.title, body_md = excluded.body_md, refs = excluded.refs,
    read_minutes = excluded.read_minutes, order_index = excluded.order_index, origin = excluded.origin,
    reference_date = excluded.reference_date, expires_at = excluded.expires_at,
    review_state = coalesce(p_review_state, theory_sheets.review_state),
    requires_human_review = coalesce(p_requires_human_review, theory_sheets.requires_human_review),
    published = coalesce(p_published, theory_sheets.published),
    batch_id = coalesce(v_batch, theory_sheets.batch_id),
    content_version = theory_sheets.content_version + case when theory_sheets.body_md is distinct from excluded.body_md then 1 else 0 end
  -- reimportacao identica nao grava (updated_at e content_version ficam como estao)
  where (theory_sheets.slug, theory_sheets.catalog_node_id, theory_sheets.subject, theory_sheets.kind, theory_sheets.level,
         theory_sheets.title, theory_sheets.body_md, theory_sheets.refs, theory_sheets.read_minutes, theory_sheets.order_index,
         theory_sheets.origin, theory_sheets.reference_date, theory_sheets.expires_at, theory_sheets.review_state,
         theory_sheets.requires_human_review, theory_sheets.published, theory_sheets.batch_id)
    is distinct from (excluded.slug, excluded.catalog_node_id, excluded.subject, excluded.kind, excluded.level,
         excluded.title, excluded.body_md, excluded.refs, excluded.read_minutes, excluded.order_index,
         excluded.origin, excluded.reference_date, excluded.expires_at, coalesce(p_review_state, theory_sheets.review_state),
         coalesce(p_requires_human_review, theory_sheets.requires_human_review), coalesce(p_published, theory_sheets.published),
         coalesce(v_batch, theory_sheets.batch_id))
  returning id, content_version into v_id, v_ver;
  if v_id is null then
    select id, content_version into v_id, v_ver from theory_sheets where source_id = p_source_id;
  end if;

  if p_categories is not null then
    delete from theory_sheet_categories where sheet_id = v_id and category <> all (p_categories);
    insert into theory_sheet_categories (sheet_id, category)
      select v_id, c from unnest(p_categories) c on conflict do nothing;
  end if;
  if p_translations is not null then
    for k, v in select * from jsonb_each(p_translations) loop
      v_sv := coalesce((v->>'source_version')::int, v_ver);
      if v_sv < 1 or v_sv > v_ver then
        raise sqlstate 'PT422' using message = 'invalid_source_version', detail = format('source_id=%s;locale=%s;source_version=%s;content_version=%s', p_source_id, k, v_sv, v_ver);
      end if;
      insert into theory_sheet_translations (sheet_id, locale, title, body_md, source_version)
      values (v_id, k, v->>'title', v->>'body_md', v_sv)
      on conflict (sheet_id, locale) do update set title = excluded.title, body_md = excluded.body_md, source_version = excluded.source_version
        where (theory_sheet_translations.title, theory_sheet_translations.body_md, theory_sheet_translations.source_version)
          is distinct from (excluded.title, excluded.body_md, excluded.source_version);
    end loop;
  end if;
  return v_id;
end $$;

-- Trilha + etapas por slug/posicao (ids de etapa estaveis: o progresso dos alunos sobrevive a reimportacoes). p_steps (jsonb array):
-- [{position, kind, title, objective, practice_target, practice_difficulty, est_minutes, config, prerequisite_positions[],
--   node_ids[], sheet_slugs[], translations:{en:{title,objective}}}]. p_steps vazio = nao mexe nas etapas; com itens, etapas
-- cujas posicoes sumiram sao removidas (e o marco delas junto; matricula sem etapa pendente restante passa a concluida;
-- completed_at ja gravado nunca e apagado). Posicoes novas = etapas novas (ids novos); posicoes mantidas = mesmos ids e
-- progresso intacto. Trilha concluida que ganha etapas: continua completed, pending_new_steps > 0 e volta ao "continuar". Slugs de ficha inexistentes nao
-- geram vinculo (o importador apply_to_db.py recusa isso por padrao e relata em DEPENDENCIAS_TRILHAS.md). Pre-requisito deve apontar para posicao
-- anterior existente. Nulos = manter valor atual. Reimportacao identica nao grava nada (updated_at intacto). Se a trilha termina publicada,
-- vale a regra D3 (assert_learning_track_complete): PT409 track_incomplete e nada da chamada fica gravado.
create or replace function content_upsert_learning_track(
  p_slug text, p_title text, p_description text default null, p_subjects text[] default '{}', p_category text default null,
  p_status text default null, p_published boolean default null, p_est_minutes int default null, p_objectives jsonb default null,
  p_version int default null, p_order_index int default 0, p_translations jsonb default null, p_steps jsonb default '[]'::jsonb
) returns uuid
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_id uuid; e jsonb; k text; v jsonb; v_sid uuid; v_pos int; v_positions int[]; v_pre int[];
begin
  if p_steps is not null and jsonb_typeof(p_steps) <> 'array' then raise sqlstate 'PT422' using message = 'invalid_steps', detail = 'steps must be a json array'; end if;
  insert into learning_tracks (slug, title, description, subjects, category, status, published, est_minutes, objectives, version, order_index)
  values (p_slug, p_title, p_description, coalesce(p_subjects, '{}'), p_category, coalesce(p_status, 'rascunho'),
    coalesce(p_published, false), p_est_minutes, coalesce(p_objectives, '[]'::jsonb), coalesce(p_version, 1), coalesce(p_order_index, 0))  -- order_index nulo: novo = 0, existente = mantem
  on conflict (slug) do update set
    title = excluded.title, description = excluded.description, subjects = excluded.subjects, category = excluded.category,
    est_minutes = excluded.est_minutes, order_index = coalesce(p_order_index, learning_tracks.order_index),
    status = coalesce(p_status, learning_tracks.status), published = coalesce(p_published, learning_tracks.published),
    objectives = coalesce(p_objectives, learning_tracks.objectives), version = coalesce(p_version, learning_tracks.version)
  where (learning_tracks.title, learning_tracks.description, learning_tracks.subjects, learning_tracks.category, learning_tracks.est_minutes,
         learning_tracks.order_index, learning_tracks.status, learning_tracks.published, learning_tracks.objectives, learning_tracks.version)
    is distinct from (excluded.title, excluded.description, excluded.subjects, excluded.category, excluded.est_minutes,
         coalesce(p_order_index, learning_tracks.order_index), coalesce(p_status, learning_tracks.status), coalesce(p_published, learning_tracks.published),
         coalesce(p_objectives, learning_tracks.objectives), coalesce(p_version, learning_tracks.version))
  returning id into v_id;
  if v_id is null then
    select id into v_id from learning_tracks where slug = p_slug;
  end if;

  if p_translations is not null then
    for k, v in select * from jsonb_each(p_translations) loop
      insert into learning_track_translations (track_id, locale, title, description, objectives)
      values (v_id, k, v->>'title', v->>'description', v->'objectives')
      on conflict (track_id, locale) do update set title = excluded.title, description = excluded.description, objectives = excluded.objectives
        where (learning_track_translations.title, learning_track_translations.description, learning_track_translations.objectives)
          is distinct from (excluded.title, excluded.description, excluded.objectives);
    end loop;
  end if;

  if p_steps is not null and jsonb_array_length(p_steps) > 0 then
    select array_agg((x->>'position')::int) into v_positions from jsonb_array_elements(p_steps) x;
    for e in select * from jsonb_array_elements(p_steps) loop
      v_pos := (e->>'position')::int;
      v_pre := coalesce(array(select jsonb_array_elements_text(e->'prerequisite_positions')::int), '{}');
      if exists (select 1 from unnest(v_pre) q where q >= v_pos or q <> all (v_positions)) then
        raise sqlstate 'PT422' using message = 'invalid_prerequisite', detail = format('position=%s;prerequisites=%s', v_pos, v_pre);
      end if;
      insert into learning_track_steps (track_id, position, kind, title, objective, practice_target, practice_difficulty,
        est_minutes, config, prerequisite_positions)
      values (v_id, v_pos, coalesce(e->>'kind', 'mixed'), e->>'title', e->>'objective', coalesce((e->>'practice_target')::int, 0),
        e->>'practice_difficulty', (e->>'est_minutes')::int, coalesce(e->'config', '{}'::jsonb), v_pre)
      on conflict (track_id, position) do update set
        kind = excluded.kind, title = excluded.title, objective = excluded.objective, practice_target = excluded.practice_target,
        practice_difficulty = excluded.practice_difficulty, est_minutes = excluded.est_minutes, config = excluded.config,
        prerequisite_positions = excluded.prerequisite_positions
      where (learning_track_steps.kind, learning_track_steps.title, learning_track_steps.objective, learning_track_steps.practice_target,
             learning_track_steps.practice_difficulty, learning_track_steps.est_minutes, learning_track_steps.config,
             learning_track_steps.prerequisite_positions)
        is distinct from (excluded.kind, excluded.title, excluded.objective, excluded.practice_target, excluded.practice_difficulty,
             excluded.est_minutes, excluded.config, excluded.prerequisite_positions)
      returning id into v_sid;
      if v_sid is null then
        select id into v_sid from learning_track_steps where track_id = v_id and position = v_pos;
      end if;

      delete from learning_track_step_nodes where step_id = v_sid
        and catalog_node_id::text <> all (coalesce(array(select jsonb_array_elements_text(e->'node_ids')), '{}'));
      insert into learning_track_step_nodes (step_id, catalog_node_id)
        select v_sid, n::uuid from jsonb_array_elements_text(coalesce(e->'node_ids', '[]'::jsonb)) n on conflict do nothing;

      -- vinculos por diferenca (nada e regravado se a lista nao mudou); posicao = ordem entre as fichas existentes
      delete from learning_track_step_sheets ss where ss.step_id = v_sid and not exists (
        select 1 from jsonb_array_elements_text(coalesce(e->'sheet_slugs', '[]'::jsonb)) j (slug)
          join theory_sheets t on t.slug = j.slug where t.id = ss.sheet_id);
      insert into learning_track_step_sheets (step_id, sheet_id, position)
      select v_sid, x.id, row_number() over (order by x.o) from (
        select distinct on (t.id) t.id, j.o from jsonb_array_elements_text(coalesce(e->'sheet_slugs', '[]'::jsonb)) with ordinality j (slug, o)
          join theory_sheets t on t.slug = j.slug order by t.id, j.o) x
      on conflict (step_id, sheet_id) do update set position = excluded.position
        where learning_track_step_sheets.position is distinct from excluded.position;

      if e->'translations' is not null then
        for k, v in select * from jsonb_each(e->'translations') loop
          insert into learning_track_step_translations (step_id, locale, title, objective)
          values (v_sid, k, v->>'title', v->>'objective')
          on conflict (step_id, locale) do update set title = excluded.title, objective = excluded.objective
            where (learning_track_step_translations.title, learning_track_step_translations.objective)
              is distinct from (excluded.title, excluded.objective);
        end loop;
      end if;
    end loop;
    delete from learning_track_steps where track_id = v_id and position <> all (v_positions);
    -- reducao: quem tinha concluido todas as etapas que SOBRARAM ganha o marco agora (nao fica preso a uma etapa que nao
    -- existe mais); marcos ja gravados nunca sao apagados
    update user_track_enrollments e set completed_at = now()
     where e.track_id = v_id and e.completed_at is null
       and not exists (select 1 from learning_track_steps s where s.track_id = v_id and not exists (
             select 1 from user_track_step_progress p where p.user_id = e.user_id and p.step_id = s.id and p.completed_at is not null));
  end if;
  -- D3: trilha publicada (nova, publicada agora ou reimportada) so fica se completa; senao a chamada inteira e desfeita
  if (select published from learning_tracks where id = v_id) then
    perform app_private.assert_learning_track_complete(v_id);
  end if;
  return v_id;
end $$;

-- Revisao em lote (admin), no molde de admin_review_questions: valida, atualiza e audita por ficha. Estados que nao sao
-- revisada_ia/aprovada despublicam. 'aprovada' = revisao humana (limpa requires_human_review). p_publish true so passa se o
-- estado final for publicavel. Retorna quantas fichas mudaram.
create or replace function admin_set_theory_review(
  p_ids uuid[], p_state text, p_note text default null, p_publish boolean default null
) returns integer language plpgsql security definer set search_path = public, pg_temp as $$
declare v_n integer := 0; r theory_sheets; v_req boolean; v_pub boolean;
begin
  perform require_admin();
  if p_ids is null or cardinality(p_ids) = 0 or cardinality(p_ids) > 500 then
    raise sqlstate 'PT422' using message = 'invalid_ids', detail = format('count=%s;min=1;max=500', coalesce(cardinality(p_ids), 0));
  end if;
  if p_state is null or p_state not in ('rascunho', 'revisada_ia', 'revisao_humana_pendente', 'aprovada', 'em_revisao', 'aposentada') then
    raise sqlstate 'PT422' using message = 'invalid_state', detail = format('state=%s', p_state);
  end if;
  for r in select * from theory_sheets where id = any (p_ids) order by id for update loop
    v_req := case p_state when 'aprovada' then false when 'revisao_humana_pendente' then true else r.requires_human_review end;
    v_pub := case when p_state <> 'aprovada' or v_req then false else coalesce(p_publish, r.published) end;
    if p_publish is true and not v_pub then
      raise sqlstate 'PT409' using message = 'sheet_not_publishable', detail = format('slug=%s;state=%s;requires_human_review=%s', r.slug, p_state, v_req);
    end if;
    update theory_sheets
       set review_state = p_state, requires_human_review = v_req, published = v_pub,
           reviewed_at = now(), reviewed_by = auth.uid(), review_note = nullif(btrim(p_note), '')
     where id = r.id;
    perform audit_event('theory.review.' || p_state, 'theory_sheet', r.id::text,
      jsonb_build_object('review_state', r.review_state, 'requires_human_review', r.requires_human_review, 'published', r.published),
      jsonb_build_object('review_state', p_state, 'requires_human_review', v_req, 'published', v_pub),
      nullif(btrim(p_note), ''));
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;

-- Status da trilha (admin). Caminho oficial de publicacao: 'publicada' => published true, so se a trilha passa na regra D3
-- (PT409 track_incomplete); qualquer outro status despublica. Mesmo status = no-op (retorna 0, sem auditoria nem updated_at).
create or replace function admin_set_learning_track_status(p_track_id uuid, p_status text, p_note text default null)
returns integer language plpgsql security definer set search_path = public, pg_temp as $$
declare r learning_tracks; v_pub boolean;
begin
  perform require_admin();
  if p_status is null or p_status not in ('rascunho', 'revisada_ia', 'publicada', 'aposentada') then
    raise sqlstate 'PT422' using message = 'invalid_status', detail = format('status=%s;allowed=rascunho,revisada_ia,publicada,aposentada', p_status);
  end if;
  select * into r from learning_tracks where id = p_track_id for update;
  if not found then raise sqlstate 'PT409' using message = 'track_unavailable'; end if;
  v_pub := p_status = 'publicada';
  if v_pub then perform app_private.assert_learning_track_complete(r.id); end if;
  if r.status = p_status and r.published = v_pub then return 0; end if;
  update learning_tracks set status = p_status, published = v_pub where id = r.id;
  perform audit_event('track.status.' || p_status, 'learning_track', r.id::text,
    jsonb_build_object('status', r.status, 'published', r.published), jsonb_build_object('status', p_status, 'published', v_pub),
    nullif(btrim(p_note), ''));
  return 1;
end $$;


-- Traducao avulsa de ficha ja existente (por source_id). p_source_version = content_version da ficha que foi traduzida:
-- 1..content_version vigente (PT422 invalid_source_version fora disso; maior que a vigente seria traduzir um texto que ainda nao existe).
-- Menor que a vigente = traducao desatualizada: grava e get_theory_sheet devolve translation_stale = true. Idempotente (igual nao grava).
-- Titulo e corpo juntos (a tabela recusa vazio). Nunca publica nem muda estado editorial. Retorna o id da ficha.
create or replace function content_upsert_theory_translation(
  p_source_id text, p_locale text, p_title text, p_body_md text, p_source_version int
) returns uuid
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid; v_ver int;
begin
  if p_locale is null or p_locale not in ('en', 'es') then
    raise sqlstate 'PT422' using message = 'invalid_locale', detail = format('locale=%s;allowed=en,es', p_locale);
  end if;
  select id, content_version into v_id, v_ver from theory_sheets where source_id = p_source_id;
  if not found then raise sqlstate 'PT422' using message = 'sheet_not_found', detail = format('source_id=%s', p_source_id); end if;
  if p_source_version is null or p_source_version < 1 or p_source_version > v_ver then
    raise sqlstate 'PT422' using message = 'invalid_source_version', detail = format('source_id=%s;locale=%s;source_version=%s;content_version=%s', p_source_id, p_locale, p_source_version, v_ver);
  end if;
  insert into theory_sheet_translations (sheet_id, locale, title, body_md, source_version)
  values (v_id, p_locale, p_title, p_body_md, p_source_version)
  on conflict (sheet_id, locale) do update set title = excluded.title, body_md = excluded.body_md, source_version = excluded.source_version
    where (theory_sheet_translations.title, theory_sheet_translations.body_md, theory_sheet_translations.source_version)
      is distinct from (excluded.title, excluded.body_md, excluded.source_version);
  return v_id;
end $$;

-- Proximo topico de pratica de uma etapa com VARIOS topicos (substitui o sorteio do cliente): entre os nos da etapa (cada um com
-- seus descendentes, mesma regra de app_private.learning_step_practice: servable_questions, dificuldade da etapa, categoria) devolve
-- o de MENOR proporcao respondida/disponivel que ainda tem questao nao respondida (empate: menos respondidas, depois id), de modo
-- que todos os topicos da etapa sejam cobertos antes de qualquer um repetir. node_id nulo = nada a praticar (sem questoes ou tudo
-- respondido; o app oferece refazer erros). nodes[] traz a cobertura por topico (disponiveis/respondidas) para a UI.
create or replace function next_practice_node(p_step_id uuid, p_category text default null)
returns jsonb language plpgsql stable set search_path = public, pg_temp as $$  -- invoker: leitura, a RLS vale
declare v_uid uuid := auth.uid(); v_track learning_tracks; v_diff text; v_cat text; v_nodes jsonb; v_pick uuid; v_rem int;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select t.* into v_track from learning_track_steps s join learning_tracks t on t.id = s.track_id where s.id = p_step_id and t.published;
  if not found then raise sqlstate 'PT409' using message = 'step_unavailable'; end if;
  v_cat := coalesce(p_category, v_track.category);
  select practice_difficulty into v_diff from learning_track_steps where id = p_step_id;
  with sn as (
    select catalog_node_id from learning_track_step_nodes where step_id = p_step_id
  ), tree as (
    select st.root_id, st.node_id from app_private.catalog_subtree(array(select catalog_node_id from sn)) st
  ), qs as (
    select distinct tr.root_id, q.id as question_id
    from tree tr join servable_questions q on q.catalog_node_id = tr.node_id
    where (v_diff is null or q.difficulty = v_diff)
      and (v_cat is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = v_cat)
           or (v_cat in ('enem', 'vestibular') and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  ), agg as (
    select sn.catalog_node_id as node_id, count(qs.question_id)::int as av, count(up.question_id)::int as an
    from sn left join qs on qs.root_id = sn.catalog_node_id
    left join user_question_progress up on up.question_id = qs.question_id and up.user_id = v_uid
    group by sn.catalog_node_id
  )
  select coalesce(jsonb_agg(jsonb_build_object('node_id', node_id, 'available', av, 'answered', an) order by node_id), '[]'::jsonb),
         (array_agg(node_id order by an::numeric / nullif(av, 0), an, node_id) filter (where av > an))[1],
         count(*) filter (where av > an)::int
    into v_nodes, v_pick, v_rem
    from agg;
  return jsonb_build_object('step_id', p_step_id, 'node_id', v_pick, 'remaining_nodes', coalesce(v_rem, 0), 'nodes', v_nodes);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------
-- 9. Permissoes
-- ---------------------------------------------------------------------------------------------------------------------
select app_grant_functions(array['list_theory_sheets', 'get_theory_sheet', 'list_learning_tracks', 'get_learning_track',
  'get_continue_learning', 'get_learning_availability', 'start_learning_track', 'mark_theory_read', 'touch_theory_sheet', 'set_theory_favorite',
  'record_track_step_progress', 'next_practice_node'],
  array['authenticated', 'service_role']);
select app_grant_functions(array['content_upsert_theory_sheet', 'content_upsert_learning_track', 'content_upsert_theory_translation'], array['service_role']);
select app_grant_functions(array['admin_set_theory_review', 'admin_set_learning_track_status'], array['authenticated']);

notify pgrst, 'reload schema';
