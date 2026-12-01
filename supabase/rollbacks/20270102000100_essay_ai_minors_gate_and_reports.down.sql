-- ROLLBACK de 20270102000100_essay_ai_minors_gate_and_reports (1.3.1). Testado em container (tool/qa/migration_rehearsal.py).
-- Remove o gate de IA e as denúncias. ATENÇÃO: apaga as denúncias de correção já registradas (faça backup antes).
-- Sem o gate, a Edge Function evaluate-essay (versão 1.3.1) falha FECHADA (503): reimplante a versão anterior da função ou
-- mantenha este rollback junto com o redeploy dela.
drop function if exists admin_essay_correction_report_counts();
drop function if exists admin_resolve_essay_correction_report(uuid, text, text);
drop function if exists admin_close_essay_correction_report(uuid, text, text);
drop function if exists _essay_report_status(text);
drop function if exists admin_update_essay_correction_report(uuid, text, text);
drop function if exists admin_get_essay_correction_report(uuid);
drop function if exists admin_list_essay_correction_reports(text, integer, integer);
drop function if exists get_essay_correction_report_status(uuid);
drop function if exists report_essay_correction(uuid, text, text);
drop function if exists _essay_reporter_age_group(uuid);
drop table if exists essay_correction_reports;
drop function if exists get_my_essay_ai_status();
drop function if exists essay_ai_allowed_for_user(uuid);
drop function if exists essay_ai_gate(uuid);
notify pgrst, 'reload schema';
