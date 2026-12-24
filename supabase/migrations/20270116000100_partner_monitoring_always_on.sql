-- Decisão do proprietário (24/12/2026): o professor acompanha todo aluno vinculado a ele, de qualquer idade, sem
-- autorização individual do aluno nem do responsável. A opção "Acompanhamento pelo professor" sai do app. Risco
-- assumido pelo proprietário. Substitui a regra de 20270101000100. O acesso segue restrito ao professor do vínculo
-- (partner_student_detail/partner_students) e o histórico de consentimentos é preservado.
-- Rollback: supabase/rollbacks/20270116000100_partner_monitoring_always_on.down.sql
create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select true;
$$;

-- Versões já instaladas do app: sem estas RPCs o cartão com a chave não aparece (uma chave sem efeito enganaria).
revoke execute on function get_my_sharing_authorization() from authenticated;
revoke execute on function set_study_sharing(boolean, text, boolean, boolean) from authenticated;
revoke execute on function authorize_adult_sharing(text) from authenticated;
notify pgrst, 'reload schema';
