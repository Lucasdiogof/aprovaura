-- Testes LOCAIS da migration 20261211000300 (cadastro social pendente/concluído). Roda DEPOIS de test_social_login.sql
-- (reaproveita seus helpers t_*). Postgres descartável; nunca remoto.
\set ON_ERROR_STOP on
set client_min_messages = notice;

create or replace function t_pending_user(p_sub text, p_email text) returns uuid language plpgsql as $$
declare u uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, email_confirmed_at, raw_app_meta_data) values (u, p_email, now(), '{"provider":"google"}');
  insert into auth.identities (provider_id, user_id, provider, identity_data)
  values (p_sub, u, 'google', jsonb_build_object('email', p_email, 'email_verified', true, 'sub', p_sub));
  insert into profiles (id, name) values (u, '') on conflict (id) do nothing;
  return u;
end $$;

create or replace function t_as(p_user uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true); end $$;

do $$ declare u uuid; r jsonb; ok boolean;
begin
  update legal_documents set is_current = false;
  insert into legal_documents (kind, version, url, is_current) values ('privacy', 'v1', 'https://x/p', true), ('terms', 'v1', 'https://x/t', true) on conflict do nothing;
  update commercial_config set launch_marker = now() - interval '2 days', trial_hours = 72;

  -- 1. conta social nova nasce pendente e SEM teste, mesmo autenticada com prova do provedor
  u := t_pending_user('gs-new-1', 'snovo1@example.com');
  perform t_assert(social_signup_pending(u), '1a conta social nova nasce pendente');
  perform t_assert(not t_has_trial(u), '1b pendente não ganha teste');
  perform t_as(u);
  r := get_social_signup();
  perform t_assert(r->>'pending' = 'true' and r->'missing' ?& array['name','username','legal'], '1c faltam nome, usuário e aceite');

  -- 2. servidor recusa concluir sem cada exigência
  begin perform complete_social_signup('', 'u1', '{"privacy":"v1","terms":"v1"}'); ok := false; exception when sqlstate 'P0060' then ok := true; end;
  perform t_assert(ok, '2a sem nome recusa');
  begin perform complete_social_signup('Ana', '', '{"privacy":"v1","terms":"v1"}'); ok := false; exception when sqlstate 'P0061' then ok := true; end;
  perform t_assert(ok, '2b sem usuário recusa');
  begin perform complete_social_signup('Ana', 'ana1', '{"privacy":"v1"}'); ok := false; exception when sqlstate 'P0062' then ok := true; end;
  perform t_assert(ok, '2d sem aceitar todos os termos recusa');
  begin perform complete_social_signup('Ana', 'ana1', '{"privacy":"v0","terms":"v0"}'); ok := false; exception when sqlstate 'P0062' then ok := true; end;
  perform t_assert(ok, '2e aceite de versão antiga não vale');
  perform t_assert(social_signup_pending(u) and not exists (select 1 from legal_acceptances where user_id = u), '2f recusa não deixa rastro');

  -- 3. conclusão válida: grava tudo, libera, concede o teste
  perform complete_social_signup('Ana', 'ana1', '{"privacy":"v1","terms":"v1"}');
  perform t_assert(not social_signup_pending(u), '3a concluído');
  perform t_assert((select name from profiles where id = u) = 'Ana' and (select username from profiles where id = u) = 'ana1', '3b perfil gravado');
  perform t_assert(not exists (select 1 from user_age_declarations where user_id = u), '3c não cria declaração de idade (mesma regra do cadastro por e-mail)');
  perform t_assert((select count(*) from legal_acceptances where user_id = u) = 2, '3d aceite dos 2 documentos');
  perform t_assert(t_has_trial(u), '3e teste concedido só ao concluir');
  perform t_assert(get_social_signup()->>'pending' = 'false', '3f get_social_signup não pendente');
  perform complete_social_signup('Outro', 'outro', '{}');
  perform t_assert((select name from profiles where id = u) = 'Ana', '3g segunda chamada não altera');

  -- 4. usuário duplicado: transação inteira volta e a conta segue pendente
  u := t_pending_user('gs-new-2', 'snovo2@example.com');
  perform t_as(u);
  begin perform complete_social_signup('Bia', 'ana1', '{"privacy":"v1","terms":"v1"}'); ok := false; exception when unique_violation then ok := true; end;
  perform t_assert(ok and social_signup_pending(u) and not exists (select 1 from legal_acceptances where user_id = u), '4 usuário duplicado recusa e segue pendente');

  -- 5. código de professor inválido nunca bloqueia
  perform complete_social_signup('Bia', 'bia2', '{"privacy":"v1","terms":"v1"}', null, 'CODIGO-INEXISTENTE');
  perform t_assert(not social_signup_pending(u), '5 código inválido não bloqueia a conclusão');

  -- 6. contas que não são sociais-novas não ficam pendentes
  u := t_email_user('smail@example.com');
  perform t_assert(not social_signup_pending(u), '6a e-mail/senha nunca pendente');
  u := t_email_user('slnk@example.com');
  insert into email_verifications (user_id, verified_at, method) values (u, now(), 'otp');
  perform t_link(u, 'google', 'gs-lnk', 'slnk@example.com');
  perform t_assert(not social_signup_pending(u), '6b vincular a conta existente não cria pendência');
end $$;

-- 7. portão do servidor: pendente só alcança o cadastro
do $$ declare u uuid; ok boolean;
begin
  execute 'grant usage on schema public to authenticated';
  u := t_pending_user('gs-gate', 'sgate@example.com');
  perform t_as(u);
  perform set_config('role', 'authenticated', true);
  perform set_config('request.path', '/rpc/get_social_signup', true);
  perform public.app_pre_request();
  perform set_config('request.path', '/profiles', true);
  perform public.app_pre_request();
  perform set_config('request.path', '/user_question_progress', true);
  begin perform public.app_pre_request(); ok := false; exception when sqlstate 'PT403' then ok := true; end;
  perform t_assert(ok, '7a conteúdo bloqueado para cadastro pendente (PT403 signup_incomplete)');
  perform set_config('request.path', '/rpc/admin_list_users', true);
  begin perform public.app_pre_request(); ok := false; exception when sqlstate 'PT403' then ok := true; end;
  perform t_assert(ok, '7b admin também bloqueado enquanto pendente');
  perform set_config('role', 'postgres', true);
end $$;
-- 8. perfil ainda inexistente na conclusão: grava mesmo assim (regressão do 1º teste real)
do $$ declare u uuid;
begin
  u := t_pending_user('gs-noprof', 'snoprof@example.com');
  delete from profiles where id = u;
  perform t_as(u);
  perform complete_social_signup('Sem Perfil', 'sem.perfil', '{"privacy":"v1","terms":"v1"}');
  perform t_assert((select name || '/' || username from profiles where id = u) = 'Sem Perfil/sem.perfil', '8 conclusão sem linha de perfil prévia grava nome e usuário');
end $$;
select 'TESTES DO CADASTRO SOCIAL PASSARAM' as resultado;
