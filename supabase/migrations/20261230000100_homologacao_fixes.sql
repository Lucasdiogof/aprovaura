-- Homologação 01/12/2026 (execução real, transações revertidas). Dois defeitos reais corrigidos:
-- 1) set_study_sharing: menor de idade com elegibilidade guardian_consent verificada não conseguia conceder o
--    compartilhamento (CHECK minor_needs_guardian exige guardian_consent=true e a função gravava false).
--    Decisão do dono: acompanhamento vale para qualquer idade com autorização (consentimento + elegibilidade; menores: guardian_consent).
-- 2) admin_promote_partner / admin_create_partner: aluno já vinculado a um professor podia virar professor,
--    gerando "professor indicado por professor" (a regra P0026 só valia em _link_once/admin_set_student_partner).
--    Agora recusa (P0026); o admin remove o vínculo antes (admin_set_student_partner(.., null)). Produção: 0 casos existentes.
-- Rollback: supabase/rollbacks/20261230000100_homologacao_fixes.down.sql

CREATE OR REPLACE FUNCTION public.set_study_sharing(p_granted boolean, p_version text, p_declared_minor boolean DEFAULT false, p_guardian_consent boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  if p_granted and exists (select 1 from user_age_declarations a join study_sharing_eligibility e on e.user_id = a.user_id
      where a.user_id = auth.uid() and a.age_band <> 'adult' and e.method <> 'guardian_consent') then
    raise exception 'sharing for a declared minor requires verified guardian authorization' using errcode = 'P0051';
  end if;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40),
          coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false),
          -- Menor: a autorização do responsável é a elegibilidade verificada com método guardian_consent (validada acima);
          -- sem registrá-la o CHECK minor_needs_guardian recusava todo consentimento de menor (23514).
          coalesce((select e.method = 'guardian_consent' from study_sharing_eligibility e where e.user_id = auth.uid()), false)
            and coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false));
end $function$;

CREATE OR REPLACE FUNCTION public.admin_promote_partner(p_user uuid, p_display_name text, p_referral_code text DEFAULT NULL::text, p_commission_bps integer DEFAULT NULL::integer, p_payout jsonb DEFAULT NULL::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id uuid; v_bps integer; v_code text; v_existing partners%rowtype;
begin
  perform require_admin();
  v_code := nullif(upper(btrim(coalesce(p_referral_code, ''))), '');
  perform _validate_partner_fields(p_display_name, v_code, p_commission_bps);
  if not exists (select 1 from auth.users where id = p_user) then
    raise exception 'user not found' using errcode = 'P0013';
  end if;
  if exists (select 1 from partner_links where student_id = p_user) then
    raise exception 'partners cannot be referred by another partner' using errcode = 'P0026';
  end if;
  v_bps := coalesce(p_commission_bps, (select default_commission_bps from commercial_config));
  perform pg_advisory_xact_lock(hashtextextended('partner:' || p_user::text, 0));
  select * into v_existing from partners where user_id = p_user for update;
  if found then
    if v_existing.status = 'active' then
      raise exception 'user is already an active partner' using errcode = 'P0051';
    end if;
    -- Reativa a MESMA parceria (preserva histórico e financeiro).
    update partners set status = 'active', ended_at = null, started_at = now(),
      display_name = btrim(p_display_name), commission_bps = v_bps,
      referral_code = coalesce(v_code, referral_code)
    where id = v_existing.id;
    perform _apply_payout(v_existing.id, p_payout);
    return v_existing.id;
  end if;
  insert into partners (user_id, display_name, referral_code, commission_bps, created_by)
  values (p_user, btrim(p_display_name), coalesce(v_code, _new_referral_code()), v_bps, auth.uid())
  returning id into v_id;
  perform _apply_payout(v_id, p_payout);
  return v_id;
exception when unique_violation then
  raise exception 'referral code already in use' using errcode = 'P0052';
end $function$;

CREATE OR REPLACE FUNCTION public.admin_create_partner(p_user uuid, p_display_name text, p_referral_code text DEFAULT NULL::text, p_commission_bps integer DEFAULT 5000)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id uuid;
begin
  perform require_admin();
  if not exists (select 1 from auth.users where id = p_user) then
    raise exception 'user not found' using errcode = 'P0013';
  end if;
  if exists (select 1 from partner_links where student_id = p_user) then
    raise exception 'partners cannot be referred by another partner' using errcode = 'P0026';
  end if;
  insert into partners (user_id, display_name, referral_code, commission_bps, created_by)
  values (p_user, p_display_name, upper(coalesce(nullif(btrim(p_referral_code), ''), _new_referral_code())),
          p_commission_bps, auth.uid())
  returning id into v_id;
  return v_id;
end $function$;

notify pgrst, 'reload schema';
