-- Rollback 1.3.1 menores. Restaura app_pre_request/maybe_grant_trial/get_my_access/set_study_sharing/get_study_sharing/
-- _student_shares reaplicando as versões das migrations anteriores (20261226, 20261211000300, 20261125000100, 20261213000100)
-- e remove objetos novos. ATENÇÃO: apaga autorizações de responsáveis e datas de nascimento.
drop function if exists set_my_birth_date(date), get_my_age_status(), guardian_create_request(uuid, text, boolean, text),
  guardian_status(text), guardian_decide(text, boolean, boolean, boolean, text), guardian_set_scope(text, text, boolean, text),
  guardian_account_for_delete(text), guardian_email_for(text), guardian_cancel_request(text), admin_set_age_policy(jsonb) cascade;
-- (reaplicar manualmente as funções substituídas a partir das migrations citadas antes de remover _age_blocked/_share_eligible)
