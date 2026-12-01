-- Autorização do acompanhamento acadêmico pelo professor, de fato funcional para TODAS as idades (decisão do dono, 01/12/2026).
-- Antes: a elegibilidade só nascia por revisão manual do admin e o app não tinha nenhuma tela para autorizar.
-- Agora:
--  * Adulto: declara a faixa (set_my_age_band('adult')) e chama authorize_adult_sharing -> elegibilidade 'self_declared_adult' + consentimento.
--  * Menor: o app chama a Edge Function guardian-consent-request, que usa service_create_guardian_request (só service_role)
--    para gerar um token (256 bits; só o hash fica no banco) e envia o link ao e-mail do RESPONSÁVEL. O token NUNCA volta ao menor.
--    O responsável abre /responsavel?t=..., vê o nome do aluno e confirma/recusa (respond_guardian_consent, sem login, sem CAPTCHA).
--    Confirmar grava elegibilidade method='guardian_consent' + consentimento concedido (guardian_consent=true); o link também
--    permite REVOGAR depois. Validade do pedido: 7 dias; no máximo 5 pedidos por aluno em 24 h; 1 pedido pendente por vez.
-- Sem serviço pago e sem restrição de idade. Rollback: supabase/rollbacks/20261231000200_guardian_consent.down.sql

alter table study_sharing_eligibility drop constraint if exists study_sharing_eligibility_method_check;
alter table study_sharing_eligibility add constraint study_sharing_eligibility_method_check
  check (method in ('admin_review', 'platform_age_signal', 'guardian_consent', 'self_declared_adult'));

create table if not exists guardian_consent_requests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users (id) on delete cascade,
  guardian_email text not null check (char_length(guardian_email) <= 254),
  token_hash text not null unique,
  status text not null default 'pending' check (status in ('pending', 'confirmed', 'declined', 'revoked', 'expired', 'superseded')),
  requested_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days',
  responded_at timestamptz
);
create unique index if not exists guardian_consent_one_pending on guardian_consent_requests (student_id) where status = 'pending';
create index if not exists guardian_consent_student_idx on guardian_consent_requests (student_id, requested_at desc);
select app_lock_tables(array['guardian_consent_requests']);

create or replace function _sha256_hex(p text) returns text language sql immutable set search_path = public, pg_temp as $$
  select encode(sha256(convert_to(p, 'utf8')), 'hex');
$$;

-- Só service_role (Edge Function, que valida o JWT do aluno). Devolve o token em claro UMA vez.
create or replace function service_create_guardian_request(p_student uuid, p_band text, p_email text) returns text
language plpgsql security definer set search_path = public, pg_temp as $$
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
end $$;

-- Pré-visualização para a página do responsável (sem login). Só quem tem o token vê algo; nome = primeiro nome.
create or replace function peek_guardian_consent(p_token text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r guardian_consent_requests%rowtype;
begin
  select * into r from guardian_consent_requests where token_hash = _sha256_hex(coalesce(p_token, ''));
  if not found then return jsonb_build_object('status', 'invalid'); end if;
  return jsonb_build_object(
    'status', case when r.status = 'pending' and r.expires_at < now() then 'expired' else r.status end,
    'student_name', left(split_part(btrim(coalesce((select name from profiles where id = r.student_id), '')), ' ', 1), 40),
    'expires_at', r.expires_at);
end $$;

create or replace function _guardian_sharing_state(r guardian_consent_requests, p_on boolean) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into study_sharing_eligibility (user_id, status, method, verified_at, verified_by, note)
  values (r.student_id, case when p_on then 'verified' else 'revoked' end, 'guardian_consent', now(), null,
          'guardian e-mail token ' || r.id::text)
  on conflict (user_id) do update set status = excluded.status, method = excluded.method, verified_at = now(),
    verified_by = null, note = excluded.note;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
  values (r.student_id, p_on, case when p_on then 'guardian-v1' else 'guardian-revoked' end, true, p_on, 'app');
end $$;

-- Confirma/recusa (pendente) ou REVOGA (já confirmado, mesmo link). Idempotente e serializado por linha.
create or replace function respond_guardian_consent(p_token text, p_accept boolean) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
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
end $$;

-- Adulto: a própria autorização (declaração de faixa 'adult' + consentimento).
create or replace function authorize_adult_sharing(p_version text default 'self-v1') returns void
language plpgsql security definer set search_path = public, pg_temp as $$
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
end $$;

-- Estado para a tela do aluno (nunca devolve o e-mail do responsável por inteiro).
create or replace function get_my_sharing_authorization() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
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
$$;

select app_grant_functions(array['_sha256_hex', '_guardian_sharing_state', 'service_create_guardian_request'], array[]::text[]);
select app_grant_functions(array['peek_guardian_consent', 'respond_guardian_consent'], array['anon', 'authenticated']);
select app_grant_functions(array['authorize_adult_sharing', 'get_my_sharing_authorization'], array['authenticated']);
notify pgrst, 'reload schema';
