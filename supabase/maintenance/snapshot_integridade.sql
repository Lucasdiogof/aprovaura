-- Snapshot somente leitura (hash e contagens, sem dados pessoais) para provar que nada de assinatura/progresso/vínculo mudou.
select
 (select md5(coalesce(string_agg(e::text, '|' order by e.id), '')) from entitlements e) as h_entitlements,
 (select count(*) from entitlements) as n_entitlements,
 (select md5(coalesce(string_agg(p::text, '|' order by p.student_id), '')) from partner_links p) as h_partner_links,
 (select md5(coalesce(string_agg(a::text, '|' order by a.user_id), '')) from app_admins a) as h_app_admins,
 (select count(*) from profiles) as n_profiles,
 (select md5(coalesce(string_agg(t::text, '|' order by t.email_fingerprint), '')) from trial_grants t) as h_trial_grants,
 (select count(*) from auth.users) as n_users,
 (select count(*) from questions) as n_questions;
