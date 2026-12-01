-- Testes LOCAIS (Postgres descartavel) dos caminhos de aceite legal: RPC com/sem idioma (apps antigos),
-- cadastro por e-mail (metadata), cadastro social, reaceite idempotente e gate sem laco/sem bloqueio de conta.
-- Rode apos run_migrations.py:  docker exec -i <container> psql -U postgres -v ON_ERROR_STOP=1 < test_legal_acceptance.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_as(p_user uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p_user::text, true); perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, true); end $$;
create or replace function t_gate(p_uid uuid, p_path text) returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', p_uid::text, true); perform set_config('request.path', p_path, true);
  set local role authenticated;
  begin perform public.app_pre_request(); reset role; return '';
  exception when others then reset role; return sqlstate; end;
end $$;
create or replace function t_user(p_email text, p_meta jsonb default '{}') returns uuid language plpgsql as $$
declare u uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, email_confirmed_at, created_at, raw_user_meta_data) values (u, p_email, now(), now(), p_meta);
  insert into profiles (id, name, username) values (u, 'T', 'u_' || substr(md5(u::text), 1, 10)) on conflict (id) do nothing;
  return u;
end $$;

do $$ declare a uuid; b uuid; c uuid; r jsonb; ok boolean;
begin
  -- versão-base (como em produção) e publicação coordenada da nova versão exigindo reaceite
  delete from legal_acceptances; delete from legal_documents;
  insert into legal_documents (kind, version, url, is_current, requires_reaccept) values ('privacy', '2026-09-28', 'https://x/p0', true, false);
  update commercial_config set enforcement_enabled = true, email_verification_required = false, launch_marker = now() - interval '2 days', legacy_grace_until = null;
  a := t_user('a@t.test');
  perform t_as(a);
  perform t_ok(not exists (select 1 from jsonb_array_elements(get_legal_status()) e where e->>'requires_reaccept' = 'true'), '1a base sem reaceite exigido');

  perform publish_legal_version('privacy', '2026-12-01', 'https://x/p', '{"pt":"https://x/p","en":"https://x/p","es":"https://x/p"}', now() - interval '1 minute', true, '{}');
  perform publish_legal_version('terms', '2026-12-01', 'https://x/t', '{"pt":"https://x/t"}', now() - interval '1 minute', true, '{}');
  r := get_legal_status();
  perform t_ok((select count(*) from jsonb_array_elements(r) e where e->>'accepted' = 'false' and e->>'requires_reaccept' = 'true') = 2, '2a nova versão exige aceite dos 2 documentos');

  -- gate: conta SEM aceite nunca é barrada pelo servidor por causa do aceite (sem laço / sem perda de acesso)
  perform t_ok(t_gate(a, '/rpc/get_legal_status') = '' and t_gate(a, '/rpc/record_legal_acceptance') = '', '3a ler e aceitar sempre liberados');
  perform t_ok(t_gate(a, '/rpc/get_my_access') = '' and t_gate(a, '/rpc/get_public_app_config') = '', '3b status de acesso liberado');
  perform t_ok(t_gate(a, '/rpc/get_my_legal_history') = '', '3c histórico liberado');

  -- 4. RPC de app antigo (sem p_language) e de app novo (com p_language)
  perform record_legal_acceptance(p_kind => 'terms', p_version => '2026-12-01', p_platform => 'android');
  perform t_ok((select language is null and platform = 'android' from legal_acceptances where user_id = a and kind = 'terms'), '4a app antigo: aceita sem idioma');
  perform record_legal_acceptance(p_kind => 'privacy', p_version => '2026-12-01', p_platform => 'web', p_language => 'es');
  perform t_ok((select language = 'es' from legal_acceptances where user_id = a and kind = 'privacy'), '4b app novo: grava idioma');
  perform t_ok((select count(*) from jsonb_array_elements(get_legal_status()) e where e->>'accepted' = 'true') = 2, '4c após aceitar nada fica pendente (sem laço)');

  -- 5. reaceite idempotente (repetir/duplo clique): sem erro, sem duplicar, idioma original preservado
  perform record_legal_acceptance(p_kind => 'privacy', p_version => '2026-12-01', p_platform => 'web', p_language => 'en');
  perform t_ok((select count(*) from legal_acceptances where user_id = a) = 2 and (select language from legal_acceptances where user_id = a and kind = 'privacy') = 'es', '5a idempotente');

  -- 6. idioma inválido vira nulo; versão antiga/inexistente é recusada com P0050 (não grava nada)
  b := t_user('b@t.test'); perform t_as(b);
  perform record_legal_acceptance('terms', '2026-12-01', 'ios', 'xx');
  perform t_ok((select language is null from legal_acceptances where user_id = b), '6a idioma inválido vira nulo');
  begin perform record_legal_acceptance('privacy', '2026-09-28', 'ios', 'pt'); ok := false; exception when sqlstate 'P0050' then ok := true; end;
  perform t_ok(ok and (select count(*) from legal_acceptances where user_id = b) = 1, '6b versão antiga recusada');

  -- 7. cadastro por e-mail: metadata legal_accept + lang
  c := t_user('c@t.test', '{"lang":"en","legal_accept":{"privacy":"2026-12-01","terms":"2026-12-01"}}');
  perform _apply_signup_legal(c);
  perform t_ok((select count(*) from legal_acceptances where user_id = c and source = 'signup' and language = 'en') = 2, '7a e-mail grava versão vigente + idioma');
  c := t_user('d@t.test', '{"lang":"zz","legal_accept":{"privacy":"2026-12-01","terms":"2026-09-01"}}');
  perform _apply_signup_legal(c);
  perform t_ok((select count(*) from legal_acceptances where user_id = c) = 1 and (select language is null from legal_acceptances where user_id = c), '7b versão antiga ignorada; idioma inválido nulo');
  c := t_user('e@t.test', '{}'); perform _apply_signup_legal(c);
  perform t_ok(not exists (select 1 from legal_acceptances where user_id = c), '7c sem metadata nada é gravado (cai na tela de aceite)');
end $$;

-- 8. cadastro social (pendente) com e sem p_language
do $$ declare u uuid; v uuid;
begin
  u := gen_random_uuid(); v := gen_random_uuid();
  insert into auth.users (id, email, email_confirmed_at, raw_app_meta_data) values (u, 'g1@t.test', now(), '{"provider":"google"}'), (v, 'g2@t.test', now(), '{"provider":"google"}');
  insert into auth.identities (provider_id, user_id, provider, identity_data) values
    ('s-g1', u, 'google', '{"email":"g1@t.test","email_verified":true,"sub":"s-g1"}'), ('s-g2', v, 'google', '{"email":"g2@t.test","email_verified":true,"sub":"s-g2"}');
  perform t_ok(social_signup_pending(u) and social_signup_pending(v), '8a contas sociais nascem pendentes');
  perform t_as(u);
  perform complete_social_signup('Ana', 'ana_g1', '{"privacy":"2026-12-01","terms":"2026-12-01"}', null, null, 'es');
  perform t_ok((select count(*) from legal_acceptances where user_id = u and language = 'es' and source = 'signup') = 2, '8b social novo grava idioma');
  perform t_as(v);
  perform complete_social_signup('Bia', 'bia_g2', '{"privacy":"2026-12-01","terms":"2026-12-01"}');   -- chamada de app antigo (5 args)
  perform t_ok((select count(*) from legal_acceptances where user_id = v and language is null) = 2, '8c social app antigo (sem idioma) continua válido');
end $$;

-- 9. permissões: as RPCs de aceite só para usuário autenticado
do $$ begin
  perform t_ok(has_function_privilege('authenticated', 'record_legal_acceptance(text,text,text,text)', 'execute')
    and not has_function_privilege('anon', 'record_legal_acceptance(text,text,text,text)', 'execute'), '9a record_legal_acceptance: authenticated sim, anon não');
  perform t_ok(has_function_privilege('authenticated', 'complete_social_signup(text,text,jsonb,uuid,text,text)', 'execute')
    and not has_function_privilege('anon', 'complete_social_signup(text,text,jsonb,uuid,text,text)', 'execute'), '9b complete_social_signup: authenticated sim, anon não');
  raise notice 'TESTES DE ACEITE LEGAL PASSARAM';
end $$;
