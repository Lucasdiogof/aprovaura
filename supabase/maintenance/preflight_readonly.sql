-- PREFLIGHT SOMENTE LEITURA (apenas SELECT; sem dados pessoais: só contagens). Seguro para rodar em produção.
select
  to_regclass('public.payment_test_users') is not null            as m20261205_ok,
  to_regclass('public.essay_ai_providers') is not null            as m20261207_ok,
  to_regclass('public.content_categories') is not null            as m20261209_ok,
  to_regprocedure('public.admin_set_student_partner(uuid,uuid)') is not null as m20261210_ok_aprox,
  to_regclass('public.trial_identity_grants') is not null         as m20261211_000100_aplicada,
  to_regclass('public.apple_signin_tokens') is not null           as m20261211_000200_aplicada,
  (select count(*) from auth.users)                                as usuarios,
  (select count(*) from auth.users where created_at >= timestamptz '2026-11-25') as usuarios_desde_25_11,
  (select count(*) from auth.users where email_confirmed_at is not null) as com_email_confirmado_gotrue,
  (select count(*) from auth.users where confirmation_sent_at is not null) as com_email_de_confirmacao_enviado,
  (select count(*) from auth.identities where provider <> 'email')  as identidades_sociais,
  (select count(*) from email_verifications)                       as provas_total,
  (select count(*) from email_verifications where method = 'otp')  as provas_otp,
  (select count(*) from email_verifications where method = 'owner_attested') as provas_atestadas,
  (select count(*) from email_verifications v join auth.users u on u.id = v.user_id
    where v.method = 'otp' and u.confirmation_sent_at is null)     as provas_otp_falsas,
  (select count(*) from email_verifications v join auth.users u on u.id = v.user_id
    where v.method = 'otp' and u.confirmation_sent_at is null and exists (select 1 from app_admins a where a.user_id = v.user_id and a.revoked_at is null)) as falsas_admin,
  (select count(*) from email_verifications v join auth.users u on u.id = v.user_id
    where v.method = 'otp' and u.confirmation_sent_at is null
      and exists (select 1 from entitlements e where e.user_id = v.user_id and e.source <> 'trial')) as falsas_com_premium_ou_cortesia,
  (select count(*) from email_verifications v join auth.users u on u.id = v.user_id
    where v.method = 'otp' and u.confirmation_sent_at is null
      and exists (select 1 from entitlements e where e.user_id = v.user_id and e.source = 'trial')) as falsas_com_trial,
  (select count(*) from email_verifications v join auth.users u on u.id = v.user_id
    where v.method = 'otp' and u.confirmation_sent_at is null
      and exists (select 1 from partner_links pl where pl.student_id = v.user_id)) as falsas_com_professor;
