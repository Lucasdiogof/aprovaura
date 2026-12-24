-- Testes LOCAIS da migration 20270116000100 (professor acompanha todo aluno vinculado). Banco descartável com todas as
-- migrations; tudo é desfeito no final.
\set ON_ERROR_STOP on
set client_min_messages = notice;
begin;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text, p_code text, p_msg text) returns void language plpgsql as $$
begin
  execute p_sql; raise exception 'FALHOU - % (não falhou)', p_msg;
exception when others then
  if sqlstate = 'P0001' and sqlerrm like 'FALHOU%' then raise; end if;
  if sqlstate <> p_code then raise exception 'FALHOU - % (veio % %)', p_msg, sqlstate, sqlerrm; end if;
  raise notice 'ok - %', p_msg;
end $$;
grant usage on schema public to authenticated;

insert into auth.users (id, email, email_confirmed_at) values
 ('00000000-0000-0000-0000-0000000000a1','adm@t.test',now()),('00000000-0000-0000-0000-0000000000b1','profa@t.test',now()),
 ('00000000-0000-0000-0000-0000000000b2','profb@t.test',now()),('00000000-0000-0000-0000-0000000000c1','adulto@t.test',now()),
 ('00000000-0000-0000-0000-0000000000c2','menor@t.test',now()),('00000000-0000-0000-0000-0000000000c3','desconhecido@t.test',now()),
 ('00000000-0000-0000-0000-0000000000c4','revoga@t.test',now()),('00000000-0000-0000-0000-0000000000c5','solto@t.test',now());
insert into email_verifications (user_id, verified_at, method)
 select id, now(), 'otp' from auth.users on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;
insert into profiles (id, name, username) values
 ('00000000-0000-0000-0000-0000000000c1','Ana Adulta','ana.adulta'),('00000000-0000-0000-0000-0000000000c2','Beto Menor','beto.menor'),
 ('00000000-0000-0000-0000-0000000000c3','Caio Desconhecido','caio.desc'),('00000000-0000-0000-0000-0000000000c4','Duda Revoga','duda.revoga'),
 ('00000000-0000-0000-0000-0000000000c5','Eva Solta','eva.solta') on conflict (id) do update set name = excluded.name, username = excluded.username;

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_promote_partner('00000000-0000-0000-0000-0000000000b1'::uuid, 'Prof A', 'PROFA', 5000, '{"method":"pix","pix_key":"529.982.247-25"}'::jsonb) as pa \gset
select admin_promote_partner('00000000-0000-0000-0000-0000000000b2'::uuid, 'Prof B', 'PROFB', 5000, '{"method":"pix","pix_key":"11.222.333/0001-81"}'::jsonb) as pb \gset
reset role;
insert into partner_links (student_id, partner_id, source) values
 ('00000000-0000-0000-0000-0000000000c1', :'pa', 'signup'),('00000000-0000-0000-0000-0000000000c2', :'pa', 'signup'),
 ('00000000-0000-0000-0000-0000000000c3', :'pa', 'signup'),('00000000-0000-0000-0000-0000000000c4', :'pa', 'self_late');
insert into entitlements (user_id, source, state, plan, starts_at, ends_at)
 values ('00000000-0000-0000-0000-0000000000c1','web','active','monthly', now() - interval '1 day', now() + interval '30 days');

-- Menor com data de nascimento, sem consentimento, sem responsável; c4 desligou a chave no passado.
insert into user_birth (user_id, birth_date) values ('00000000-0000-0000-0000-0000000000c2', current_date - interval '14 years');
insert into study_sharing_consents (user_id, granted, consent_version) values ('00000000-0000-0000-0000-0000000000c4', false, 'v1');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select partner_list_students(p_limit => 50) as l \gset
select partner_student_detail('00000000-0000-0000-0000-0000000000c2') as d \gset
select t_err($$select partner_student_detail('00000000-0000-0000-0000-0000000000c5')$$, '42501', 'aluno sem vínculo continua fechado');
select t_err($$select _student_shares('00000000-0000-0000-0000-0000000000c1')$$, '42501', 'função interna continua fechada');
reset role;
select t_ok((select count(*) = 4 and bool_and((r->>'shared')::boolean and r->>'name' <> '') from jsonb_array_elements(:'l'::jsonb->'rows') r), 'todos os 4 vinculados aparecem com nome e estudo');
select t_ok(:'d'::jsonb->'student'->>'name' = 'Beto Menor' and :'d'::jsonb->'stats'->>'answered' is not null, 'detalhe do menor sem autorização tem estatísticas');
select t_ok(position('@t.test' in :'l' || :'d') = 0, 'e-mail nunca vai ao professor');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
set role authenticated;
select t_err($$select partner_student_detail('00000000-0000-0000-0000-0000000000c1')$$, '42501', 'outro professor não vê o aluno');
reset role;

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select t_err($$select partner_student_detail('00000000-0000-0000-0000-0000000000c1')$$, '42501', 'aluno não abre o portal do professor');
select t_err($$select get_my_sharing_authorization()$$, '42501', 'cartão some das versões antigas do app');
select t_err($$select set_study_sharing(false, 'v1')$$, '42501', 'chave antiga não grava mais');
reset role;
select t_ok((select count(*) from study_sharing_consents where user_id = '00000000-0000-0000-0000-0000000000c4') = 1, 'histórico de consentimentos preservado');
rollback;
\echo TODOS PASSARAM
