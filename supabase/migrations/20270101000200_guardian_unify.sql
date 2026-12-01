-- 1.3.1 — UNIFICA o fluxo do responsável. Havia dois modelos: (a) portal 20261231000200 (guardian_consent_requests, só
-- compartilhamento, edge guardian-consent-request) e (b) cadastro assistido 20270101000100 (guardian_requests/grants, uso +
-- compartilhamento separados, revogação, exclusão pelo responsável). Vale o (b), com uma única página pública /responsavel
-- e uma única edge function (guardian-authorization).
--  * dados já gravados pelo modelo (a) são MIGRADOS para (b) preservando o token (mesmo sha256 hex): links já enviados
--    por e-mail continuam valendo na página única;
--  * as RPCs do modelo (a) que criavam/respondiam pedidos são removidas (o app e a edge antiga saem juntos);
--  * authorize_adult_sharing e get_my_sharing_authorization (cartão 'Acompanhamento pelo professor') ficam, agora sobre (b);
--  * a tabela guardian_consent_requests é mantida SOMENTE LEITURA (evidência/auditoria); remover só numa migration futura.
-- A migration 20261231000200 já está aplicada em produção e NÃO foi alterada. Rollback: ../rollbacks/20270101000200_guardian_unify.down.sql

-- 1. Migração de dados ---------------------------------------------------------------------------------------------
insert into guardian_requests (id, user_id, token_hash, guardian_email, email_hash, want_share, status, created_at, expires_at, granted_at, text_version)
select o.id, o.student_id, o.token_hash,
       case when o.status = 'pending' and o.expires_at > now() then o.guardian_email end,
       _sha256_hex(lower(o.guardian_email)), true,
       case when o.status = 'pending' and o.expires_at > now() then 'pending'
            when o.status in ('confirmed', 'revoked') then 'granted'
            when o.status = 'superseded' then 'superseded'
            else 'expired' end,
       o.requested_at, o.expires_at,
       case when o.status in ('confirmed', 'revoked') then o.responded_at end,
       'legacy-consent-v1'
  from guardian_consent_requests o
on conflict (token_hash) do nothing;

insert into guardian_grants (user_id, scope, granted, request_id, text_version, method, recorded_at)
select o.student_id, 'share', o.status = 'confirmed', o.id, 'legacy-consent-v1', 'guardian_email_link', coalesce(o.responded_at, o.requested_at)
  from guardian_consent_requests o
 where o.status in ('confirmed', 'revoked')
   and not exists (select 1 from guardian_grants g where g.request_id = o.id);

-- 2. Remove as RPCs duplicadas do modelo antigo -----------------------------------------------------------------------
drop function if exists service_create_guardian_request(uuid, text, text);
drop function if exists peek_guardian_consent(text);
drop function if exists respond_guardian_consent(text, boolean);
drop function if exists _guardian_sharing_state(guardian_consent_requests, boolean);
comment on table guardian_consent_requests is 'LEGADO (20261231000200): somente leitura. Substituída por guardian_requests/guardian_grants (20270101000100).';

-- 3. Cartão do aluno e autorização do adulto sobre o modelo único ----------------------------------------------------
create or replace function authorize_adult_sharing(p_version text default 'self-v1') returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_birth date;
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  select birth_date into v_birth from user_birth where user_id = auth.uid();
  -- Data de nascimento conhecida prevalece sobre a faixa declarada (a faixa fica velha quando a pessoa faz 18 anos).
  if v_birth is not null then
    if _age_years(v_birth) < (select share_guardian_below from age_policy) then
      raise exception 'minors need guardian authorization' using errcode = 'P0053';
    end if;
    insert into user_age_declarations (user_id, age_band) values (auth.uid(), 'adult')
    on conflict (user_id) do update set age_band = 'adult', declared_at = now() where user_age_declarations.age_band <> 'adult';
  elsif coalesce((select age_band from user_age_declarations where user_id = auth.uid()), '') <> 'adult' then
    raise exception 'adult declaration required; minors need guardian authorization' using errcode = 'P0053';
  end if;
  insert into study_sharing_eligibility (user_id, status, method, verified_at, note)
  values (auth.uid(), 'verified', 'self_declared_adult', now(), 'adult self authorization')
  on conflict (user_id) do update set status = 'verified', method = 'self_declared_adult', verified_at = now(),
    note = excluded.note
    where study_sharing_eligibility.status <> 'verified';  -- não rebaixa verificação do admin
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), true, left(coalesce(p_version, 'self-v1'), 40), false, false);
end $$;

create or replace function get_my_sharing_authorization() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'age_band', (select age_band from user_age_declarations where user_id = auth.uid()),
    'eligible', _share_eligible(auth.uid()),
    'method', case when _guardian_scope_ok(auth.uid(), 'share') then 'guardian_consent'
                   else (select method from study_sharing_eligibility where user_id = auth.uid() and status = 'verified') end,
    'granted', coalesce((select granted from study_sharing_consents where user_id = auth.uid() order by id desc limit 1), false),
    'shares', _student_shares(auth.uid()),
    'has_partner', exists (select 1 from partner_links where student_id = auth.uid()),
    'needs_guardian', coalesce((select _age_years(birth_date) < (select share_guardian_below from age_policy)
                                  from user_birth where user_id = auth.uid()), false),
    'pending', (select jsonb_build_object('email_masked', left(split_part(g.guardian_email, '@', 1), 2) || '***@' || split_part(g.guardian_email, '@', 2),
                  'expires_at', g.expires_at)
                from guardian_requests g
                where g.user_id = auth.uid() and g.status = 'pending' and g.expires_at > now() and g.guardian_email is not null
                order by g.created_at desc limit 1))
  where auth.uid() is not null;
$$;

select app_grant_functions(array['authorize_adult_sharing', 'get_my_sharing_authorization'], array['authenticated']);
notify pgrst, 'reload schema';
