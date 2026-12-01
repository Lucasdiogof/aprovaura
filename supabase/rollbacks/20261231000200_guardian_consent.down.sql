-- ATENÇÃO: apagar guardian_consent_requests remove a prova do consentimento dos responsáveis. Faça backup antes.
drop function if exists respond_guardian_consent(text, boolean);
drop function if exists peek_guardian_consent(text);
drop function if exists _guardian_sharing_state(guardian_consent_requests, boolean);
drop function if exists service_create_guardian_request(uuid, text, text);
drop function if exists authorize_adult_sharing(text);
drop function if exists get_my_sharing_authorization();
drop function if exists _sha256_hex(text);
drop table if exists guardian_consent_requests;
alter table study_sharing_eligibility drop constraint if exists study_sharing_eligibility_method_check;
alter table study_sharing_eligibility add constraint study_sharing_eligibility_method_check
  check (method in ('admin_review', 'platform_age_signal', 'guardian_consent'));
