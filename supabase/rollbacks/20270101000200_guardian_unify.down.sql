-- ROLLBACK de 20270101000200_guardian_unify (1.3.1). Testado em container (tool/qa/migration_rehearsal.py).
-- ORDEM: desfazer 20270102000100 antes; depois esta; por fim 20270101000100.
-- Restaura o portal do modelo anterior (20261231000200): service_create_guardian_request, peek_guardian_consent,
-- respond_guardian_consent, _guardian_sharing_state e os corpos de authorize_adult_sharing / get_my_sharing_authorization.
-- Dados: guardian_consent_requests nunca foi alterada. Pedidos migrados (text_version 'legacy-consent-v1') que o responsável
-- respondeu PELA PÁGINA NOVA depois da migration são devolvidos ao estado antigo (confirmed/revoked + elegibilidade guardian_consent)
-- ANTES de serem removidos do modelo novo, para que nenhuma decisão do responsável se perca. Pedidos criados só no modelo novo
-- (sem linha em guardian_consent_requests) não existem no modelo antigo e são descartados.
do $$ begin
  if to_regprocedure('essay_ai_gate(uuid)') is not null then raise exception 'desfaça 20270102000100 antes de 20270101000200'; end if;
end $$;

-- 1. Devolve ao modelo antigo as decisões tomadas pela página nova sobre pedidos migrados ---------------------------------------
with ch as (
  update guardian_consent_requests o set
    status = case when g.granted then 'confirmed' else 'revoked' end,
    responded_at = g.recorded_at
  from (select distinct on (request_id) request_id, granted, recorded_at from guardian_grants
         where scope = 'share' and request_id is not null order by request_id, id desc) g
  where g.request_id = o.id and o.status in ('pending', 'confirmed', 'revoked')
    and (case when g.granted then 'confirmed' else 'revoked' end) <> o.status
    and exists (select 1 from guardian_requests r where r.id = o.id and r.text_version = 'legacy-consent-v1')
  returning o.id, o.student_id, o.status
)
insert into study_sharing_eligibility (user_id, status, method, verified_at, verified_by, note)
select student_id, case when status = 'confirmed' then 'verified' else 'revoked' end, 'guardian_consent', now(), null,
       'guardian e-mail token ' || id::text from ch
on conflict (user_id) do update set status = excluded.status, method = excluded.method, verified_at = now(), note = excluded.note
  where study_sharing_eligibility.method = 'guardian_consent';
-- Pedido antigo pendente em que o responsável concedeu SÓ o uso (sem compartilhar): no modelo antigo equivale a recusado.
update guardian_consent_requests o set status = 'declined', responded_at = r.granted_at
from guardian_requests r
where r.id = o.id and r.text_version = 'legacy-consent-v1' and r.status = 'granted' and o.status = 'pending'
  and not exists (select 1 from guardian_grants g where g.request_id = o.id and g.scope = 'share');

delete from guardian_grants where request_id in (select id from guardian_requests where text_version = 'legacy-consent-v1')
   or (text_version = 'legacy-consent-v1');
delete from guardian_requests where text_version = 'legacy-consent-v1';

-- 2. Funções do modelo anterior ---------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.authorize_adult_sharing(p_version text DEFAULT 'self-v1'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if coalesce((select age_band from user_age_declarations where user_id = auth.uid()), '') <> 'adult' then
    raise exception 'adult declaration required; minors need guardian authorization' using errcode = 'P0053';
  end if;
  insert into study_sharing_eligibility (user_id, status, method, verified_at, note)
  values (auth.uid(), 'verified', 'self_declared_adult', now(), 'adult self authorization')
  on conflict (user_id) do update set status = 'verified', method = 'self_declared_adult', verified_at = now(),
    note = excluded.note
    where study_sharing_eligibility.status <> 'verified';  -- não rebaixa verificação do admin ou do responsável
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), true, left(coalesce(p_version, 'self-v1'), 40), false, false);
end $function$;

CREATE OR REPLACE FUNCTION public.get_my_sharing_authorization()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object(
    'age_band', (select age_band from user_age_declarations where user_id = auth.uid()),
    'eligible', coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false),
    'method', (select method from study_sharing_eligibility where user_id = auth.uid() and status = 'verified'),
    'granted', coalesce((select granted from study_sharing_consents where user_id = auth.uid() order by id desc limit 1), false),
    'shares', _student_shares(auth.uid()),
    'has_partner', exists (select 1 from partner_links where student_id = auth.uid()),
    'pending', (select jsonb_build_object('email_masked', left(split_part(g.guardian_email, '@', 1), 2) || '***@' || split_part(g.guardian_email, '@', 2),
                  'expires_at', g.expires_at)
                from guardian_consent_requests g where g.student_id = auth.uid() and g.status = 'pending' and g.expires_at > now()))
  where auth.uid() is not null;
$function$;

CREATE OR REPLACE FUNCTION public.service_create_guardian_request(p_student uuid, p_band text, p_email text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_email text := lower(btrim(coalesce(p_email, ''))); v_tok text; v_old text;
begin
  if p_band not in ('under_13', '13_15', '16_17') then raise exception 'invalid age band' using errcode = 'P0053'; end if;
  if v_email !~ '^[^@\s]{1,64}@[^@\s]+\.[^@\s]+$' or char_length(v_email) > 254 then
    raise exception 'invalid guardian email' using errcode = 'P0058'; end if;
  if exists (select 1 from auth.users where id = p_student and lower(email) = v_email) then
    raise exception 'guardian email must differ from the student email' using errcode = 'P0058'; end if;
  perform pg_advisory_xact_lock(hashtextextended('guardian:' || p_student::text, 0));
  if (select count(*) from guardian_consent_requests where student_id = p_student and requested_at > now() - interval '24 hours') >= 5 then
    raise exception 'too many requests' using errcode = 'P0059'; end if;
  -- Faixa declarada (mesma regra de set_my_age_band; só vai de adulto para menor, nunca o contrário).
  select age_band into v_old from user_age_declarations where user_id = p_student;
  insert into user_age_declarations (user_id, age_band) values (p_student, p_band)
  on conflict (user_id) do update set age_band = excluded.age_band, declared_at = now();
  if coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and coalesce(v_old, 'adult') = 'adult' then
    insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
    values (p_student, false, 'auto-minor', true, false, 'age_declaration');
  end if;
  update guardian_consent_requests set status = 'superseded', responded_at = now() where student_id = p_student and status = 'pending';
  v_tok := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  insert into guardian_consent_requests (student_id, guardian_email, token_hash) values (p_student, v_email, _sha256_hex(v_tok));
  return v_tok;
end $function$;

CREATE OR REPLACE FUNCTION public.peek_guardian_consent(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r guardian_consent_requests%rowtype;
begin
  select * into r from guardian_consent_requests where token_hash = _sha256_hex(coalesce(p_token, ''));
  if not found then return jsonb_build_object('status', 'invalid'); end if;
  return jsonb_build_object(
    'status', case when r.status = 'pending' and r.expires_at < now() then 'expired' else r.status end,
    'student_name', left(split_part(btrim(coalesce((select name from profiles where id = r.student_id), '')), ' ', 1), 40),
    'expires_at', r.expires_at);
end $function$;

CREATE OR REPLACE FUNCTION public._guardian_sharing_state(r guardian_consent_requests, p_on boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  insert into study_sharing_eligibility (user_id, status, method, verified_at, verified_by, note)
  values (r.student_id, case when p_on then 'verified' else 'revoked' end, 'guardian_consent', now(), null,
          'guardian e-mail token ' || r.id::text)
  on conflict (user_id) do update set status = excluded.status, method = excluded.method, verified_at = now(),
    verified_by = null, note = excluded.note;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
  values (r.student_id, p_on, case when p_on then 'guardian-v1' else 'guardian-revoked' end, true, p_on, 'app');
end $function$;

CREATE OR REPLACE FUNCTION public.respond_guardian_consent(p_token text, p_accept boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r guardian_consent_requests%rowtype;
begin
  select * into r from guardian_consent_requests where token_hash = _sha256_hex(coalesce(p_token, '')) for update;
  if not found then return jsonb_build_object('status', 'invalid'); end if;
  if r.status = 'pending' then
    if r.expires_at < now() then
      update guardian_consent_requests set status = 'expired', responded_at = now() where id = r.id;
      return jsonb_build_object('status', 'expired');
    end if;
    if p_accept then
      -- Só vale se o aluno ainda é menor (a faixa não volta a adulto sozinha) e o pedido segue sendo o vigente.
      if coalesce((select age_band = 'adult' from user_age_declarations where user_id = r.student_id), true) then
        update guardian_consent_requests set status = 'superseded', responded_at = now() where id = r.id;
        return jsonb_build_object('status', 'superseded');
      end if;
      update guardian_consent_requests set status = 'confirmed', responded_at = now() where id = r.id;
      perform _guardian_sharing_state(r, true);
      perform audit_event('guardian_consent.confirm', 'user', r.student_id::text, null, jsonb_build_object('request', r.id), null);
      return jsonb_build_object('status', 'confirmed');
    end if;
    update guardian_consent_requests set status = 'declined', responded_at = now() where id = r.id;
    return jsonb_build_object('status', 'declined');
  elsif r.status = 'confirmed' then
    if p_accept then return jsonb_build_object('status', 'already'); end if;
    update guardian_consent_requests set status = 'revoked', responded_at = now() where id = r.id;
    perform _guardian_sharing_state(r, false);
    perform audit_event('guardian_consent.revoke', 'user', r.student_id::text, null, jsonb_build_object('request', r.id), null);
    return jsonb_build_object('status', 'revoked');
  end if;
  return jsonb_build_object('status', r.status);
end $function$;

comment on table guardian_consent_requests is null;
select app_grant_functions(array['_guardian_sharing_state', 'service_create_guardian_request'], array[]::text[]);
select app_grant_functions(array['peek_guardian_consent', 'respond_guardian_consent'], array['anon', 'authenticated']);
select app_grant_functions(array['authorize_adult_sharing', 'get_my_sharing_authorization'], array['authenticated']);
notify pgrst, 'reload schema';
