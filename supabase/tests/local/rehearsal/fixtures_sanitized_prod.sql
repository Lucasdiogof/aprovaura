-- Representação SANITIZADA (sintética, isomórfica) da produção em 01/12/2026, para ensaiar 20270101000100/0200/20270102000100.
-- Mesmas formas/proporções agregadas que o banco real (nada de dado de pessoa): 18 contas, 11 perfis, 2 vínculos aluno-professor,
-- 15 testes grátis, 9 direitos, 6 provas de e-mail, 1 declaração de faixa (16_17), 2 consentimentos de 1 usuário, 0 elegibilidades,
-- modelo comercial LIGADO (cliente legado 'block', janela aberta). Em produção guardian_consent_requests tem 0 linhas; para exercitar
-- a migração de dados, o ensaio ACRESCENTA pedidos sintéticos em todos os estados (blocos "SINTÉTICO" abaixo).
-- Roda após as migrations até 20261231000500. Schema fx guarda tokens em claro (sintéticos) só para o ensaio.
drop schema if exists fx cascade;
create schema fx;
create table fx.tok (name text primary key, token text not null, student uuid not null);

insert into auth.users (id, email, email_confirmed_at, created_at)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'u' || lpad(n::text, 2, '0') || '@sanitized.test',
       now() - interval '5 days', case when n >= 15 then now() + interval '1 minute' else now() - interval '5 days' end
  from generate_series(1, 18) n;
update auth.users set created_at = now() - interval '1 hour' where false;
insert into profiles (id, name, username)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'Aluno ' || n, 'aluno.' || n from generate_series(3, 13) n;
insert into app_admins (user_id) values ('11111111-0000-0000-0000-000000000001');
insert into partners (user_id, display_name, referral_code, status) values ('11111111-0000-0000-0000-000000000002', 'Parceiro Sintetico', 'PARTSN01', 'active');
insert into partner_links (student_id, partner_id, source)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, (select id from partners limit 1), 'signup' from generate_series(3, 4) n;
insert into email_verifications (user_id, verified_at, method)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, now() - interval '4 days', 'otp' from generate_series(3, 8) n on conflict do nothing;

update commercial_config set enforcement_enabled = true, emergency_disable = false, email_verification_required = true,
  legacy_client_policy = 'block', legacy_grace_until = now() + interval '3 days', launch_marker = now() - interval '1 hour';
insert into trial_grants (user_id, email_fingerprint, ends_at)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, email_fingerprint('fx' || n), now() + interval '2 days' from generate_series(3, 17) n on conflict do nothing;
insert into entitlements (user_id, source, state, starts_at, ends_at, note)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, 'trial', 'active', now() - interval '1 day', now() + interval '2 days', 'auto' from generate_series(3, 11) n on conflict do nothing;

-- 1 declaração de faixa (16_17) e 2 consentimentos do mesmo usuário (como em produção).
insert into user_age_declarations (user_id, age_band) values ('11111111-0000-0000-0000-000000000003', '16_17');
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source, recorded_at)
values ('11111111-0000-0000-0000-000000000003', true, 'v1', false, false, 'app', now() - interval '3 days'),
       ('11111111-0000-0000-0000-000000000003', false, 'auto-minor', true, false, 'age_declaration', now() - interval '2 days');

-- SINTÉTICO: pedidos do portal anterior em todos os estados (produção real: nenhum). Tokens de 64 hex como o modelo anterior gerava.
insert into user_age_declarations (user_id, age_band)
select ('11111111-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid, '13_15' from generate_series(5, 12) n;
insert into fx.tok (name, token, student)
select s.name, encode(sha256(convert_to('fx-token-' || s.name, 'utf8')), 'hex'), ('11111111-0000-0000-0000-' || lpad(s.n::text, 12, '0'))::uuid
  from (values ('confirmed', 5), ('pending_valid', 6), ('pending_expired', 7), ('revoked', 8), ('declined', 9),
               ('superseded', 10), ('pending_after_superseded', 10), ('expired', 11), ('confirmed_b', 12)) s(name, n);
insert into guardian_consent_requests (student_id, guardian_email, token_hash, status, requested_at, expires_at, responded_at)
select t.student, 'resp-' || t.name || '@sanitized.test', _sha256_hex(t.token),
       case t.name when 'confirmed' then 'confirmed' when 'confirmed_b' then 'confirmed' when 'pending_valid' then 'pending'
         when 'pending_expired' then 'pending' when 'revoked' then 'revoked' when 'declined' then 'declined'
         when 'superseded' then 'superseded' when 'pending_after_superseded' then 'pending' when 'expired' then 'expired' end,
       now() - interval '3 days',
       case t.name when 'pending_expired' then now() - interval '1 day' when 'expired' then now() - interval '1 day' else now() + interval '4 days' end,
       case when t.name in ('confirmed', 'confirmed_b', 'revoked') then now() - interval '2 days'
            when t.name in ('declined', 'superseded', 'expired') then now() - interval '2 days' end
  from fx.tok t;
insert into study_sharing_eligibility (user_id, status, method, verified_at, note)
values ('11111111-0000-0000-0000-000000000005', 'verified', 'guardian_consent', now() - interval '2 days', 'legacy'),
       ('11111111-0000-0000-0000-000000000012', 'verified', 'guardian_consent', now() - interval '2 days', 'legacy'),
       ('11111111-0000-0000-0000-000000000008', 'revoked', 'guardian_consent', now() - interval '1 day', 'legacy');
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source, recorded_at)
values ('11111111-0000-0000-0000-000000000005', true, 'guardian-v1', true, true, 'app', now() - interval '2 days'),
       ('11111111-0000-0000-0000-000000000012', true, 'guardian-v1', true, true, 'app', now() - interval '2 days'),
       ('11111111-0000-0000-0000-000000000008', false, 'guardian-revoked', true, false, 'app', now() - interval '1 day');
-- Registra, ANTES da migração, quem compartilha pela função anterior (comparação depois).
create table fx.shares_before as select id as user_id, _student_shares(id) as shares from auth.users;
