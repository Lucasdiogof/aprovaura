-- Proteção contra abuso da rota pública do responsável e do pedido do menor (grátis, no SQL). Postgres descartável.
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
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
create or replace function u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-0000-0000-0000000002' || lpad(n::text, 2, '0'))::uuid $$;
insert into auth.users (id, email, email_confirmed_at) select u(n), 'k' || n || '@t.test', now() from generate_series(1, 12) n;
insert into profiles (id, name, username) select u(n), 'Kid ' || n, 'kid' || n from generate_series(1, 12) n on conflict do nothing;
insert into user_birth (user_id, birth_date) select u(n), current_date - interval '10 years' from generate_series(1, 12) n;
\set IPA '''aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'''
\set IPB '''bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'''

-- 1. Entrada validada --------------------------------------------------------------------------------------------------------
select t_err($$select guardian_create_request(u(1), 'a b@x.test', false)$$, 'P0073', '1a e-mail com espaço recusado');
select t_err($$select guardian_create_request(u(1), repeat('a', 250) || '@x.test', false)$$, 'P0073', '1b e-mail longo demais recusado');
select t_err($$select guardian_create_request(u(1), 'sem-arroba', false)$$, 'P0073', '1c e-mail sem @ recusado');
select t_err($$select guardian_create_request(u(1), null, false)$$, 'P0073', '1d e-mail nulo recusado');
select guardian_create_request(u(1), 'Resp@T.test', true, 'não-é-hash') as tk \gset
select t_ok((select ip_hash is null from guardian_requests where user_id = u(1)), '1e ip_hash fora do formato é descartado (nada de dado livre)');
select t_ok(guardian_status(upper(:'tk'))->>'state' = 'invalid' and guardian_status('abc')->>'state' = 'invalid' and guardian_status(null)->>'state' = 'invalid',
  '1f token maiúsculo/curto/nulo = inválido sem consultar o banco');
select t_err(format($$select guardian_set_scope(%L, 'admin', true)$$, :'tk'), 'P0075', '1g escopo exige pedido já concedido (antes de decidir: inválido)');

-- 2. Uso único / replay / expiração ----------------------------------------------------------------------------------------------
select guardian_decide(:'tk', true, false, true, :IPA);
select t_ok((select ip_hash = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' from guardian_requests where user_id = u(1)), '2a IP (hash) registrado como evidência');
select t_err(format($$select guardian_decide(%L, true, false, true)$$, :'tk'), 'P0076', '2b replay do mesmo token recusado');
select t_err(format($$select guardian_set_scope(%L, 'bogus', true)$$, :'tk'), 'P0079', '2c escopo inválido recusado');
select t_ok((select count(*) from guardian_grants where user_id = u(1) and scope = 'use') = 1, '2d replay não duplicou grants');
select t_ok((select count(*) from admin_audit_log where action = 'guardian.request') = 1 and (select count(*) from admin_audit_log where action = 'guardian.decide') = 1,
  '2e pedido e decisão auditados');
select guardian_set_scope(:'tk', 'ai', true);
select t_ok((select count(*) from admin_audit_log where action = 'guardian.scope') = 1, '2f alteração de escopo auditada');
select t_ok(not exists (select 1 from admin_audit_log where action like 'guardian.%' and (coalesce(after_data::text, '') like '%@%' or coalesce(before_data::text, '') like '%@%')),
  '2g auditoria sem e-mail');

-- 3. Sem enumeração: token inexistente e substituído têm a MESMA resposta -------------------------------------------------------
select guardian_create_request(u(2), 'r2@t.test', false) as t2 \gset
update guardian_requests set created_at = now() - interval '1 hour' where user_id = u(2);
select guardian_create_request(u(2), 'r2b@t.test', false) as t2b \gset
select t_ok(guardian_status(:'t2') = guardian_status(repeat('0', 64)), '3a token substituído == token inexistente (mesmo corpo)');
select t_ok(guardian_public_check(:IPB, :'t2') = 'ok' and guardian_public_check(:IPB, repeat('0', 64)) = 'ok', '3b a verificação de abuso responde igual (ok) para token real e inexistente');
select t_err($$insert into guardian_requests (user_id, token_hash, email_hash, expires_at) values (u(2), repeat('1', 64), 'x', now() + interval '1 day')$$, '23505',
  '3c índice único: no máximo 1 pedido pendente por conta (backstop de concorrência)');

-- 4. Rate limit da rota pública ------------------------------------------------------------------------------------------------------
select t_ok((select count(*) from guardian_rate_events) > 0 and not exists (select 1 from guardian_rate_events where key_hash like '%@%'), '4a limitador guarda só chaves opacas');
do $$ declare i int; r text; begin
  for i in 1..10 loop perform guardian_public_check('cccccccccccccccccccccccccccccccc', repeat(to_hex(i), 64)); end loop;
  r := guardian_public_check('cccccccccccccccccccccccccccccccc', repeat('f', 64));
  if r <> 'limited' then raise exception 'FALHOU - 10 tokens inexistentes seguidos deveriam limitar o IP (veio %)', r; end if;
  raise notice 'ok - 4b varredura de tokens (10 inexistentes/15min por IP) => limited';
end $$;
select t_ok(guardian_public_check(:IPB, :'t2b') = 'ok', '4c outro IP não é afetado');
select t_ok(guardian_public_check('cccccccccccccccccccccccccccccccc', :'t2b') = 'limited', '4d IP limitado nem consegue usar token válido (até a janela passar)');
update guardian_rate_events set at = now() - interval '20 minutes' where kind = 'pub_miss' and key_hash = 'cccccccccccccccccccccccccccccccc';
select t_ok(guardian_public_check('cccccccccccccccccccccccccccccccc', :'t2b') = 'ok', '4e passada a janela, volta ao normal (bloqueio não é permanente)');
do $$ declare i int; n int := 0; r text; begin
  for i in 1..70 loop
    r := guardian_public_check('dddddddddddddddddddddddddddddddd', (select token from (select 'x' as token) q where false));
  end loop;
exception when others then null; end $$;
do $$ declare i int; ok int := 0; lim int := 0; r text; t text := repeat('9', 64); begin
  insert into guardian_requests (user_id, token_hash, email_hash, expires_at, status) values (u(3), encode(digest(t, 'sha256'), 'hex'), 'x', now() + interval '1 day', 'pending');
  for i in 1..65 loop
    r := guardian_public_check('eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee', t);
    if r = 'ok' then ok := ok + 1; else lim := lim + 1; end if;
  end loop;
  if ok <> 60 or lim <> 5 then raise exception 'FALHOU - limite por token: ok=% limited=%', ok, lim; end if;
  raise notice 'ok - 4f limite por token: 60 chamadas/10min, depois limited';
end $$;
select t_ok(_guardian_rate_hit('t', 'k1', 2, interval '1 minute') and _guardian_rate_hit('t', 'k1', 2, interval '1 minute') and not _guardian_rate_hit('t', 'k1', 2, interval '1 minute'),
  '4g _guardian_rate_hit respeita o teto e não registra o excedente');
select t_ok(_guardian_rate_hit('t', null, 1, interval '1 minute') and _guardian_rate_hit('t', null, 1, interval '1 minute'), '4h chave nula não limita (IP desconhecido não derruba ninguém)');

-- 5. Limites do pedido do menor (reenvio, conta, destino, IP) -------------------------------------------------------------------
select t_err($$select guardian_create_request(u(2), 'r2c@t.test', false)$$, 'P0074', '5a reenvio em menos de 5 min recusado');
update guardian_requests set created_at = now() - interval '10 minutes' where user_id = u(2);
select guardian_create_request(u(2), 'r2c@t.test', false);
select t_ok((select count(*) from guardian_requests where user_id = u(2) and status = 'pending') = 1, '5b reenvio supera o anterior (1 pendente só)');
do $$ declare n int; begin
  -- 5 contas diferentes para o MESMO destino: 5 passam (u(1) já usou 1 + u(4..7)), a 6ª é recusada
  for n in 4..8 loop perform guardian_create_request(u(n), 'mesmo@destino.test', false); end loop;
  begin perform guardian_create_request(u(9), 'mesmo@destino.test', false); raise exception 'FALHOU - 6º pedido ao mesmo destino passou';
  exception when sqlstate 'P0074' then raise notice 'ok - 5c limite por destino (5/24h)'; end;
end $$;
select t_err($$select guardian_create_request(u(1), 'mesmo@destino.test', false)$$, 'P0074', '5d destino saturado recusa também outras contas');
update guardian_requests set created_at = now() - interval '1 hour' where user_id = u(9);
do $$ declare i int; begin
  for i in 1..5 loop
    insert into guardian_requests (user_id, token_hash, email_hash, expires_at, status, created_at)
    values (u(10), encode(digest('hist' || i, 'sha256'), 'hex'), 'h' || i, now() + interval '1 day', 'expired', now() - interval '2 hours');
  end loop;
end $$;
select t_err($$select guardian_create_request(u(10), 'novo@destino2.test', false)$$, 'P0074', '5e limite de 5 pedidos por conta em 24h');
do $$ declare i int; begin
  for i in 1..20 loop perform _guardian_rate_hit('req_ip', 'ffffffffffffffffffffffffffffffff', 20, interval '24 hours'); end loop;
end $$;
select t_err($$select guardian_create_request(u(11), 'z@destino3.test', false, 'ffffffffffffffffffffffffffffffff')$$, 'P0074', '5f limite por IP (20/24h) no pedido');
select t_ok(guardian_create_request(u(11), 'z@destino3.test', false, 'f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0') is not null, '5g outro IP segue normal');
select t_ok(guardian_create_request(u(12), 'y@destino4.test', false) is not null, '5h sem IP (null) não é limitado por IP');

-- 6. Funções de serviço não são chamáveis pelo app -----------------------------------------------------------------------------
set role authenticated;
select t_err($$select guardian_public_check(null, 'x')$$, '42501', '6a guardian_public_check só service_role');
select t_err($$select _guardian_rate_hit('a', 'b', 1, interval '1 second')$$, '42501', '6b _guardian_rate_hit interna');
select t_err($$select count(*) from guardian_rate_events$$, '42501', '6c tabela do limitador fechada');
reset role;

-- 7. Escopo IA e política ----------------------------------------------------------------------------------------------------------
select t_ok((guardian_status(:'tk')->>'needs_ai')::boolean and (guardian_status(:'tk')->>'ai_granted')::boolean, '7a página vê needs_ai/ai_granted');
select guardian_set_scope(:'tk', 'ai', false);
select t_ok(not essay_ai_allowed_for_user(u(1)), '7b responsável revoga a IA => bloqueada');
update user_birth set birth_date = current_date - interval '19 years' where user_id = u(1);
select t_err(format($$select guardian_set_scope(%L, 'use', true)$$, :'tk'), 'P0072', '7c conceder escopo a quem já passou do limiar: recusado (revogar sempre vale)');
select guardian_set_scope(:'tk', 'share', false);
select 'TESTES ABUSO DO RESPONSAVEL PASSARAM';
