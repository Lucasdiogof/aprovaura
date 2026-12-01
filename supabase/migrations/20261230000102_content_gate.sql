-- APLICADA em producao em 01/12/2026. Gate de conteudo no servidor, independente do cabecalho x-aura-client. Rollback: rollbacks/20261230000102_content_gate.down.sql
-- Camadas: (1) app_pre_request: excecao de app antigo limitada a conta antiga + janela; (2) RLS nas tabelas de conteudo premium;
-- (3) servable_questions (view do dono, ignora RLS) passa a embutir o mesmo teste. Catalogo/arvore de topicos e categorias seguem publicos (sem conteudo premium).
-- Abre (retorna true) quando: modelo desligado/emergency_disable, ou papel de servico/postgres, ou acesso ativo (admin, parceiro, assinatura, cortesia, transicao).
create or replace function content_access_ok() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_role text := current_setting('role', true);
begin
  if v_role is null or v_role not in ('anon', 'authenticated') then return true; end if;
  return access_allowed(auth.uid());
end $$;
select app_grant_functions(array['content_access_ok'], array['anon', 'authenticated']);

create or replace function app_pre_request() returns void
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_path text; v_role text := current_setting('role', true); v_uid uuid;
begin
  if v_role is null or v_role not in ('anon', 'authenticated') then return; end if;
  v_path := coalesce(current_setting('request.path', true), '');
  v_uid := auth.uid();
  if v_uid is not null and v_path not in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/resolve_referral_code', '/rpc/link_partner', '/rpc/get_my_partner',
      '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_social_signup', '/rpc/complete_social_signup', '/rpc/get_my_access_context', '/rpc/touch_activity')
     and social_signup_pending(v_uid) then
    raise sqlstate 'PT403' using message = 'signup_incomplete',
      hint = 'Finish the sign-up: name, username and terms.';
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
      '/rpc/get_social_signup', '/rpc/complete_social_signup')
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

do $$ declare r record; begin
  for r in select * from (values
    ('questions','questions are publicly readable'),
    ('question_translations','question translations are publicly readable'),
    ('question_categories','question categories are publicly readable'),
    ('dossiers','dossiers are publicly readable'),
    ('dossier_translations','dossier translations are publicly readable'),
    ('dossier_questions','dossier questions are publicly readable'),
    ('dossier_question_translations','dossier question translations are publicly readable'),
    ('essay_themes','essay themes are publicly readable'),
    ('essay_theme_translations','essay theme translations are publicly readable')) v(t, p) loop
    execute format('drop policy if exists %I on public.%I', r.p, r.t);
    execute format('create policy %I on public.%I for select using ((select public.content_access_ok()))', r.t || '_premium_read', r.t);
  end loop;
end $$;

create or replace view servable_questions as
select q.*
from questions q
where (select content_access_ok())
and not exists (
  select 1 from question_provenance p
  where p.question_id = q.id
    and (p.review_state in ('em_revisao', 'aposentada')
         or (p.expires_at is not null and p.expires_at < current_date))
)
and not exists (
  select 1 from question_quality_flags f
  where f.question_id = q.id and f.estado = 'quarentena'
);
grant select on servable_questions to authenticated, service_role;
revoke select on servable_questions from anon;
notify pgrst, 'reload schema';
