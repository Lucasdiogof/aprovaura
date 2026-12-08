-- Testes LOCAIS da migration 20270108000100 (mensuracao agregada de campanhas). Postgres descartavel (pgtest).
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_cnt(p_sql text) returns bigint language plpgsql as $$
declare n bigint; begin execute p_sql into n; return n; end $$;

grant usage on schema public to anon, authenticated, service_role;
insert into campaign_registry (campaign, label, daily_cap) values ('apv01', 'teste', 3), ('off01', 'inativa', 3);
update campaign_registry set active = false where campaign = 'off01';

-- privilegios: tabelas e relatorios fechados; so as 3 RPCs abertas
set role anon;
do $$ begin
  begin perform 1 from campaign_installs; raise exception 'FALHOU - anon leu campaign_installs';
  exception when insufficient_privilege then raise notice 'ok - anon nao le campaign_installs'; end;
  begin perform 1 from campaign_report; raise exception 'FALHOU - anon leu campaign_report';
  exception when insufficient_privilege then raise notice 'ok - anon nao le campaign_report'; end;
end $$;

select record_campaign_install('11111111-1111-1111-1111-111111111111', 'apv01', 'as01', 'cr01');
select record_campaign_install('11111111-1111-1111-1111-111111111111', 'apv01', 'as01', 'cr01'); -- idempotente
select record_campaign_install('22222222-2222-2222-2222-222222222222', 'apv01', 'as01', 'cr02');
select record_campaign_install('33333333-3333-3333-3333-333333333333', 'apv01', 'as02', 'cr01');
select record_campaign_install('44444444-4444-4444-4444-444444444444', 'apv01', 'as02', 'cr01'); -- acima do teto diario (3)
select record_campaign_install('55555555-5555-5555-5555-555555555555', 'inexistente', '', '');   -- campanha nao registrada
select record_campaign_install('66666666-6666-6666-6666-666666666666', 'off01', '', '');         -- campanha inativa
select record_campaign_install('77777777-7777-7777-7777-777777777777', 'APV01; drop', '', '');   -- formato invalido
select record_campaign_install('88888888-8888-8888-8888-888888888888', 'apv01', 'Rua Tal 123', 'x'); -- adset invalido
select record_campaign_install(null, 'apv01', '', '');

select record_campaign_event('11111111-1111-1111-1111-111111111111', 'signup');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'signup'); -- sem duplicar
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'first_question');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'ten_questions');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'first_session');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'd30');       -- evento de retencao nao e aceito do cliente
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'qualquer');
select record_campaign_event('99999999-9999-9999-9999-999999999999', 'signup');   -- token desconhecido: ignorado
select record_campaign_active('11111111-1111-1111-1111-111111111111');            -- dia 0: nada
select record_campaign_active('99999999-9999-9999-9999-999999999999');
reset role;

select t_ok(t_cnt('select count(*) from campaign_installs') = 3, '3 instalacoes (dedup, teto, nao registrada, inativa, invalidos fora)');
select t_ok(t_cnt('select count(*) from campaign_events') = 4, '4 eventos (signup uma vez, sem d30 nem invalido nem token desconhecido)');
select t_ok(t_cnt('select count(*) from campaign_events where event like ''d%''') = 0, 'retencao nao registrada no dia 0');

-- retencao exata em D1, D7, D30 e nao em outros dias
update campaign_installs set install_day = (now() at time zone 'America/Sao_Paulo')::date - 1 where token = '22222222-2222-2222-2222-222222222222';
update campaign_installs set install_day = (now() at time zone 'America/Sao_Paulo')::date - 7 where token = '33333333-3333-3333-3333-333333333333';
update campaign_installs set install_day = (now() at time zone 'America/Sao_Paulo')::date - 30 where token = '11111111-1111-1111-1111-111111111111';
set role anon;
select record_campaign_active('22222222-2222-2222-2222-222222222222');
select record_campaign_active('22222222-2222-2222-2222-222222222222');
select record_campaign_active('33333333-3333-3333-3333-333333333333');
select record_campaign_active('11111111-1111-1111-1111-111111111111');
reset role;
select t_ok(t_cnt('select count(*) from campaign_events where event = ''d1''') = 1, 'D1 uma vez');
select t_ok(t_cnt('select count(*) from campaign_events where event = ''d7''') = 1, 'D7 uma vez');
select t_ok(t_cnt('select count(*) from campaign_events where event = ''d30''') = 1, 'D30 uma vez');
update campaign_installs set install_day = (now() at time zone 'America/Sao_Paulo')::date - 3 where token = '22222222-2222-2222-2222-222222222222';
delete from campaign_events where token = '22222222-2222-2222-2222-222222222222';
set role anon; select record_campaign_active('22222222-2222-2222-2222-222222222222'); reset role;
select t_ok(t_cnt('select count(*) from campaign_events where token = ''22222222-2222-2222-2222-222222222222''') = 0, 'dia 3 nao conta retencao');

-- nenhuma coluna liga a instalacao a usuario
select t_ok(t_cnt('select count(*) from information_schema.columns where table_name in (''campaign_installs'',''campaign_events'') and column_name in (''user_id'',''email'',''id'')') = 0, 'sem user_id/e-mail nas tabelas de atribuicao');

-- relatorio e custos (service_role)
insert into campaign_metrics (campaign, creative, day, spend_brl, impressions, clicks) values
  ('apv01', 'cr01', current_date, 40.00, 1000, 50), ('apv01', 'cr02', current_date, 20.00, 500, 20);
select t_ok((select installs from campaign_costs where campaign = 'apv01') = 3, 'custos: instalacoes');
select t_ok((select cost_per_install from campaign_costs where campaign = 'apv01') = 20.00, 'custo por instalacao = 60/3');
select t_ok((select cost_per_signup from campaign_costs where campaign = 'apv01') = 60.00, 'custo por cadastro = 60/1');
select t_ok((select cost_per_active_student from campaign_costs where campaign = 'apv01') = 60.00, 'custo por estudante ativo = 60/1');
set role service_role; select t_ok(t_cnt('select count(*) from campaign_report') >= 1, 'service_role le o relatorio'); reset role;

-- retencao do token: instalacao com mais de 180 dias e removida (limpeza oportunista) e leva os eventos junto
insert into campaign_installs (token, campaign, adset, creative, install_day) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'apv01', 'as01', 'cr01', current_date - 200);
insert into campaign_events (token, event, day) values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'signup', current_date - 200);
set role anon;
select record_campaign_install('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'apv01', 'as01', 'cr01') from generate_series(1, 600);
reset role;
select t_ok(t_cnt('select count(*) from campaign_installs where token = ''aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa''') = 0, 'retencao: instalacao > 180 dias removida');
select t_ok(t_cnt('select count(*) from campaign_events where token = ''aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa''') = 0, 'retencao: eventos removidos junto');

-- painel do administrador: so admin; anonimo e usuario comum nao
insert into auth.users (id, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a1', 'adm@t.test', now()), ('00000000-0000-0000-0000-0000000000a2', 'user@t.test', now()) on conflict do nothing;
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000a1', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id, note) values ('00000000-0000-0000-0000-0000000000a1', 'teste') on conflict do nothing;
create or replace function t_as(p_uid uuid, p_sql text) returns text language plpgsql as $$
declare r text;
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  if p_uid is null then set local role anon; else set local role authenticated; end if;
  begin execute p_sql into r; reset role; return coalesce(r, 'ok');
  exception when others then reset role; return sqlstate; end;
end $$;
select t_ok(t_as(null, 'select admin_campaign_report()::text') = '42501', 'anonimo nao le o painel (sem privilegio)');
select t_ok(t_as('00000000-0000-0000-0000-0000000000a2', 'select admin_campaign_report()::text') = '42501', 'usuario comum nao le o painel');
select t_ok(t_as('00000000-0000-0000-0000-0000000000a2', 'select admin_save_campaign_metrics(''apv01'',''cr01'',current_date,1,1,1)::text') = '42501', 'usuario comum nao grava metricas');
select t_ok((t_as('00000000-0000-0000-0000-0000000000a1', 'select admin_campaign_report()::text'))::jsonb is not null, 'admin le o painel');
select t_ok(t_as('00000000-0000-0000-0000-0000000000a1', 'select admin_save_campaign_metrics(''apv01'',''cr01'',current_date,45.00,1100,55)::text') in ('', 'ok'), 'admin grava metricas (upsert)');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a1', false);
select t_ok((select (j->'creatives'->0->>'spend_brl')::numeric from (select admin_campaign_report() j) x) = 45.00, 'upsert atualizou o investimento do criativo');
select set_config('request.jwt.claim.sub', '', false);
select t_ok(t_as('00000000-0000-0000-0000-0000000000a1', 'select admin_save_campaign_metrics(''naoexiste'',''cr01'',current_date,1,1,1)::text') = 'P0013', 'campanha nao registrada e recusada');

do $$ begin
  if to_regprocedure('public.social_signup_pending(uuid)') is null then
    create function public.social_signup_pending(uuid) returns boolean language sql as 'select false';
  end if;
  if to_regprocedure('public._age_blocked(uuid)') is null then
    create function public._age_blocked(uuid) returns text language sql as 'select null::text';
  end if;
end $$;
-- gate comercial: com a cobranca ligada, o anonimo passa nas 3 RPCs e continua barrado no resto
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '1 day', legacy_grace_until = null;
create or replace function t_gate(p_path text) returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', '', true); perform set_config('request.path', p_path, true);
  set local role anon;
  begin perform public.app_pre_request(); reset role; return '';
  exception when others then reset role; return sqlstate; end;
end $$;
select t_ok(t_gate('/rpc/record_campaign_install') = '', 'gate: install passa para anonimo com cobranca ligada');
select t_ok(t_gate('/rpc/record_campaign_event') = '', 'gate: event passa');
select t_ok(t_gate('/rpc/record_campaign_active') = '', 'gate: active passa');
select t_ok(t_gate('/rpc/get_catalog_questions') <> '', 'gate: conteudo segue barrado para anonimo (esqueleto local nao tem colunas legacy; em producao e PT402)');
select t_ok(t_gate('/rpc/admin_campaign_report') = '', 'gate: admin_* segue passando (barra a propria RPC)');
-- marcos comerciais (20270108000400): anonimos, idempotentes, so com instalacao
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'paywall_view');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'paywall_view');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'subscribed');
select record_campaign_event('99999999-9999-9999-9999-999999999999', 'subscribed');
select record_campaign_event('11111111-1111-1111-1111-111111111111', 'refund_hack');
select t_ok(t_cnt($q$select count(*) from campaign_events where event = 'paywall_view'$q$) = 1, 'paywall_view idempotente');
select t_ok(t_cnt($q$select count(*) from campaign_events where event = 'subscribed'$q$) = 1, 'subscribed so com instalacao');
select t_ok(t_cnt($q$select count(*) from campaign_events where event not in ('signup','first_question','ten_questions','first_session','paywall_view','subscribed','d1','d7','d30')$q$) = 0, 'evento desconhecido ignorado');
select t_ok(t_cnt($q$select coalesce(sum(subscribers),0) from campaign_report$q$) = 1, 'campaign_report conta assinantes');
update commercial_config set enforcement_enabled = false;
do $$ begin raise notice 'PASSARAM'; end $$;
