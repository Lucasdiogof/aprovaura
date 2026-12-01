-- Depois do rollback da fase B: decisões tomadas pela página nova voltam ao modelo anterior (nada se perde).
\set ON_ERROR_STOP on
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
select t_ok((select status = 'confirmed' from guardian_consent_requests where student_id = '11111111-0000-0000-0000-000000000006'), '6a pendente concedido na página nova volta como confirmed');
select t_ok((select status = 'verified' and method = 'guardian_consent' from study_sharing_eligibility where user_id = '11111111-0000-0000-0000-000000000006'), '6b elegibilidade guardian_consent restaurada');
select t_ok((select status = 'revoked' from guardian_consent_requests where student_id = '11111111-0000-0000-0000-000000000005'), '6c revogação feita na página nova volta como revoked');
select t_ok((select status = 'revoked' from study_sharing_eligibility where user_id = '11111111-0000-0000-0000-000000000005'), '6d elegibilidade do revogado derrubada');
select t_ok(not exists (select 1 from pg_class where relname in ('guardian_requests', 'guardian_grants', 'user_birth', 'age_policy', 'guardian_rate_events', 'essay_correction_reports')), '6e tabelas novas removidas');
select t_ok(to_regprocedure('service_create_guardian_request(uuid,text,text)') is not null and to_regprocedure('respond_guardian_consent(text,boolean)') is not null, '6f RPCs do portal anterior de volta');
