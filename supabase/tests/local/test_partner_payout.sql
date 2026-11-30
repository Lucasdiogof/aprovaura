-- Testes LOCAIS da migration 20261212000100_partner_payout_method.sql (Postgres descartável; nunca remoto).
-- Valores fictícios: CPF 52998224725 e CNPJ 11222333000181 são números de teste públicos.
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

grant usage on schema public to authenticated; -- o esqueleto local não concede; no Supabase real já existe
-- ator admin + professor/usuários
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000a1', 'adm@t.test', now()),
  ('00000000-0000-0000-0000-0000000000b1', 'prof@t.test', now()), ('00000000-0000-0000-0000-0000000000c1', 'aluno@t.test', now());
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000a1', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;

select t_ok((_pix_normalize('52998224725'))[1] = 'cpf', 'detecta CPF');
select t_ok((_pix_normalize('529.982.247-25'))[2] = '52998224725', 'CPF formatado normaliza');
select t_ok((_pix_normalize('11.222.333/0001-81'))[1] = 'cnpj', 'detecta CNPJ');
select t_ok((_pix_normalize('Prof@Exemplo.com'))[2] = 'prof@exemplo.com', 'e-mail em minúsculas');
select t_ok((_pix_normalize('(62) 99999-1234'))[2] = '+5562999991234', 'telefone com DDD vira +55');
select t_ok((_pix_normalize('123e4567-e89b-12d3-a456-426614174000'))[1] = 'random', 'aleatória');
select t_ok(_pix_normalize('01234567891') is null, 'CPF inválido que não é telefone é rejeitado');
select t_ok(_pix_normalize('lixo') is null, 'texto qualquer rejeitado');
select t_ok(_doc_valid('52998224725') and _doc_valid('11222333000181') and not _doc_valid('11111111111') and not _doc_valid('52998224724'), 'CPF/CNPJ: dígitos verificadores');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;

-- promoção só com Pix (sem tipo)
select admin_promote_partner('00000000-0000-0000-0000-0000000000b1'::uuid, 'Prof Teste', 'PROFTST', 5000,
  '{"method":"pix","pix_key":"529.982.247-25"}'::jsonb) as pid \gset
reset role;
select t_ok((select pix_key_type = 'cpf' and pix_key = '52998224725' and payout_method = 'pix' from partners where id = :'pid'), 'promote com Pix detecta tipo');

-- Edge Function antiga (6 argumentos, com tipo) continua funcionando durante o deploy coordenado
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000d1', 'old@t.test', now());
set role authenticated;
select admin_promote_partner('00000000-0000-0000-0000-0000000000d1'::uuid, 'Prof Antigo', 'OLDPROF1', 5000, 'email', 'Old@T.test') as oldpid \gset
reset role;
select t_ok((select pix_key_type = 'email' and pix_key = 'old@t.test' and payout_method = 'pix' from partners where id = :'oldpid'), 'assinatura antiga de admin_promote_partner segue compatível');

-- troca para conta bancária (titular = outra pessoa, CNPJ)
set role authenticated;
select admin_update_partner(:'pid', '{"payout":{"method":"bank","bank":"260 - Nubank","agency":"0001","account":"1234567","account_digit":"8","account_type":"checking","holder_name":"Maria Terceira","holder_doc":"11.222.333/0001-81"}}');
reset role;
select t_ok((select payout_method = 'bank' and pix_key is null and pix_key_type is null from partners where id = :'pid'), 'banco substitui Pix');
select t_ok((select holder_doc = '11222333000181' and holder_name = 'Maria Terceira' from partner_payout_accounts where partner_id = :'pid'), 'titular diferente gravado e documento normalizado');
select t_ok((select _payout_masked(:'pid') not like '%11222333%' and _payout_masked(:'pid') like '%260 - Nubank%'), 'máscara não mostra documento');

-- validação no servidor
set role authenticated;
select t_err($$select admin_update_partner('$$ || :'pid' || $$', '{"payout":{"method":"bank","bank":"X","agency":"1","account":"1","account_digit":"1","account_type":"checking","holder_name":"Fulano","holder_doc":"52998224725"}}')$$, 'P0055', 'banco curto demais');
select t_err($$select admin_update_partner('$$ || :'pid' || $$', '{"payout":{"method":"bank","bank":"Banco X","agency":"1","account":"1","account_digit":"1","account_type":"checking","holder_name":"Fulano","holder_doc":"52998224724"}}')$$, 'P0056', 'documento do titular inválido');
select t_err($$select admin_update_partner('$$ || :'pid' || $$', '{"payout":{"method":"bank","bank":"Banco X","agency":"1","account":"1","account_digit":"1","account_type":"outro","holder_name":"Fulano","holder_doc":"52998224725"}}')$$, 'P0055', 'tipo de conta inválido');
select t_err($$select admin_update_partner('$$ || :'pid' || $$', '{"payout":{"method":"pix","pix_key":"abc"}}')$$, 'P0054', 'Pix inválido');
select t_err($$select admin_update_partner('$$ || :'pid' || $$', '{"referral_code":"AB.CD"}')$$, 'P0057', 'código de indicação inválido tem erro próprio');
reset role;
select t_ok((select payout_method = 'bank' from partners where id = :'pid'), 'falhas não alteram o método');

-- legado: patch pix_key sem payout
set role authenticated;
select admin_update_partner(:'pid', '{"pix_key_type":"email","pix_key":"p@t.test"}');
reset role;
select t_ok((select payout_method = 'pix' and pix_key_type = 'email' from partners where id = :'pid') and not exists (select 1 from partner_payout_accounts where partner_id = :'pid'), 'patch legado vira Pix e apaga a conta');

-- volta ao banco para os testes de leitura/segurança
set role authenticated;
select admin_update_partner(:'pid', '{"payout":{"method":"bank","bank":"Banco Teste","agency":"1234-5","account":"98765","account_digit":"X","account_type":"savings","holder_name":"Titular Teste","holder_doc":"52998224725"}}');
reset role;

-- auditoria: nada de banco/documento em nenhum log
select t_ok((select count(*) = 0 from admin_audit_log where coalesce(before_data::text, '') || coalesce(after_data::text, '') || coalesce(note, '') ~ '(52998224725|11222333000181|98765|Titular Teste|Maria Terceira)'), 'auditoria sem banco nem documento');
select t_ok((select count(*) >= 2 from admin_audit_log where action = 'partner.payout_set'), 'auditoria registra a troca de método');

-- leitura: admin completo (auditado) / mascarado; professor e aluno não leem a tabela
set role authenticated;
select t_ok((admin_get_partner_payout(:'pid', false)->'bank') ? 'holder_doc' = false, 'admin sem p_full não recebe documento');
select t_ok((admin_get_partner_payout(:'pid', true)->'bank'->>'holder_doc') = '52998224725', 'admin com p_full recebe documento');
select t_ok((admin_get_partner_pix(:'pid')->>'text') like '%Titular Teste%', 'texto de cópia traz os dados');
reset role;
select t_ok((select count(*) >= 2 from admin_audit_log where action = 'partner.payout_view'), 'leitura completa auditada');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select t_err('select * from partner_payout_accounts', '42501', 'professor não lê a tabela direto');
select t_err($$select admin_get_partner_payout('$$ || :'pid' || $$', true)$$, '42501', 'professor não usa RPC de admin');
select t_ok(not (partner_portal_me() ? 'holder_doc') and partner_portal_me()->>'payout_method' = 'bank' and partner_portal_me()->>'payout_masked' not like '%52998224725%', 'portal do professor: método e máscara, sem documento');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
select t_err('select * from partner_payout_accounts', '42501', 'aluno não lê a tabela direto');
select t_err($$select _apply_payout('$$ || :'pid' || $$', '{"method":"none"}')$$, '42501', 'aluno não chama função interna');
reset role;

-- repasse: snapshot mascarado
insert into commission_ledger (partner_id, kind, amount_cents, competence, created_by)
values (:'pid', 'commission', 10000, date_trunc('month', now())::date, null);
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_register_payout(:'pid', 5000, date_trunc('month', now())::date, now(), 'teste') as payid \gset
select t_ok(admin_finance_export('payouts', null, null, :'pid') like '%metodo%' , 'exportação de repasses tem coluna metodo');
reset role;
select t_ok((select payout_method = 'bank' and payout_masked like 'Banco Teste%' and payout_masked not like '%98765%' and pix_key is null from payouts where id = :'payid'), 'repasse guarda método e máscara, nunca documento');

-- anonimização apaga a conta bancária
delete from auth.users where id = '00000000-0000-0000-0000-0000000000b1';
select t_ok(not exists (select 1 from partner_payout_accounts where partner_id = :'pid') and (select payout_method is null from partners where id = :'pid'), 'exclusão da conta do professor apaga os dados bancários');

select 'TESTES PARTNER PAYOUT PASSARAM';
