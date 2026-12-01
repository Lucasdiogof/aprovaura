-- Teste da migration 20261231000600_portal_profile.sql (Postgres descartável; nunca remoto).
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
grant usage on schema public to authenticated, anon; -- o esqueleto local não concede; no Supabase real já existe
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000a1', 'adm@t.test', now()),
  ('00000000-0000-0000-0000-0000000000b1', 'prof@t.test', now()), ('00000000-0000-0000-0000-0000000000c1', 'outro@t.test', now());
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000a1', now(), 'otp'),
  ('00000000-0000-0000-0000-0000000000b1', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;
insert into partners (user_id, display_name, referral_code, commission_bps, created_by)
  values ('00000000-0000-0000-0000-0000000000b1', 'Prof Teste', 'PROFPERF', 1000, '00000000-0000-0000-0000-0000000000a1');
insert into profiles (id, name) values ('00000000-0000-0000-0000-0000000000c1', 'Outro Original') on conflict (id) do update set name = excluded.name;

-- anônimo não executa
set role anon;
select t_err($$select update_my_profile_name('X Y')$$, '42501', 'anon não executa a RPC');
reset role;

-- professor: altera o PRÓPRIO nome
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select t_ok(update_my_profile_name('  Prof Renomeado  ') = 'Prof Renomeado', 'professor altera o próprio nome (trim)');
select t_err($$select update_my_profile_name('A')$$, '22023', 'nome curto recusado');
select t_err($$select update_my_profile_name(repeat('x', 81))$$, '22023', 'nome longo recusado');
select t_err($$select update_my_profile_name(null)$$, '22023', 'nome nulo recusado');

-- sem escalonamento: nenhum acesso direto a papéis/parceria/comissão
select t_err($$update partners set commission_bps = 9999, status = 'active' where user_id = auth.uid()$$, '42501', 'professor não altera comissão/status da parceria');
select t_err($$insert into app_admins (user_id) values (auth.uid())$$, '42501', 'professor não se torna administrador');
select t_err($$select count(*) from app_admins$$, '42501', 'professor não lê app_admins');
select t_err($$update partners set user_id = '00000000-0000-0000-0000-0000000000c1'$$, '42501', 'professor não reatribui parceria');
reset role;

-- a RPC só mexe no nome do próprio usuário
select t_ok((select name from profiles where id = '00000000-0000-0000-0000-0000000000b1') = 'Prof Renomeado', 'nome gravado');
select t_ok((select name from profiles where id = '00000000-0000-0000-0000-0000000000c1') = 'Outro Original', 'perfil de outro usuário intacto');
select t_ok((select commission_bps from partners where user_id = '00000000-0000-0000-0000-0000000000b1') = 1000
  and (select status from partners where user_id = '00000000-0000-0000-0000-0000000000b1') = 'active'
  and (select display_name from partners where user_id = '00000000-0000-0000-0000-0000000000b1') = 'Prof Teste', 'parceria (comissão, status, nome de divulgação) intacta');
select t_ok(not is_admin('00000000-0000-0000-0000-0000000000b1'), 'professor continua sem ser administrador');

-- admin altera o próprio nome e continua admin
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select t_ok(update_my_profile_name('Admin Renomeado') = 'Admin Renomeado', 'admin altera o próprio nome (cria o perfil se não existir)');
reset role;
select t_ok(is_admin('00000000-0000-0000-0000-0000000000a1'), 'admin continua administrador');
select 'PASSARAM os testes do perfil do portal' as resultado;
