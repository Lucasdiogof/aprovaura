-- Libera, no gate comercial, as tres RPCs anonimas de mensuracao de campanhas (sem elas, com a cobranca ligada, o anonimo recebe PT402).
-- Restante da funcao identico a 20270101000100.
create or replace function app_pre_request() returns void
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_path text; v_role text := current_setting('role', true); v_uid uuid; v_age text;
begin
  if v_role is null or v_role not in ('anon', 'authenticated') then return; end if;
  v_path := coalesce(current_setting('request.path', true), '');
  v_uid := auth.uid();
  if v_uid is not null and v_path not in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/resolve_referral_code', '/rpc/link_partner', '/rpc/get_my_partner',
      '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_social_signup', '/rpc/complete_social_signup', '/rpc/get_my_access_context', '/rpc/touch_activity',
      '/rpc/get_my_age_status', '/rpc/set_my_birth_date')
     and social_signup_pending(v_uid) then
    raise sqlstate 'PT403' using message = 'signup_incomplete',
      hint = 'Finish the sign-up: name, username and terms.';
  end if;
  -- Idade/autorização do responsável: vale com o modelo comercial ligado OU desligado. Só o mínimo fica acessível.
  if v_uid is not null and v_path not in ('', '/', '/profiles', '/rpc/get_my_access', '/rpc/get_public_app_config',
      '/rpc/get_legal_status', '/rpc/record_legal_acceptance', '/rpc/get_my_legal_history',
      '/rpc/get_my_age_status', '/rpc/set_my_birth_date', '/rpc/get_my_age_band',
      '/rpc/discard_unconfirmed_signup', '/rpc/get_social_signup', '/rpc/complete_social_signup',
      '/rpc/get_my_access_context',
      -- conta/pagamento/autorização (somente leitura ou da própria pessoa): quem está barrado precisa ver e completar a
      -- autorização do responsável, consultar assinatura e histórico e apagar a conta (delete-account é Edge, fora daqui).
      '/rpc/get_my_sharing_authorization', '/rpc/get_study_sharing', '/rpc/get_my_essay_ai_status',
      '/rpc/get_my_payment_history', '/rpc/get_my_subscription', '/rpc/get_purchase_config', '/rpc/touch_activity')
     and v_path not like '/rpc/admin\_%' and v_path not like '/rpc/partner\_%' then
    v_age := _age_blocked(v_uid);
    if v_age is not null then
      raise sqlstate 'PT403' using message = v_age,
        hint = case v_age when 'age_required' then 'Inform the birth date.'
                          else 'Authorization from a parent or guardian is required.' end;
    end if;
  end if;
  if not commercial_enforced()
     and not coalesce((select email_verification_required from commercial_config), false) then
    return;
  end if;
  if v_path in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/link_partner', '/rpc/get_my_partner', '/rpc/request_partner_change',
      '/rpc/get_my_partner_profile', '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_study_sharing', '/rpc/set_study_sharing', '/rpc/discard_unconfirmed_signup',
      '/rpc/resolve_referral_code', '/rpc/touch_activity',
      '/rpc/get_purchase_config', '/rpc/get_my_subscription',
      '/rpc/get_my_access_context', '/rpc/get_my_payment_history',
      '/rpc/get_my_legal_history', '/rpc/get_my_age_band', '/rpc/set_my_age_band',
      '/rpc/get_my_age_status', '/rpc/set_my_birth_date',
      '/rpc/get_my_sharing_authorization', '/rpc/authorize_adult_sharing', '/rpc/get_my_essay_ai_status',
      '/rpc/get_social_signup', '/rpc/complete_social_signup',
      -- mensuracao agregada de campanhas: sem sessao, so as tres RPCs de 20270108000100
      '/rpc/record_campaign_install', '/rpc/record_campaign_event', '/rpc/record_campaign_active')
     or v_path like '/rpc/admin\_%' or v_path like '/rpc/partner\_%' then
    return;
  end if;
  if v_uid is not null and must_verify_email(v_uid) then
    raise sqlstate 'PT403' using message = 'email_unverified',
      hint = 'Confirm your e-mail with the 6-digit code.';
  end if;
  if v_path = '/rpc/get_purchase_account_token' then return; end if;
  if not commercial_enforced() then return; end if;
  if v_uid is not null and access_allowed(v_uid) then return; end if;
  -- Compatibilidade com apps antigos (sem x-aura-client), agora LIMITADA: o cabecalho continua sendo so declarativo,
  -- entao a excecao exige identidade (JWT) de conta anterior ao marco E janela legacy_grace_until ainda aberta.
  -- Anonimo e contas novas nunca sao isentos; passada a janela, omitir o cabecalho nao da mais acesso.
  if v_uid is not null
     and coalesce(current_setting('request.headers', true), '') <> ''
     and coalesce(current_setting('request.headers', true)::json->>'x-aura-client', '') = ''
     and (select legacy_client_policy = 'allow' and legacy_grace_until > now() from commercial_config)
     and exists (select 1 from auth.users u, commercial_config c where u.id = v_uid and u.created_at < c.launch_marker) then
    return;
  end if;
  -- Erro estruturado (app novo mapeia o SQLSTATE PT402; app antigo/terceiros leem details): codigo, versao minima e lojas.
  raise sqlstate 'PT402' using message = 'premium_required',
    detail = '{"code":"premium_required","action":"update_or_subscribe","min_client":"1.3.0","update_url":{"android":"https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura","ios":"https://apps.apple.com/br/app/aprovaura/id6817047910"}}',
    hint = 'Premium required. Update the Aprovaura app to the latest version to subscribe or restore your purchase.';
end $$;
select app_grant_functions(array['app_pre_request'], array['anon', 'authenticated']);
