-- Rollback 20270101000200: reaplicar o corpo de authorize_adult_sharing/get_my_sharing_authorization e das RPCs
-- (service_create_guardian_request, peek_guardian_consent, respond_guardian_consent, _guardian_sharing_state) de
-- 20261231000200_guardian_consent.sql. Os dados migrados em guardian_requests/guardian_grants (text_version
-- 'legacy-consent-v1') podem ser removidos; guardian_consent_requests nunca foi alterada.
delete from guardian_grants where text_version = 'legacy-consent-v1';
delete from guardian_requests where text_version = 'legacy-consent-v1';
