-- Vínculo comercial com o professor ≠ compartilhamento de desempenho educacional (LGPD, ECA Digital).
-- Substitui a regra "sempre compartilha" (20261208). Regras:
--  * comissão e indicadores comerciais agregados NÃO dependem de compartilhamento (nada aqui os toca);
--  * dados individuais (nome, usuário, data de criação da conta, estatísticas de estudo) só aparecem ao professor se
--    o aluno tiver ELEGIBILIDADE VERIFICADA (registro em study_sharing_eligibility, criado só por revisão do administrador
--    ou, no futuro, por método verificável; a autodeclaração de idade NÃO basta; idade desconhecida = não elegível) E tiver AUTORIZADO
--    (último registro de study_sharing_consents = concedido). Padrão: desligado. Revogar não desfaz o vínculo.
--  * sem autorização o professor vê só um rótulo pseudônimo + situação comercial (assinante/teste/expirado) por vínculo;
--    nunca e-mail, credenciais ou dados de pagamento (nenhuma função do portal os devolve).
-- Histórico preservado: study_sharing_consents e user_age_declarations não são alterados.
-- Rollback: supabase/rollbacks/20261213000100_study_sharing_eligibility.down.sql

create table if not exists study_sharing_eligibility (
  user_id uuid primary key references auth.users (id) on delete cascade,
  status text not null check (status in ('verified', 'revoked')),
  method text not null check (method in ('admin_review', 'platform_age_signal', 'guardian_consent')),
  verified_at timestamptz not null default now(),
  verified_by uuid,
  note text
);
select app_lock_tables(array['study_sharing_eligibility']);

create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from study_sharing_consents
                   where user_id = p_student order by id desc limit 1), false)
     and coalesce((select status = 'verified' from study_sharing_eligibility where user_id = p_student), false)
     and coalesce((select age_band = 'adult' or e.method = 'guardian_consent'
                     from user_age_declarations a, study_sharing_eligibility e
                    where a.user_id = p_student and e.user_id = p_student), true);
$$;

-- Só quem tem elegibilidade verificada consegue autorizar; revogar é sempre permitido.
create or replace function set_study_sharing(
  p_granted boolean, p_version text, p_declared_minor boolean default false,
  p_guardian_consent boolean default false
) returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  if p_granted and exists (select 1 from user_age_declarations a join study_sharing_eligibility e on e.user_id = a.user_id
      where a.user_id = auth.uid() and a.age_band <> 'adult' and e.method <> 'guardian_consent') then
    raise exception 'sharing not available for a declared minor' using errcode = 'P0051';
  end if;
  -- Os parâmetros de menor/responsável vindos do cliente NÃO valem: a elegibilidade é a registrada no servidor.
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40),
          coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false), false);
end $$;

-- A interface precisa saber se o recurso está disponível (sem expor mais nada).
create or replace function get_study_sharing() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('granted', c.granted, 'version', c.consent_version,
      'declared_minor', c.declared_minor, 'guardian_consent', c.guardian_consent, 'recorded_at', c.recorded_at,
      'eligible', coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false))
    from study_sharing_consents c where c.user_id = auth.uid() order by c.id desc limit 1),
    jsonb_build_object('granted', false,
      'eligible', coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false)))
  where auth.uid() is not null;
$$;

-- Administração: estabelece ou retira a elegibilidade, sempre com auditoria (suporte/jurídico definem o critério).
create or replace function admin_set_sharing_eligibility(p_user uuid, p_status text, p_method text, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_before jsonb;
begin
  perform require_admin();
  if p_status not in ('verified', 'revoked') then raise exception 'invalid status' using errcode = 'P0060'; end if;
  select to_jsonb(e) into v_before from study_sharing_eligibility e where user_id = p_user;
  insert into study_sharing_eligibility (user_id, status, method, verified_by, note)
  values (p_user, p_status, p_method, auth.uid(), left(p_note, 500))
  on conflict (user_id) do update set status = excluded.status, method = excluded.method,
    verified_at = now(), verified_by = excluded.verified_by, note = excluded.note;
  perform audit_event('study_sharing_eligibility', 'user', p_user::text, v_before,
    jsonb_build_object('status', p_status, 'method', p_method), p_note);
  if p_status <> 'verified' and coalesce((select granted from study_sharing_consents
       where user_id = p_user order by id desc limit 1), false) then
    insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
    values (p_user, false, 'eligibility-revoked', false, false, 'age_declaration');
  end if;
end $$;

-- Rótulo pseudônimo estável por (aluno, professor); não revela o id da conta.
create or replace function _student_label(p_student uuid, p_partner uuid) returns text
language sql immutable set search_path = public, pg_temp as $$
  select 'Aluno ' || upper(substr(md5(p_student::text || ':' || p_partner::text), 1, 6));
$$;

-- A declaração de faixa NÃO concede elegibilidade. Quem se declarou menor não volta a "adulto" sozinho; exige análise do suporte.
create or replace function set_my_age_band(p_band text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_old text;
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_band not in ('under_13', '13_15', '16_17', 'adult') then
    raise exception 'invalid age band' using errcode = 'P0053';
  end if;
  select age_band into v_old from user_age_declarations where user_id = auth.uid();
  if v_old is not null and v_old <> 'adult' and p_band = 'adult' then
    raise exception 'age declaration change requires review' using errcode = 'P0054';
  end if;
  insert into user_age_declarations (user_id, age_band) values (auth.uid(), p_band)
  on conflict (user_id) do update set age_band = excluded.age_band, declared_at = now();
  if p_band <> 'adult' and coalesce((select granted from study_sharing_consents
       where user_id = auth.uid() order by id desc limit 1), false) then
    insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
    values (auth.uid(), false, 'auto-minor', true, false, 'age_declaration');
  end if;
end $$;

create or replace function partner_list_students(
  p_search text default null, p_filter text default null, p_sort text default 'linked',
  p_dir text default 'desc', p_limit integer default 25, p_offset integer default 0
) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  v_pid uuid := _active_partner_id(); v_pg integer[] := _page(p_limit, p_offset);
  v_dir text := case when lower(p_dir) = 'asc' then 'asc' else 'desc' end; v_order text; v_where text := 'true';
  v_res jsonb;
begin
  if p_filter is not null and p_filter not in
     ('subscribers', 'trial', 'expired', 'courtesy', 'recent', 'inactive') then
    raise exception 'invalid filter' using errcode = 'P0060';
  end if;
  v_order := case p_sort when 'name' then 'lower(b.name)' when 'created' then 'b.created_at'
    when 'answered' then 'b.answered' when 'activity' then 'b.last_activity' else 'b.linked_at' end;
  if p_search is not null and btrim(p_search) <> '' then
    v_where := v_where || ' and (lower(b.name) like ''%'' || $1 || ''%'' escape ''\'' or lower(coalesce(b.username, '''')) like ''%'' || $1 || ''%'' escape ''\'')';
  end if;
  v_where := v_where || case p_filter
    when 'subscribers' then ' and b.cstate = ''subscriber'''
    when 'trial' then ' and b.cstate = ''trial'''
    when 'expired' then ' and b.cstate in (''sub_expired'', ''trial_expired'')'
    when 'courtesy' then ' and b.cstate = ''courtesy'''
    when 'recent' then ' and b.shared and b.last_activity >= now() - interval ''14 days'''
    when 'inactive' then ' and b.shared and (b.last_activity is null or b.last_activity < now() - interval ''14 days'')'
    else '' end;
  execute format($q$
    with b as (
      select l.student_id id, _student_label(l.student_id, l.partner_id) as label,
             case when sh.shared then coalesce(pr.name, '') end as name,
             case when sh.shared then pr.username end as username,
             case when sh.shared then au.created_at end as created_at, l.linked_at,
             c.c->>'state' as cstate, c.c->>'plan' as plan, sh.shared,
             case when sh.shared then _student_last_activity(l.student_id) end as last_activity,
             case when sh.shared then (select count(*) from user_question_progress where user_id = l.student_id) end as answered,
             case when sh.shared then (select round(avg(is_correct::int)::numeric, 4)
                    from user_question_progress where user_id = l.student_id) end as accuracy
      from partner_links l
      join auth.users au on au.id = l.student_id
      left join profiles pr on pr.id = l.student_id
      cross join lateral (select _student_commercial(l.student_id) c) c
      cross join lateral (select _student_shares(l.student_id) shared) sh
      where l.partner_id = $2
    ), f as (
      select b.*, count(*) over () total from b where %s order by %s %s nulls last, b.id limit $3 offset $4
    )
    select jsonb_build_object('total', coalesce(max(f.total), 0), 'rows', coalesce(jsonb_agg(jsonb_build_object(
      'id', f.id, 'label', f.label, 'name', f.name, 'username', f.username, 'created_at', f.created_at, 'linked_at', f.linked_at,
      'state', f.cstate, 'plan', f.plan, 'shared', f.shared, 'last_activity', f.last_activity,
      'answered', f.answered, 'accuracy', f.accuracy) order by %s %s nulls last, f.id), '[]'::jsonb))
    from f
  $q$, v_where, v_order, v_dir, replace(v_order, 'b.', 'f.'), v_dir)
  into v_res
  using case when p_search is null then null else _like_escape(p_search) end, v_pid, v_pg[1], v_pg[2];
  return v_res;
end $$;

create or replace function partner_student_detail(p_student uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pid uuid := _active_partner_id(); l partner_links%rowtype; v_shared boolean; v_xp integer;
begin
  select * into l from partner_links where student_id = p_student and partner_id = v_pid;
  if not found then raise exception 'forbidden' using errcode = '42501'; end if;
  v_shared := _student_shares(p_student);
  select coalesce(total_xp, 0) into v_xp from user_xp where user_id = p_student;
  v_xp := coalesce(v_xp, 0);
  return jsonb_build_object(
    'student', jsonb_build_object(
      'id', p_student, 'label', _student_label(p_student, v_pid),
      'name', case when v_shared then (select name from profiles where id = p_student) end,
      'created_at', case when v_shared then (select created_at from auth.users where id = p_student) end,
      'linked_at', l.linked_at, 'commercial', _student_commercial(p_student), 'shared', v_shared),
    'stats', case when not v_shared then null else jsonb_build_object(
      'last_activity', _student_last_activity(p_student),
      'answered', (select count(*) from user_question_progress where user_id = p_student),
      'correct', (select count(*) from user_question_progress where user_id = p_student and is_correct),
      'answered_today', (select count(*) from user_question_progress where user_id = p_student
          and (updated_at at time zone 'America/Sao_Paulo')::date = (now() at time zone 'America/Sao_Paulo')::date),
      'by_subject', coalesce((select jsonb_agg(jsonb_build_object('subject', t.subject, 'answered', t.n,
          'correct', t.c) order by t.n desc) from (
          select cn.subject, count(*) n, count(*) filter (where p.is_correct) c
          from user_question_progress p join questions q on q.id = p.question_id
          join catalog_nodes cn on cn.id = q.catalog_node_id
          where p.user_id = p_student group by cn.subject) t), '[]'::jsonb),
      'aura', v_xp, 'level', (v_xp / 100) + 1,
      'streak', (select jsonb_build_object('current', current_streak, 'longest', longest_streak)
                 from user_streaks where user_id = p_student),
      'mock_exams_finished', (select count(*) from mock_exams where user_id = p_student and status = 'finished'),
      'essays_evaluated', (select count(*) from essay_evaluations where user_id = p_student),
      'series', coalesce((select jsonb_agg(jsonb_build_object('date', g.d, 'answered', coalesce(a.n, 0),
          'correct', coalesce(a.c, 0)) order by g.d)
          from generate_series(current_date - 29, current_date, interval '1 day') gs(d)
          cross join lateral (select gs.d::date d) g
          left join (select (updated_at at time zone 'America/Sao_Paulo')::date d, count(*) n,
                            count(*) filter (where is_correct) c
                     from user_question_progress where user_id = p_student
                       and updated_at >= now() - interval '31 days' group by 1) a on a.d = g.d), '[]'::jsonb)) end);
end $$;

select app_grant_functions(array['_student_label'], array[]::text[]);
select app_grant_functions(array['get_study_sharing', 'set_study_sharing', 'admin_set_sharing_eligibility'], array['authenticated']);
select app_grant_functions(array['set_my_age_band'], array['authenticated']);
notify pgrst, 'reload schema';
