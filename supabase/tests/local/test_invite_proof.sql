-- Teste da migration 20261231000300_invite_email_proof.sql (Postgres descartável; nunca remoto).
\set ON_ERROR_STOP on
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000e001', 'convite@t.test'),   -- convidado: confirma pelo link de recuperação
  ('00000000-0000-0000-0000-00000000e002', 'auto@t.test'),      -- autoconfirm: confirmado sem nenhum e-mail
  ('00000000-0000-0000-0000-00000000e003', 'codigo@t.test');    -- cadastro normal: código de confirmação
update auth.users set recovery_sent_at = now() where id = '00000000-0000-0000-0000-00000000e001';
update auth.users set confirmation_sent_at = now() where id = '00000000-0000-0000-0000-00000000e003';
update auth.users set email_confirmed_at = now() where email in ('convite@t.test', 'auto@t.test', 'codigo@t.test');
select t_ok(exists (select 1 from email_verifications where user_id = '00000000-0000-0000-0000-00000000e001' and method = 'otp'), 'convite confirmado pelo link de recuperação grava a prova');
select t_ok(exists (select 1 from email_verifications where user_id = '00000000-0000-0000-0000-00000000e003'), 'código de confirmação segue gravando a prova');
select t_ok(not exists (select 1 from email_verifications where user_id = '00000000-0000-0000-0000-00000000e002'), 'autoconfirm (nenhum e-mail enviado) continua SEM prova');
select 'PASSARAM os testes da prova de e-mail por convite' as resultado;
