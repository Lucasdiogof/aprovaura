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
insert into campaign_spend (campaign, day, amount_brl) values ('apv01', current_date, 60.00);
select t_ok((select installs from campaign_costs where campaign = 'apv01') = 3, 'custos: instalacoes');
select t_ok((select cost_per_install from campaign_costs where campaign = 'apv01') = 20.00, 'custo por instalacao = 60/3');
select t_ok((select cost_per_signup from campaign_costs where campaign = 'apv01') = 60.00, 'custo por cadastro = 60/1');
select t_ok((select cost_per_active_student from campaign_costs where campaign = 'apv01') = 60.00, 'custo por estudante ativo = 60/1');
set role service_role; select t_ok(t_cnt('select count(*) from campaign_report') >= 1, 'service_role le o relatorio'); reset role;
do $$ begin raise notice 'PASSARAM'; end $$;
