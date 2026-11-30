-- MANUTENÇÃO MANUAL (não é migration; não roda sozinha). Rodar no SQL Editor SÓ depois de aplicar 20261211000100 e de ver o PREVIEW.
-- Contexto: com mailer_autoconfirm ligado, o gatilho antigo gravava prova 'otp' sem código algum (achado com o GoTrue real).
-- Essas provas falsas permitiriam vincular Google/Apple a uma conta criada por um invasor. Este script remove SÓ provas 'otp'
-- de contas cujo GoTrue nunca enviou e-mail de confirmação. Não toca em 'owner_attested' (admin atestado), nem em trials/entitlements
-- já concedidos. Efeito: essas contas ficam "sem prova" (conectar Google/Apple exige confirmar o e-mail antes).

-- 1) PREVIEW (leitura): quantas provas seriam revogadas e quantas são de administradores.
select count(*) as provas_otp_falsas
  from email_verifications v join auth.users u on u.id = v.user_id
 where v.method = 'otp' and u.confirmation_sent_at is null;
select count(*) as admins_afetados
  from email_verifications v join auth.users u on u.id = v.user_id
 where v.method = 'otp' and u.confirmation_sent_at is null and exists (select 1 from app_admins a where a.user_id = v.user_id and a.revoked_at is null);

-- 2) EXECUÇÃO (descomente após conferir o preview; admins_afetados deve ser 0 — senão, atestar antes com owner_attest_email)
-- delete from email_verifications v using auth.users u
--  where u.id = v.user_id and v.method = 'otp' and u.confirmation_sent_at is null;
