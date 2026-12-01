-- Testes LOCAIS da migration 20270102000100 (gate de IA para menores + denúncia de correção). Postgres descartável.
\set ON_ERROR_STOP on
set client_min_messages = notice;

create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text, p_code text, p_msg text) returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'FALHOU - % (não falhou)', p_msg;
exception when others then
  if sqlstate = 'P0001' and sqlerrm like 'FALHOU%' then raise; end if;
  if sqlstate <> p_code then raise exception 'FALHOU - % (veio % %)', p_msg, sqlstate, sqlerrm; end if;
  raise notice 'ok - %', p_msg;
end $$;
grant usage on schema public to authenticated;

insert into auth.users (id, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a1', 'adm@t.test', now()),
  ('00000000-0000-0000-0000-0000000000b1', 'aluno@t.test', now()),
  ('00000000-0000-0000-0000-0000000000c1', 'outro@t.test', now());
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000a1', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;

-- ---- gate ----------------------------------------------------------------------------------------------
\set B '''00000000-0000-0000-0000-0000000000b1'''
select t_ok(not essay_ai_allowed_for_user(:B) and essay_ai_gate(:B)->>'code' = 'age_required', 'sem nenhum dado: idade desconhecida NAO libera a IA (age_required)');
insert into user_birth (user_id, birth_date) values (:B, (current_date - interval '12 years')::date);
select t_ok(essay_ai_gate(:B)->>'code' = 'guardian_required', '12 anos sem responsavel => guardian_required');
insert into guardian_grants (user_id, scope, granted, text_version) values (:B, 'use', true, 'g1');
select t_ok(not essay_ai_allowed_for_user(:B), 'autorizacao de USO do app nao autoriza a IA (escopo separado)');
insert into guardian_grants (user_id, scope, granted, text_version) values (:B, 'ai', true, 'g1');
select t_ok(essay_ai_allowed_for_user(:B) and (essay_ai_gate(:B)->>'adult')::boolean = false, '12 anos com escopo ai => permitido, mas nao adulto (sem Gemini)');
insert into guardian_grants (user_id, scope, granted, text_version) values (:B, 'ai', false, 'g1');
select t_ok(not essay_ai_allowed_for_user(:B), 'responsavel revogou a IA => bloqueado');
update user_birth set birth_date = (current_date - interval '17 years')::date where user_id = :B;
select t_ok(not essay_ai_allowed_for_user(:B) and essay_ai_gate(:B)->>'code' = 'guardian_required', '16-17 anos SEM autorizacao => IA bloqueada (corte de IA = 18, nao 16)');
insert into guardian_grants (user_id, scope, granted, text_version) values (:B, 'ai', true, 'g1');
select t_ok(essay_ai_allowed_for_user(:B), '17 anos com autorizacao ai => permitido');
update age_policy set ai_guardian_below = 16;
select t_ok(essay_ai_allowed_for_user(:B), 'politica configuravel: corte 16 libera 17 anos');
update age_policy set ai_guardian_below = 18;
delete from guardian_grants where user_id = :B;
select t_ok(not essay_ai_allowed_for_user(:B), '17 anos, sem grant, corte volta a 18 => bloqueado');
update user_birth set birth_date = (current_date - interval '30 years')::date where user_id = :B;
select t_ok(essay_ai_allowed_for_user(:B) and (essay_ai_gate(:B)->>'adult')::boolean, 'adulto => permitido (e pode Gemini)');
delete from user_birth where user_id = :B;
insert into user_age_declarations (user_id, age_band) values (:B, '13_15');
select t_ok(essay_ai_gate(:B)->>'code' = 'age_required', 'sem data, faixa de menor => age_required');
update user_age_declarations set age_band = 'adult' where user_id = :B;
select t_ok(essay_ai_allowed_for_user(:B), 'faixa adulta declarada => permitido');
delete from user_age_declarations where user_id = :B;
update age_policy set unknown_blocked_since = '2020-01-01';
select t_ok(not essay_ai_allowed_for_user(:B), 'com politica de corte ativa continua bloqueado');
update age_policy set unknown_blocked_since = null;
select t_ok(not essay_ai_allowed_for_user(null), 'usuario nulo => bloqueado');
select t_ok(essay_ai_allowed_for_user('00000000-0000-0000-0000-0000000000a1') = false, 'conta sem idade (mesmo admin) => bloqueada ate informar');
set role authenticated;
select t_err($$select essay_ai_allowed_for_user('00000000-0000-0000-0000-0000000000a1')$$, '42501', 'cliente nao chama o gate');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok(get_my_essay_ai_status()->>'code' = 'age_required' and not (get_my_essay_ai_status() ? 'adult'), 'app consulta o proprio estado (sem campo adult)');
reset role;

-- ---- denúncia ------------------------------------------------------------------------------------------
insert into essay_themes (id, title, prompt) values ('00000000-0000-0000-0000-00000000d001', 'T', 'P');
insert into essay_submissions (id, user_id, theme_id, body, word_count, status)
values ('00000000-0000-0000-0000-00000000e001', '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000d001', 'texto', 1, 'evaluated');
insert into essay_evaluations (submission_id, user_id, total_score, c1_score, c2_score, c3_score, c4_score, c5_score, provider, model, prompt_version)
values ('00000000-0000-0000-0000-00000000e001', '00000000-0000-0000-0000-0000000000b1', 600, 120, 120, 120, 120, 120, 'groq', 'm', 'v');

set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
select t_err($$select report_essay_correction('00000000-0000-0000-0000-00000000e001', 'incorrect')$$, 'P0002', 'não-dono não denuncia');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select t_err($$select report_essay_correction('00000000-0000-0000-0000-00000000e001', 'xyz')$$, '22023', 'motivo inválido recusado');
select report_essay_correction('00000000-0000-0000-0000-00000000e001', 'offensive', repeat('x', 900)) as rid \gset
select t_ok(get_essay_correction_report_status('00000000-0000-0000-0000-00000000e001') = 'open', 'dono vê status open');
select t_err($$select report_essay_correction('00000000-0000-0000-0000-00000000e001', 'other')$$, 'P0041', '1 denúncia por avaliação');
select t_err($$select * from essay_correction_reports$$, '42501', 'sem acesso direto à tabela');
select t_err($$select * from admin_list_essay_correction_reports()$$, '42501', 'não-admin não lista');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok((select count(*) from admin_list_essay_correction_reports('open')) = 1, 'admin lista 1 aberta');
select t_ok((select length(details) from admin_list_essay_correction_reports() limit 1) = 500, 'texto livre truncado em 500');
select admin_update_essay_correction_report(:'rid'::uuid, 'resolved', 'ok, ajustado');
reset role;
select t_ok((select status = 'resolved' and reviewed_by is not null and reviewed_at is not null and resolution = 'ok, ajustado'
  from essay_correction_reports where id = :'rid'), 'admin resolve e registra revisor');
select t_ok(exists (select 1 from admin_audit_log where action = 'essay_report.update'), 'ação administrativa auditada');

-- antiabuso: 10 por dia
insert into essay_submissions (id, user_id, theme_id, body, word_count, status)
select gen_random_uuid(), '00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000d001', 't', 1, 'evaluated' from generate_series(1, 11);
insert into essay_evaluations (submission_id, user_id, total_score, c1_score, c2_score, c3_score, c4_score, c5_score, provider, model, prompt_version)
select id, user_id, 0, 0, 0, 0, 0, 0, 'groq', 'm', 'v' from essay_submissions where user_id = '00000000-0000-0000-0000-0000000000c1';
create table t_ids as select id, row_number() over () rn from essay_submissions where user_id = '00000000-0000-0000-0000-0000000000c1';
grant select on t_ids to authenticated;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
do $$ declare s uuid; n int := 0; begin
  for s in select id from t_ids where rn <= 10 loop
    perform report_essay_correction(s, 'other'); n := n + 1; end loop;
  raise notice 'ok - % denúncias aceitas', n;
end $$;
select t_err($$select report_essay_correction((select id from t_ids where rn = 11), 'other')$$, 'P0040', '11a denúncia no dia recusada');
reset role;
-- ---- admin: contrato do app (list/resolve com rótulos em português), detalhe, fechar, contagem ------------------------------
insert into essay_evaluations (submission_id, user_id, total_score, c1_score, c2_score, c3_score, c4_score, c5_score, provider, model, prompt_version, general_feedback)
select id, user_id, 400, 80, 80, 80, 80, 80, 'groq', 'm', 'v', 'feedback ia' from essay_submissions where id not in (select submission_id from essay_evaluations) limit 1;
create table t_rep as select r.id, r.status from essay_correction_reports r where r.status = 'open' order by r.id limit 3;
grant select on t_rep to authenticated;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select t_err($$select admin_resolve_essay_correction_report((select id from t_rep limit 1), 'tratada', 'x')$$, '42501', 'não-admin não resolve (wrapper)');
select t_err($$select admin_get_essay_correction_report((select id from t_rep limit 1))$$, '42501', 'não-admin não vê detalhe');
select t_err($$select admin_essay_correction_report_counts()$$, '42501', 'não-admin não vê contagem');
select t_err($$select admin_close_essay_correction_report((select id from t_rep limit 1), 'resolved', 'x')$$, '42501', 'não-admin não fecha');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok((select count(*) from admin_list_essay_correction_reports('aberta', 50)) >= 1, 'app lista com rótulo "aberta" e só 2 argumentos');
select admin_resolve_essay_correction_report((select id from t_rep order by id limit 1), 'em análise', 'olhando');
select t_ok((select count(*) from admin_list_essay_correction_reports('em análise', 50)) = 1, 'status "em análise" aplicado e filtrável');
select t_err($$select admin_resolve_essay_correction_report((select id from t_rep limit 1), 'inventado', null)$$, '22023', 'status inválido recusado');
select t_ok(admin_get_essay_correction_report((select id from t_rep order by id limit 1))->'evaluation'->>'provider' = 'groq'
  and not (admin_get_essay_correction_report((select id from t_rep order by id limit 1)) ? 'user_id'), 'detalhe sem user_id/texto da redação');
select admin_resolve_essay_correction_report((select id from t_rep order by id limit 1), 'descartada', 'sem erro');
select t_err($$select admin_resolve_essay_correction_report((select id from t_rep order by id limit 1), 'tratada', 'reabrir')$$, 'P0042', 'denúncia fechada não muda de desfecho');
select t_err($$select admin_close_essay_correction_report((select id from t_rep order by id desc limit 1), 'dismissed', '  ')$$, '22023', 'fechar exige parecer');
select t_ok((admin_essay_correction_report_counts()->>'dismissed')::int >= 1, 'contagens por status');
reset role;

select 'TESTES ESSAY IA MENORES PASSARAM';
