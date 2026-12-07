-- Testes LOCAIS (Postgres descartavel) de 20261230000101/102: gate de conteudo independente do cabecalho x-aura-client.
-- Rode apos run_migrations.py:  docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1 < test_legacy_gate.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
-- o esqueleto local nao tem os default privileges do Supabase: replica o grant de producao nas tabelas de conteudo
grant select on questions, question_translations, question_categories, catalog_nodes to anon, authenticated;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_gate(p_uid uuid, p_path text) returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true); perform set_config('request.path', p_path, true);
  if p_uid is null then set local role anon; else set local role authenticated; end if;
  begin perform public.app_pre_request(); reset role; return '';
  exception when others then reset role; return sqlstate; end;
end $$;
-- linhas visiveis ao papel (RLS e grants valem); -1 se o acesso for negado por privilegio
create or replace function t_rows(p_uid uuid, p_rel text) returns bigint language plpgsql as $$
declare n bigint;
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  if p_uid is null then set local role anon; else set local role authenticated; end if;
  begin execute format('select count(*) from %s', p_rel) into n; reset role; return n;
  exception when others then reset role; return -1; end;
end $$;

insert into auth.users (id, email, email_confirmed_at, created_at) values
  ('00000000-0000-0000-0000-0000000000c1', 'old@t.test', now() - interval '60 days', now() - interval '60 days'),
  ('00000000-0000-0000-0000-0000000000c2', 'paid@t.test', now(), now()),
  ('00000000-0000-0000-0000-0000000000c3', 'free@t.test', now(), now());
insert into profiles (id, name, username) values
  ('00000000-0000-0000-0000-0000000000c1', 'Antigo', 'antigo_c1'), ('00000000-0000-0000-0000-0000000000c2', 'Pago', 'pago_c2'),
  ('00000000-0000-0000-0000-0000000000c3', 'Livre', 'livre_c3') on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values ('00000000-0000-0000-0000-00000000c001', 'matematica', null, 'Algebra');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-00000000c001', 'q1', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000d3', '00000000-0000-0000-0000-00000000c001', 'q2', '{a,b,c,d}', 0, 'facil');
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '1 day', legacy_grace_until = null;
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000c2', 'apple', 'sandbox:c2', 'active', 'annual', now(), now() + interval '30 days', true);
insert into payment_test_users (user_id) values ('00000000-0000-0000-0000-0000000000c2') on conflict do nothing;

\set A '''00000000-0000-0000-0000-0000000000c2'''
\set F '''00000000-0000-0000-0000-0000000000c3'''
\set O '''00000000-0000-0000-0000-0000000000c1'''

-- 1. Gate REST: sem cabecalho nao contorna ------------------------------------------------------------------------------
select set_config('request.headers', '{"user-agent":"curl"}', false);
select t_ok(t_gate(:F, '/questions') = 'PT402', 'sem acesso + sem cabecalho: /questions = 402');
select t_ok(t_gate(:F, '/rpc/get_catalog_questions') = 'PT402', 'sem acesso + sem cabecalho: RPC de conteudo = 402');
select t_ok(t_gate(null, '/questions') = 'PT402', 'anonimo sem cabecalho: 402 (anonimo nunca isento)');
select t_ok(t_gate(:O, '/questions') = 'PT402', 'conta antiga sem janela, sem cabecalho: 402 (omitir cabecalho nao da acesso)');
select t_ok(t_gate(:A, '/questions') = '', 'assinante sem cabecalho: passa (acesso real)');
select set_config('request.headers', '{"x-aura-client":"1"}', false);
select t_ok(t_gate(:F, '/questions') = 'PT402', 'sem acesso + cabecalho: 402');
select t_ok(t_gate(:A, '/questions') = '', 'assinante + cabecalho: passa');
select t_ok(t_gate(:F, '/rpc/get_legal_status') = '' and t_gate(:F, '/rpc/get_my_access') = '' and t_gate(:F, '/rpc/get_purchase_config') = ''
        and t_gate(:F, '/rpc/get_my_subscription') = '' and t_gate(:F, '/profiles') = '' and t_gate(:F, '/rpc/get_public_app_config') = '',
        'essenciais (conta, legal, compra/restauracao) liberados sem acesso');
-- janela de transicao
select set_config('request.headers', '{"user-agent":"curl"}', false);
update commercial_config set legacy_grace_until = now() + interval '3 days';
select t_ok(t_gate(:O, '/questions') = '', 'janela aberta: conta antiga passa (transicao)');
select t_ok(t_gate(:F, '/questions') = 'PT402', 'janela aberta: conta NOVA sem acesso segue 402 mesmo sem cabecalho');
select t_ok(t_gate(null, '/questions') = 'PT402', 'janela aberta: anonimo segue 402');
update commercial_config set legacy_grace_until = null;

-- 2. Camada de dados independe do hook ---------------------------------------------------------------------------------
select t_ok(t_rows(:A, 'questions') = 2, 'RLS: assinante le as 2 questoes');
select t_ok(t_rows(:F, 'questions') = 0, 'RLS: sem acesso le 0 questoes (sem passar pelo hook)');
select t_ok(t_rows(null, 'questions') = -1, 'RLS: anonimo sem privilegio na tabela de questoes');
select t_ok(not exists (select 1 from pg_policies where schemaname = 'public' and cmd = 'SELECT' and qual = 'true'
  and tablename in ('questions','question_translations','question_categories','dossiers','dossier_translations','dossier_questions',
                    'dossier_question_translations','essay_themes','essay_theme_translations')), 'nenhuma policy SELECT true nas tabelas de conteudo premium');
select t_ok(t_rows(:F, 'servable_questions') = 0, 'view servable_questions: sem acesso = 0 linhas');
select t_ok(t_rows(null, 'servable_questions') = -1, 'view servable_questions: anonimo sem privilegio');
select t_ok(t_rows(:A, 'servable_questions') = 2, 'view servable_questions: assinante le');
select t_ok(t_rows(:F, 'catalog_nodes') = 1, 'arvore de topicos segue publica (sem conteudo premium)');
select t_ok((select count(*) from servable_questions) = 2, 'postgres/service: leitura direta intacta');
-- rollback operacional de 1 comando e flag desligada
update commercial_config set emergency_disable = true;
select t_ok(t_rows(:F, 'questions') = 2 and t_gate(:F, '/questions') = '', 'emergency_disable abre RLS e hook de imediato');
update commercial_config set emergency_disable = false, enforcement_enabled = false;
select t_ok(t_rows(:F, 'questions') = 2, 'modelo desligado: tudo aberto como antes');
update commercial_config set enforcement_enabled = true;


-- 2b. Matriz de entitlements legitimos x versoes de cliente (1.2.0 = sem x-aura-client; 1.3.0 = com) e cabecalho falsificado -----------
insert into auth.users (id, email, email_confirmed_at, created_at) values
  ('00000000-0000-0000-0000-0000000000c4', 'trial@t.test', now(), now()),
  ('00000000-0000-0000-0000-0000000000c5', 'adm@t.test', now(), now()),
  ('00000000-0000-0000-0000-0000000000c6', 'cort@t.test', now(), now());
insert into profiles (id, name, username) values ('00000000-0000-0000-0000-0000000000c4', 'Trial', 'trial_c4'),
  ('00000000-0000-0000-0000-0000000000c5', 'Adm', 'adm_c5'), ('00000000-0000-0000-0000-0000000000c6', 'Cort', 'cort_c6') on conflict do nothing;
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000c4', now(), 'otp'), ('00000000-0000-0000-0000-0000000000c5', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000c5');
insert into entitlements (user_id, source, state, plan, starts_at, ends_at) values
  ('00000000-0000-0000-0000-0000000000c6', 'courtesy', 'active', 'monthly', now(), now() + interval '10 days');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c4'; set role authenticated;
select get_my_access(); reset role;  -- cria o trial de 72h do usuario novo
\set T '''00000000-0000-0000-0000-0000000000c4'''
\set M '''00000000-0000-0000-0000-0000000000c5'''
\set C '''00000000-0000-0000-0000-0000000000c6'''
select t_ok(exists (select 1 from entitlements where user_id = :T::uuid and source = 'trial'), 'usuario novo recebeu trial');
do $$ declare h text; u text; r text; begin
  foreach h in array array['{"user-agent":"dart"}', '{"x-aura-client":"1.3.0"}', '{"x-aura-client":"falso"}', '{"x-aura-client":""}'] loop
    perform set_config('request.headers', h, false);
    foreach u in array array['00000000-0000-0000-0000-0000000000c4','00000000-0000-0000-0000-0000000000c5','00000000-0000-0000-0000-0000000000c6','00000000-0000-0000-0000-0000000000c2'] loop
      r := t_gate(u::uuid, '/rpc/get_catalog_questions');
      perform t_ok(r = '', 'acesso legitimo (trial/admin/cortesia/Apple) passa com cabecalho '||h||' usuario '||right(u,2));
    end loop;
    perform t_ok(t_gate('00000000-0000-0000-0000-0000000000c3'::uuid, '/rpc/get_catalog_questions') = 'PT402', 'sem entitlement NUNCA passa, cabecalho '||h);
    perform t_ok(t_gate(null, '/rpc/get_catalog_questions') = 'PT402', 'anonimo NUNCA passa, cabecalho '||h);
  end loop;
end $$;
select set_config('request.headers', '{"user-agent":"dart"}', false);
update entitlements set state = 'expired' where user_id = :T::uuid and source = 'trial';
select t_ok(t_gate(:T, '/rpc/get_catalog_questions') = 'PT402', 'trial vencido: app 1.2.0 (sem cabecalho) NAO passa');
-- politica 'block' + janela aberta: transicao segue valendo por conta (nao encerra), e omitir cabecalho nao vira atalho
update commercial_config set legacy_client_policy = 'block', legacy_grace_until = now() + interval '3 days';
select t_ok(t_gate(:O, '/questions') = '' and t_gate(:F, '/questions') = 'PT402' and t_gate(null, '/questions') = 'PT402', 'block + janela: conta antiga segue na carencia; nova e anonimo bloqueados');
update commercial_config set legacy_grace_until = now() - interval '1 second';
select t_ok(t_gate(:O, '/questions') = 'PT402', 'janela encerrada: conta antiga sem entitlement = 402');
update commercial_config set legacy_client_policy = 'allow', legacy_grace_until = null;
-- erro estruturado para app antigo/novo
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000c3', false); select set_config('request.path', '/rpc/get_catalog_questions', false);
set role authenticated;
do $$ begin perform public.app_pre_request(); exception when sqlstate 'PT402' then
  perform t_ok(sqlerrm = 'premium_required', 'PT402 message = premium_required');
  declare d json; begin get stacked diagnostics d = pg_exception_detail;
    perform t_ok((d::json)->>'code' = 'premium_required' and (d::json)->'update_url'->>'android' like 'https://play.google.com/%', 'PT402 traz details estruturado (codigo + URL de atualizacao)'); end;
end $$;
reset role;
-- RPCs/views que devolvem conteudo premium: sem acesso nao enxergam nada, mesmo chamadas direto no banco (sem hook)
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c3'; set role authenticated;
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000c001')) = 0, 'RPC get_catalog_questions sem acesso: 0 linhas (RLS, sem hook)');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c2'; set role authenticated;
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000c001')) = 2, 'RPC get_catalog_questions assinante: 2 linhas');
reset role;

-- 3. Telemetria ---------------------------------------------------------------------------------------------------------
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000c1', false);
select set_config('request.headers', '{"user-agent":"curl"}', false);
set role authenticated; select touch_activity('android'); reset role;
select t_ok((select last_headerless_at is not null and last_header_at is null from user_activity where user_id = :O::uuid), 'telemetria: sem cabecalho marca last_headerless_at');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000c2', false);
select set_config('request.headers', '{"x-aura-client":"1"}', false);
set role authenticated; select touch_activity('ios'); reset role;
select t_ok((select last_header_at is not null and last_headerless_at is null from user_activity where user_id = :A::uuid), 'telemetria: com cabecalho marca last_header_at');

\echo TODOS OS TESTES PASSARAM
