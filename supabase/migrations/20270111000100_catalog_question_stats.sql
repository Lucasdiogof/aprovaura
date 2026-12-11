-- Contadores agregados do catalogo (Praticar -> materia -> topicos). ADITIVA: nao altera tabela, view nem RPC existente.
--
-- Problema: content_category_subjects / catalog_children / catalog_node_progress_by_category percorrem as questoes servaveis a cada
-- abertura de tela (custo proporcional ao banco de questoes). Aqui as contagens ficam pre-calculadas por (no, categoria, dificuldade,
-- 5 alternativas, validade) e so os nos com questoes MUDADAS sao recontados.
--
-- Regra de "servivel" (identica a view servable_questions + app_private.hidden_question_ids()):
--   fora da contagem: provenance em_revisao/aposentada e quarentena (question_quality_flags.estado = 'quarentena').
--   decididas na LEITURA (por isso ficam como dimensao): 5 alternativas (so clientes com x-aura-options-max >= 5) e validade
--   (expires_at < current_date). Assim a virada do dia e a versao do cliente nao exigem recontagem.
-- Categoria: uma questao em varias categorias conta UMA vez em cada (nunca somar categorias); 'all' = questoes distintas.
--   Compatibilidade preservada: sem nenhuma categoria => conta em 'enem' e 'vestibular'.
--
-- Atualizacao: triggers de COMANDO so MARCAM os nos tocados; um gatilho adiado (no COMMIT) recalcula esses nos uma vez por
-- transacao, em conjunto. Importacao em lote = 1 recontagem por commit, nunca por linha. Se a recontagem falhar, a transacao de quem
-- importa NAO falha: o erro vai para catalog_stats_meta.last_error, os nos continuam marcados, e
-- app_private.catalog_stats_rebuild_all() / public.catalog_stats_verify() corrigem e detectam divergencia.
-- TRUNCATE (questions, categorias, proveniencia, flags) marca todos os nos (trigger de TRUNCATE); catalog_stats_rebuild_all() tambem serve.
-- Rollback: supabase/rollbacks/20270111000100_catalog_question_stats.down.sql

-- 1. Tabelas ----------------------------------------------------------------------------------------------------------------
create table if not exists public.catalog_node_question_stats (
  node_id        uuid    not null references public.catalog_nodes (id) on delete cascade,
  category       text    not null,                 -- 'all' | enem | vestibular | concurso | ...
  difficulty     text    not null,                 -- '' quando a questao nao tem dificuldade
  five_options   boolean not null,
  expires_on     date    not null default 'infinity',
  question_count integer not null check (question_count > 0),
  primary key (node_id, category, difficulty, five_options, expires_on)
);

create table if not exists public.catalog_subject_question_stats (
  subject        text    not null,
  category       text    not null,
  five_options   boolean not null,
  expires_on     date    not null default 'infinity',
  question_count integer not null check (question_count > 0),
  primary key (subject, category, five_options, expires_on)
);

create table if not exists public.catalog_stats_meta (
  id            boolean primary key default true check (id),
  version       bigint  not null default 1,        -- sobe a cada recontagem com trabalho: chave de revalidacao do cache do app
  refreshed_at  timestamptz,
  last_error    text,
  last_error_at timestamptz
);
insert into public.catalog_stats_meta (id) values (true) on conflict do nothing;

create table if not exists app_private.catalog_stats_dirty (   -- nos/materias a recontar (privada)
  kind text not null check (kind in ('node', 'subject')),
  key  text not null,
  txid bigint not null default txid_current(),   -- um no ja sujo (apos falha) volta a disparar o gatilho adiado em outra transacao
  primary key (kind, key, txid)
);

alter table public.catalog_node_question_stats    enable row level security;
alter table public.catalog_subject_question_stats enable row level security;
alter table public.catalog_stats_meta             enable row level security;
revoke all on public.catalog_node_question_stats, public.catalog_subject_question_stats, public.catalog_stats_meta
  from public, anon, authenticated;
grant select on public.catalog_node_question_stats, public.catalog_subject_question_stats, public.catalog_stats_meta
  to anon, authenticated;

-- mesma porta das questoes: so le contagem quem pode ler conteudo
drop policy if exists catalog_node_stats_read on public.catalog_node_question_stats;
create policy catalog_node_stats_read on public.catalog_node_question_stats
  for select to anon, authenticated using ((select public.content_access_ok()));
drop policy if exists catalog_subject_stats_read on public.catalog_subject_question_stats;
create policy catalog_subject_stats_read on public.catalog_subject_question_stats
  for select to anon, authenticated using ((select public.content_access_ok()));
drop policy if exists catalog_stats_meta_read on public.catalog_stats_meta;
create policy catalog_stats_meta_read on public.catalog_stats_meta for select to anon, authenticated using (true);

-- 2. Recontagem -------------------------------------------------------------------------------------------------------------
-- A UNICA definicao de "o que conta": usada para recalcular E para verificar.
create or replace function app_private.catalog_stats_expected(p_nodes uuid[] default null)
returns table (node_id uuid, category text, difficulty text, five_options boolean, expires_on date, question_count integer)
language sql stable security definer set search_path = pg_catalog, public
as $$
  select q.catalog_node_id, c.category, coalesce(q.difficulty, ''), cardinality(q.options) > 4,
         coalesce(p.expires_at, 'infinity'::date), count(*)::integer
  from public.questions q
  left join public.question_provenance p on p.question_id = q.id
  cross join lateral (
    select 'all'::text as category
    union all select qc.category from public.question_categories qc where qc.question_id = q.id
    union all select v.x from (values ('enem'), ('vestibular')) v(x)
              where not exists (select 1 from public.question_categories qc where qc.question_id = q.id)
  ) c
  where (p_nodes is null or q.catalog_node_id = any(p_nodes))
    and coalesce(p.review_state, '') not in ('em_revisao', 'aposentada')
    and not exists (select 1 from public.question_quality_flags f where f.question_id = q.id and f.estado = 'quarentena')
  group by 1, 2, 3, 4, 5;
$$;

create or replace function app_private.catalog_stats_rebuild_nodes(p_nodes uuid[])
returns void language sql security definer set search_path = pg_catalog, public
as $$
  delete from public.catalog_node_question_stats where node_id = any(p_nodes);
  insert into public.catalog_node_question_stats (node_id, category, difficulty, five_options, expires_on, question_count)
  select node_id, category, difficulty, five_options, expires_on, question_count
  from app_private.catalog_stats_expected(p_nodes);
$$;

create or replace function app_private.catalog_stats_rebuild_subjects(p_subjects text[])
returns void language sql security definer set search_path = pg_catalog, public
as $$
  delete from public.catalog_subject_question_stats where subject = any(p_subjects);
  insert into public.catalog_subject_question_stats (subject, category, five_options, expires_on, question_count)
  select n.subject, s.category, s.five_options, s.expires_on, sum(s.question_count)::integer
  from public.catalog_node_question_stats s join public.catalog_nodes n on n.id = s.node_id
  where n.subject = any(p_subjects)
  group by 1, 2, 3, 4;
$$;

-- Recontagem do que esta marcado. Um lock serializa commits concorrentes. Nunca propaga erro (ver cabecalho).
create or replace function app_private.catalog_stats_refresh_dirty()
returns void language plpgsql security definer set search_path = pg_catalog, public
as $$
declare
  v_nodes uuid[];
  v_subjects text[];
  v_all_subjects text[];
begin
  perform pg_advisory_xact_lock(727001);
  with taken as (delete from app_private.catalog_stats_dirty returning kind, key)
  select coalesce(array_agg(case when kind = 'node' then key::uuid end) filter (where kind = 'node'), '{}'),
         coalesce(array_agg(key) filter (where kind = 'subject'), '{}')
    into v_nodes, v_subjects
  from taken;
  if cardinality(v_nodes) = 0 and cardinality(v_subjects) = 0 then return; end if;
  begin
    perform app_private.catalog_stats_rebuild_nodes(v_nodes);
    select coalesce(array_agg(distinct s), '{}') into v_all_subjects from (
      select n.subject from public.catalog_nodes n where n.id = any(v_nodes)
      union select unnest(v_subjects)) u(s);
    perform app_private.catalog_stats_rebuild_subjects(v_all_subjects);
    update public.catalog_stats_meta set version = version + 1, refreshed_at = now(), last_error = null, last_error_at = null;
  exception when others then
    insert into app_private.catalog_stats_dirty (kind, key) select 'node', unnest(v_nodes)::text on conflict do nothing;
    insert into app_private.catalog_stats_dirty (kind, key) select 'subject', unnest(v_subjects) on conflict do nothing;
    update public.catalog_stats_meta set last_error = sqlerrm, last_error_at = now();
  end;
end;
$$;


-- 2b. Saude e autocorrecao ---------------------------------------------------------------------------------------------------
-- Deteccao: catalog_stats_health() (service_role) mostra versao, ultimo erro, nos pendentes e a idade do mais antigo.
-- Recuperacao SEM intervencao: (1) toda transacao que altera conteudo recontagem tambem os nos que ficaram pendentes por falha
-- anterior (a fila e consumida inteira); (2) catalog_stats_heal() reaplica a fila e, com p_full, recontagem os nos divergentes.
-- Agendar a heal (pg_cron ou rotina externa) e opcional e exige autorizacao: ver docs/perf/PRATICAR_ESCALA.md.
create or replace function app_private.catalog_stats_heal(p_full boolean default false)
returns integer language plpgsql security definer set search_path = pg_catalog, public
as $$
declare
  v_bad uuid[];
  v_pending integer;
begin
  perform pg_advisory_xact_lock(727001);
  select count(*) into v_pending from app_private.catalog_stats_dirty;
  if p_full then
    select coalesce(array_agg(distinct d.node_id), '{}') into v_bad from (
      select coalesce(l.node_id, s.node_id) node_id
      from app_private.catalog_stats_expected(null) l
      full join public.catalog_node_question_stats s
        on s.node_id = l.node_id and s.category = l.category and s.difficulty = l.difficulty
       and s.five_options = l.five_options and s.expires_on = l.expires_on
      where l.question_count is distinct from s.question_count) d;
    insert into app_private.catalog_stats_dirty (kind, key)
      select 'node', unnest(v_bad)::text on conflict do nothing;
    insert into app_private.catalog_stats_dirty (kind, key)
      select 'subject', subject from public.catalog_nodes where id = any(v_bad) group by subject on conflict do nothing;
    -- divergencia so no agregado por materia (os nos estao certos): marca as materias afetadas
    insert into app_private.catalog_stats_dirty (kind, key)
      select 'subject', coalesce(l.subject, s.subject)
      from (select cn.subject, x.category, x.five_options, x.expires_on, sum(x.question_count)::integer question_count
            from app_private.catalog_stats_expected(null) x join public.catalog_nodes cn on cn.id = x.node_id group by 1, 2, 3, 4) l
      full join public.catalog_subject_question_stats s
        on s.subject = l.subject and s.category = l.category and s.five_options = l.five_options and s.expires_on = l.expires_on
      where l.question_count is distinct from s.question_count
      group by 2 on conflict do nothing;
    v_pending := v_pending + cardinality(v_bad);
  end if;
  perform app_private.catalog_stats_refresh_dirty();
  return v_pending;
end;
$$;

create or replace function public.catalog_stats_heal(p_full boolean default false)
returns integer language sql security definer set search_path = pg_catalog, public
as $$ select app_private.catalog_stats_heal(p_full); $$;

create or replace function public.catalog_stats_health()
returns table (version bigint, refreshed_at timestamptz, last_error text, last_error_at timestamptz,
               dirty_nodes bigint, dirty_subjects bigint)
language sql stable security definer set search_path = pg_catalog, public
as $$
  select m.version, m.refreshed_at, m.last_error, m.last_error_at,
         (select count(*) from app_private.catalog_stats_dirty where kind = 'node'),
         (select count(*) from app_private.catalog_stats_dirty where kind = 'subject')
  from public.catalog_stats_meta m;
$$;
revoke all on function public.catalog_stats_heal(boolean), public.catalog_stats_health() from public, anon, authenticated;
grant execute on function public.catalog_stats_heal(boolean), public.catalog_stats_health() to service_role;

-- Gatilho adiado: roda no COMMIT, uma vez por transacao na pratica (os demais eventos encontram a fila vazia).
create or replace function app_private.catalog_stats_deferred()
returns trigger language plpgsql security definer set search_path = pg_catalog, public
as $$
begin
  -- A marca fica ate o fim da transacao (nao e desfeita aqui): se a recontagem falhar e devolver os nos a fila, os eventos
  -- adiados que isso enfileira nao disparam de novo (sem laco); a proxima transacao que mudar conteudo tenta outra vez.
  if current_setting('app.catalog_stats_busy', true) = '1' then return null; end if;
  perform set_config('app.catalog_stats_busy', '1', true);
  perform app_private.catalog_stats_refresh_dirty();
  return null;
end;
$$;

drop trigger if exists catalog_stats_dirty_refresh on app_private.catalog_stats_dirty;
create constraint trigger catalog_stats_dirty_refresh after insert on app_private.catalog_stats_dirty
  deferrable initially deferred for each row execute function app_private.catalog_stats_deferred();

-- Reconstrucao completa (manutencao / apos TRUNCATE). Nao exposta a clientes.
create or replace function app_private.catalog_stats_rebuild_all()
returns void language plpgsql security definer set search_path = pg_catalog, public
as $$
begin
  perform pg_advisory_xact_lock(727001);
  delete from app_private.catalog_stats_dirty;
  perform app_private.catalog_stats_rebuild_nodes(array(select id from public.catalog_nodes));
  perform app_private.catalog_stats_rebuild_subjects(array(select distinct subject from public.catalog_nodes));
  update public.catalog_stats_meta set version = version + 1, refreshed_at = now(), last_error = null, last_error_at = null;
end;
$$;

-- Verificacao de consistencia: linhas vazias = agregados identicos a contagem ao vivo. Somente service_role.
create or replace function public.catalog_stats_verify()
returns table (scope text, ref text, expected integer, stored integer)
language sql stable security definer set search_path = pg_catalog, public
as $$
  with live as (select * from app_private.catalog_stats_expected(null)),
  n as (
    select 'node'::text scope, coalesce(l.node_id, s.node_id)::text || '/' || coalesce(l.category, s.category) || '/' ||
           coalesce(l.difficulty, s.difficulty) || '/' || coalesce(l.five_options, s.five_options)::text || '/' ||
           coalesce(l.expires_on, s.expires_on)::text as ref, l.question_count as expected, s.question_count as stored
    from live l full join public.catalog_node_question_stats s
      on s.node_id = l.node_id and s.category = l.category and s.difficulty = l.difficulty
     and s.five_options = l.five_options and s.expires_on = l.expires_on
    where l.question_count is distinct from s.question_count
  ), sub as (
    select 'subject'::text, coalesce(l.subject, s.subject) || '/' || coalesce(l.category, s.category) || '/' ||
           coalesce(l.five_options, s.five_options)::text || '/' || coalesce(l.expires_on, s.expires_on)::text,
           l.question_count, s.question_count
    from (select cn.subject, x.category, x.five_options, x.expires_on, sum(x.question_count)::integer question_count
          from live x join public.catalog_nodes cn on cn.id = x.node_id group by 1, 2, 3, 4) l
    full join public.catalog_subject_question_stats s
      on s.subject = l.subject and s.category = l.category and s.five_options = l.five_options and s.expires_on = l.expires_on
    where l.question_count is distinct from s.question_count
  )
  select * from n union all select * from sub;
$$;
revoke all on function public.catalog_stats_verify() from public, anon, authenticated;
grant execute on function public.catalog_stats_verify() to service_role;

-- 3. Marcacao (triggers de comando com tabela de transicao: 1 por evento) ---------------------------------------------------
-- questions
create or replace function app_private.catalog_stats_q_ins() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select 'node', t::text from (select distinct catalog_node_id t from newtab) x on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_q_del() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select 'node', t::text from (select distinct catalog_node_id t from oldtab) x on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_q_upd() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key)
  select 'node', t::text from (
    select o.catalog_node_id t from oldtab o join newtab n on n.id = o.id
     where o.catalog_node_id is distinct from n.catalog_node_id or o.difficulty is distinct from n.difficulty
        or cardinality(o.options) is distinct from cardinality(n.options)
    union
    select n.catalog_node_id from oldtab o join newtab n on n.id = o.id
     where o.catalog_node_id is distinct from n.catalog_node_id or o.difficulty is distinct from n.difficulty
        or cardinality(o.options) is distinct from cardinality(n.options)
  ) x on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_q_ins on public.questions;
create trigger catalog_stats_q_ins after insert on public.questions referencing new table as newtab for each statement execute function app_private.catalog_stats_q_ins();
drop trigger if exists catalog_stats_q_del on public.questions;
create trigger catalog_stats_q_del after delete on public.questions referencing old table as oldtab for each statement execute function app_private.catalog_stats_q_del();
drop trigger if exists catalog_stats_q_upd on public.questions;
create trigger catalog_stats_q_upd after update on public.questions referencing old table as oldtab new table as newtab for each statement execute function app_private.catalog_stats_q_upd();

-- question_categories
create or replace function app_private.catalog_stats_qc_ins() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from newtab t join public.questions q on q.id = t.question_id on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_qc_del() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from oldtab t join public.questions q on q.id = t.question_id on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_qc_upd() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key)
  select distinct 'node', q.catalog_node_id::text from (select question_id from oldtab union select question_id from newtab) t
    join public.questions q on q.id = t.question_id on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_qc_ins on public.question_categories;
create trigger catalog_stats_qc_ins after insert on public.question_categories referencing new table as newtab for each statement execute function app_private.catalog_stats_qc_ins();
drop trigger if exists catalog_stats_qc_del on public.question_categories;
create trigger catalog_stats_qc_del after delete on public.question_categories referencing old table as oldtab for each statement execute function app_private.catalog_stats_qc_del();
drop trigger if exists catalog_stats_qc_upd on public.question_categories;
create trigger catalog_stats_qc_upd after update on public.question_categories referencing old table as oldtab new table as newtab for each statement execute function app_private.catalog_stats_qc_upd();

-- question_provenance (review_state e expires_at)
create or replace function app_private.catalog_stats_pv_ins() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from newtab t join public.questions q on q.id = t.question_id on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_pv_del() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from oldtab t join public.questions q on q.id = t.question_id on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_pv_upd() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key)
  select distinct 'node', q.catalog_node_id::text from oldtab o join newtab n on n.question_id = o.question_id
    join public.questions q on q.id = n.question_id
   where o.review_state is distinct from n.review_state or o.expires_at is distinct from n.expires_at on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_pv_ins on public.question_provenance;
create trigger catalog_stats_pv_ins after insert on public.question_provenance referencing new table as newtab for each statement execute function app_private.catalog_stats_pv_ins();
drop trigger if exists catalog_stats_pv_del on public.question_provenance;
create trigger catalog_stats_pv_del after delete on public.question_provenance referencing old table as oldtab for each statement execute function app_private.catalog_stats_pv_del();
drop trigger if exists catalog_stats_pv_upd on public.question_provenance;
create trigger catalog_stats_pv_upd after update on public.question_provenance referencing old table as oldtab new table as newtab for each statement execute function app_private.catalog_stats_pv_upd();

-- question_quality_flags (so 'quarentena' interessa)
create or replace function app_private.catalog_stats_fl_ins() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from newtab t join public.questions q on q.id = t.question_id
   where t.estado = 'quarentena' on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_fl_del() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'node', q.catalog_node_id::text from oldtab t join public.questions q on q.id = t.question_id
   where t.estado = 'quarentena' on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_fl_upd() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key)
  select distinct 'node', q.catalog_node_id::text from oldtab o join newtab n on n.id = o.id join public.questions q on q.id = n.question_id
   where (o.estado = 'quarentena') is distinct from (n.estado = 'quarentena') or o.question_id is distinct from n.question_id on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_fl_ins on public.question_quality_flags;
create trigger catalog_stats_fl_ins after insert on public.question_quality_flags referencing new table as newtab for each statement execute function app_private.catalog_stats_fl_ins();
drop trigger if exists catalog_stats_fl_del on public.question_quality_flags;
create trigger catalog_stats_fl_del after delete on public.question_quality_flags referencing old table as oldtab for each statement execute function app_private.catalog_stats_fl_del();
drop trigger if exists catalog_stats_fl_upd on public.question_quality_flags;
create trigger catalog_stats_fl_upd after update on public.question_quality_flags referencing old table as oldtab new table as newtab for each statement execute function app_private.catalog_stats_fl_upd();

-- catalog_nodes: mudar de materia move a contagem entre materias; remover apaga (cascade) as linhas do no
create or replace function app_private.catalog_stats_cn_upd() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key)
  select 'subject', s from (select o.subject s from oldtab o join newtab n on n.id = o.id where o.subject is distinct from n.subject
                            union select n.subject from oldtab o join newtab n on n.id = o.id where o.subject is distinct from n.subject) x
  on conflict do nothing;
  return null;
end $$;
create or replace function app_private.catalog_stats_cn_del() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select distinct 'subject', subject from oldtab on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_cn_upd on public.catalog_nodes;
create trigger catalog_stats_cn_upd after update on public.catalog_nodes referencing old table as oldtab new table as newtab for each statement execute function app_private.catalog_stats_cn_upd();
drop trigger if exists catalog_stats_cn_del on public.catalog_nodes;
create trigger catalog_stats_cn_del after delete on public.catalog_nodes referencing old table as oldtab for each statement execute function app_private.catalog_stats_cn_del();

-- TRUNCATE nao tem tabela de transicao: marca todos os nos (a recontagem no COMMIT zera/refaz).
create or replace function app_private.catalog_stats_trunc() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  insert into app_private.catalog_stats_dirty (kind, key) select 'node', id::text from public.catalog_nodes on conflict do nothing;
  return null;
end $$;
drop trigger if exists catalog_stats_trunc on public.questions;
create trigger catalog_stats_trunc after truncate on public.questions for each statement execute function app_private.catalog_stats_trunc();
drop trigger if exists catalog_stats_trunc on public.question_categories;
create trigger catalog_stats_trunc after truncate on public.question_categories for each statement execute function app_private.catalog_stats_trunc();
drop trigger if exists catalog_stats_trunc on public.question_provenance;
create trigger catalog_stats_trunc after truncate on public.question_provenance for each statement execute function app_private.catalog_stats_trunc();
drop trigger if exists catalog_stats_trunc on public.question_quality_flags;
create trigger catalog_stats_trunc after truncate on public.question_quality_flags for each statement execute function app_private.catalog_stats_trunc();

-- 3b. Nenhuma funcao de manutencao e executavel por clientes (o padrao do Postgres concede EXECUTE a PUBLIC).
-- Triggers nao precisam de EXECUTE no disparo; so o dono da migration as chama.
do $$
declare f record;
begin
  for f in select p.oid::regprocedure as sig from pg_proc p
           where p.pronamespace = 'app_private'::regnamespace and p.proname like 'catalog\_stats\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
  end loop;
end $$;

-- 4. Carga inicial ----------------------------------------------------------------------------------------------------------
select app_private.catalog_stats_rebuild_all();
