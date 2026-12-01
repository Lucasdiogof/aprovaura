drop function if exists admin_update_essay_correction_report(uuid, text, text);
drop function if exists admin_list_essay_correction_reports(text, integer);
drop function if exists get_essay_correction_report_status(uuid);
drop function if exists report_essay_correction(uuid, text, text);
drop table if exists essay_correction_reports;
drop function if exists essay_ai_allowed_for_user(uuid);
drop function if exists _essay_ai_age_info(uuid);
