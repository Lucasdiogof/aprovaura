-- Testes LOCAIS da migration 20261213000100 (vínculo comercial x compartilhamento de desempenho). Postgres descartável.
\set ON_ERROR_STOP on
set client_min_messages = notice;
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

-- 1. padrão: nada individual; vínculo e situação comercial intactos
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select partner_list_students(p_limit => 50) as l \gset
reset role;
select t_ok((select count(*) from jsonb_array_elements(:'l'::jsonb->'rows') r) = 4, '1a professor vê os 4 vínculos');
select t_ok(not exists (select 1 from jsonb_array_elements(:'l'::jsonb->'rows') r
  where r->>'name' is not null or r->>'username' is not null or r->>'created_at' is not null or (r->>'shared')::boolean), '1b sem autorização: sem nome, usuário, criação, estatística');
select t_ok(not exists (select 1 from jsonb_array_elements(:'l'::jsonb->'rows') r where r->>'label' not like 'Aluno %'), '1c rótulo pseudônimo');
select t_ok(:'l' !~* '(@t\.test|Ana|Beto|Caio|Duda)', '1d nenhum e-mail ou nome vaza na lista');
select t_ok((select r->>'state' from jsonb_array_elements(:'l'::jsonb->'rows') r where r->>'id' = '00000000-0000-0000-0000-0000000000c1') = 'subscriber', '1e situação comercial segue visível');

-- 2. idade desconhecida não é maioridade; consentimento histórico "concedido" não basta
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
 values ('00000000-0000-0000-0000-0000000000c3', true, 'legado', false, false);
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c3'), '2a desconhecido com consentimento legado NÃO compartilha');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c3';
set role authenticated;
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '2b desconhecido não consegue autorizar sem elegibilidade verificada');
select set_my_age_band('adult');
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '2b2 autodeclarar-se adulto NÃO basta');
select t_err($$insert into study_sharing_eligibility (user_id, status, method) values ('00000000-0000-0000-0000-0000000000c3','verified','admin_review')$$, '42501', '2e aluno não se concede elegibilidade');
select t_err($$select admin_set_sharing_eligibility('00000000-0000-0000-0000-0000000000c3','verified','admin_review','x')$$, '42501', '2f aluno não chama a função de administração');
select t_err($$insert into user_age_declarations (user_id, age_band) values ('00000000-0000-0000-0000-0000000000c3','adult')$$, '42501', '2c sem escrita direta na declaração');
select t_err($$insert into study_sharing_consents (user_id, granted, consent_version) values ('00000000-0000-0000-0000-0000000000c3', true, 'x')$$, '42501', '2d sem escrita direta no consentimento');
reset role;

-- 3. menor: não elegível e não consegue virar adulto sozinho
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c2';
set role authenticated;
select set_my_age_band('16_17');
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '3a menor não autoriza');
select t_err($$select set_my_age_band('adult')$$, 'P0054', '3b menor não vira adulto sozinho');
reset role;
select t_err($$insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
 values ('00000000-0000-0000-0000-0000000000c2', true, 'legado', true, false)$$, '23514', '3c o banco recusa consentimento de menor sem responsável');
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
 values ('00000000-0000-0000-0000-0000000000c2', true, 'legado-sem-flag', false, false);
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c2'), '3d menor declarado com consentimento legado sem flag NÃO compartilha');

-- 4. elegibilidade verificada (administrador) + autorização do aluno: aparece; detalhe com estatísticas
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select set_my_age_band('adult');
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '4-0 adulto autodeclarado sem verificação não autoriza');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_set_sharing_eligibility('00000000-0000-0000-0000-0000000000c1', 'verified', 'admin_review', 'teste');
reset role;
select t_ok(exists (select 1 from admin_audit_log where action = 'study_sharing_eligibility' and target_id = '00000000-0000-0000-0000-0000000000c1'), '4-1 verificação fica auditada');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select (get_study_sharing()->>'eligible')::boolean as el \gset
select set_study_sharing(true, 'v1');
reset role;
select t_ok(:'el'::boolean, '4-2 interface sabe que está elegível');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select partner_list_students(p_limit => 50) as l2 \gset
select partner_student_detail('00000000-0000-0000-0000-0000000000c1') as d1 \gset
select partner_student_detail('00000000-0000-0000-0000-0000000000c3') as d3 \gset
select partner_usage(current_date - 7, current_date) as u \gset
reset role;
select t_ok((select r->>'name' from jsonb_array_elements(:'l2'::jsonb->'rows') r where r->>'id' = '00000000-0000-0000-0000-0000000000c1') = 'Ana Adulta', '4a adulto autorizado mostra nome');
select t_ok((:'d1'::jsonb->'stats') is not null and (:'d1'::jsonb->'stats') <> 'null'::jsonb, '4b detalhe com estatísticas');
select t_ok((:'d3'::jsonb->'stats') = 'null'::jsonb and (:'d3'::jsonb#>>'{student,name}') is null, '4c detalhe do não autorizado sem nome e sem estatística');
select t_ok(:'d1' !~* '@t\.test' and :'d3' !~* '@t\.test', '4d detalhe nunca traz e-mail');
select t_ok((:'u'::jsonb->>'suppressed')::boolean and (:'u'::jsonb->>'consented')::int = 1, '4e agregado educacional suprimido abaixo da coorte mínima');

-- 5. revogação: some o individual, mantém vínculo e comissão
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c4';
set role authenticated;
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '5-0 sem verificação não autoriza');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_set_sharing_eligibility('00000000-0000-0000-0000-0000000000c4', 'verified', 'admin_review', 'teste');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c4';
set role authenticated;
select set_study_sharing(true, 'v1'); select set_study_sharing(false, 'v1');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c4'), '5a revogado não compartilha');
select t_ok(exists (select 1 from partner_links where student_id = '00000000-0000-0000-0000-0000000000c4'), '5b revogar não desfaz o vínculo');
select t_ok((select count(*) from study_sharing_consents where user_id = '00000000-0000-0000-0000-0000000000c4') = 2, '5c histórico de consentimentos preservado');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select set_study_sharing(false, 'v1');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select partner_dashboard(current_date - 7, current_date) as dash \gset
reset role;
select t_ok((:'dash'::jsonb#>>'{commercial,students}')::int = 4 and (:'dash'::jsonb#>>'{commercial,subscribers}')::int = 1, '5d indicadores comerciais agregados independem do compartilhamento');
select t_ok(:'dash' !~* '@t\.test|Ana ', '5e dashboard sem e-mail ou nome');

-- 6. adulto que se declara menor encerra o compartilhamento
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select set_study_sharing(true, 'v1'); select set_my_age_band('13_15');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c1'), '6 declarar-se menor encerra o compartilhamento');

-- 7. acesso indevido: outro professor, aluno sem vínculo e aluno no portal
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
set role authenticated;
select t_err($$select partner_student_detail('00000000-0000-0000-0000-0000000000c1')$$, '42501', '7a outro professor não vê o aluno');
select t_err($$select partner_student_detail('00000000-0000-0000-0000-0000000000c5')$$, '42501', '7b aluno sem vínculo');
select partner_list_students(p_limit => 50) as lb \gset
reset role;
select t_ok((:'lb'::jsonb->>'total')::int = 0, '7c outro professor lista zero');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select t_err($$select partner_list_students()$$, '42501', '7d aluno não acessa o portal do professor');
reset role;
-- 8. retirar a elegibilidade encerra o compartilhamento e preserva o histórico
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '8-0 declarado menor, mesmo verificado, não autoriza');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c1'), '8-1 declarado menor não compartilha');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c4';
set role authenticated;
select set_study_sharing(true, 'v1');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-0000000000c4'), '8a c4 elegível e autorizado compartilha');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_set_sharing_eligibility('00000000-0000-0000-0000-0000000000c4', 'revoked', 'admin_review', 'teste');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000c4'), '8b elegibilidade retirada encerra o compartilhamento');
select t_ok(exists (select 1 from partner_links where student_id = '00000000-0000-0000-0000-0000000000c4'), '8c vínculo preservado');

-- 9. professor não consulta dados protegidos diretamente
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
set role authenticated;
select t_err($$select _student_shares('00000000-0000-0000-0000-0000000000c1')$$, '42501', '9a professor não chama _student_shares');
select t_err($$select * from study_sharing_consents$$, '42501', '9b professor não lê consentimentos');
select t_err($$select * from study_sharing_eligibility$$, '42501', '9c professor não lê elegibilidade');
select t_err($$select * from user_question_progress$$, '42501', '9d professor não lê progresso direto');
select t_err($$select * from profiles where id = '00000000-0000-0000-0000-0000000000c1'$$, '42501', '9e professor não lê perfis direto');
select t_err($$select admin_set_sharing_eligibility('00000000-0000-0000-0000-0000000000c2','verified','admin_review','x')$$, '42501', '9f professor não concede elegibilidade');
reset role;
select 'TESTES DO COMPARTILHAMENTO PASSARAM' as resultado;
