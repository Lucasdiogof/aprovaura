-- Rollback: restaurar as definições anteriores de _student_shares, set_study_sharing, compute_access e service_upsert_entitlement
-- a partir de supabase/migrations anteriores (20261226000100 e correlatas) e conceder novamente os grants removidos.
grant all on essay_ai_providers, essay_ai_usage, payment_test_users, content_review_registry to anon, authenticated;
