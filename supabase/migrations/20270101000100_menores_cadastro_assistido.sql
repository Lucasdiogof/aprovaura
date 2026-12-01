-- 1.3.1 — Adequação para menores: tela neutra de idade + cadastro assistido pelo responsável.
-- Decisões (docs/release/FAMILIAS_REQUISITOS_OFICIAIS.md, docs/release/ADEQUACAO_MENORES_1_3_1.md):
--  * o app NÃO proíbe nenhuma idade; abaixo de `use_guardian_below` (padrão 16) o USO depende de autorização do responsável
--    (<12: LGPD art. 14 §1; 12–15: recomendação/melhor interesse, ajustável em age_policy sem nova migration);
--  * compartilhar desempenho com professor é OUTRA autorização (escopo 'share'), exigida do responsável abaixo de
--    `share_guardian_below` (padrão 18); cada escopo é revogável individualmente;
--  * guardamos só a data de nascimento (necessária p/ saber quando a restrição termina), sem documento nem biometria;
--  * o portão fica no servidor (app_pre_request), independente do modelo comercial ligado/desligado;
--  * contas EXISTENTES sem data seguem como estão (o app pede a data no próximo login; nada é bloqueado de imediato).
--    Só quem for criado a partir de age_policy.unknown_blocked_since (definido pelo administrador na ativação) e não
--    informar a data fica em 'age_required'. Nenhuma exclusão automática de contas.
--  * o token do responsável só existe no e-mail (aqui só o hash); quem chama as funções guardian_* é a Edge Function
--    `guardian-authorization` (service role). Autorização é de uso único; revogar/excluir pelo mesmo link segue válido.
--  * os limiares 16 (uso), 18 (compartilhamento) e 18 (IA) são PROVISÓRIOS e configuráveis em age_policy (admin_set_age_policy);
--    não são apresentados como exigência legal universal.
-- Rollback: supabase/rollbacks/20270101000100_menores_cadastro_assistido.down.sql (restaura as funções anteriores)

-- 1. Política (singleton) e dados -----------------------------------------------------------------------------------
create table if not exists age_policy (
  id boolean primary key default true check (id),
  use_guardian_below integer not null default 16 check (use_guardian_below between 0 and 18),
  share_guardian_below integer not null default 18 check (share_guardian_below between 0 and 18),
  ai_guardian_below integer not null default 18 check (ai_guardian_below between 0 and 18),   -- IA de redação (provedor externo)
  unknown_blocked_since timestamptz,                       -- null = ninguém é barrado por falta de data (transição)
  guardian_text_version text not null default 'g1',
  request_ttl_days integer not null default 7 check (request_ttl_days between 1 and 30),
  updated_at timestamptz not null default now()
);
insert into age_policy (id) values (true) on conflict do nothing;

create table if not exists user_birth (
  user_id uuid primary key references auth.users (id) on delete cascade,
  birth_date date not null,
  recorded_at timestamptz not null default now()
);

create table if not exists guardian_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  token_hash text not null unique,
  guardian_email text,                       -- apagado ao expirar/revogar; some junto com a conta
  email_hash text not null,
  want_share boolean not null default false,
  status text not null default 'pending' check (status in ('pending', 'granted', 'expired', 'superseded')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  granted_at timestamptz,
  text_version text,
  ip_hash text
);
create index if not exists guardian_requests_user_idx on guardian_requests (user_id, created_at desc);
create index if not exists guardian_requests_email_idx on guardian_requests (email_hash, created_at desc);
-- Um único pedido pendente por conta (serializa pedidos/reenvios concorrentes; o 2º cai em 23505 e a função o trata).
create unique index if not exists guardian_requests_one_pending on guardian_requests (user_id) where status = 'pending';

-- Proteção contra abuso (gratuita, sem serviço externo): contador por janela. Guarda SÓ hashes/ids opacos (IP já vem com
-- HMAC do Edge, token = sha256, conta = uuid) e kind; nenhum dado novo da pessoa. Linhas com mais de 2 dias são descartadas.
create table if not exists guardian_rate_events (
  id bigint generated always as identity primary key,
  kind text not null,
  key_hash text not null,
  at timestamptz not null default now()
);
create index if not exists guardian_rate_events_idx on guardian_rate_events (kind, key_hash, at desc);

-- Histórico de autorizações (último registro por escopo vale). Escopos: use (usar o app) | share (dados com professor) | ai (enviar a
-- redação a provedor externo de IA).
create table if not exists guardian_grants (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  scope text not null check (scope in ('use', 'share', 'ai')),
  granted boolean not null,
  request_id uuid,
  text_version text not null,
  method text not null default 'guardian_email_link',
  ip_hash text,
  recorded_at timestamptz not null default now()
);
create index if not exists guardian_grants_user_idx on guardian_grants (user_id, scope, id desc);
create or replace function _guardian_grants_no_update() returns trigger language plpgsql set search_path = public, pg_temp as $$
begin raise exception 'guardian_grants is append-only' using errcode = 'P0011'; end $$;
drop trigger if exists guardian_grants_no_update on guardian_grants;
create trigger guardian_grants_no_update before update on guardian_grants
  for each row execute function _guardian_grants_no_update();

-- Correção: o histórico de consentimentos é append-only, mas a EXCLUSÃO DA CONTA (cascata de auth.users) precisa poder
-- apagá-lo (LGPD / App Store 5.1.1(v)); com forbid_mutation a exclusão de quem já usou o compartilhamento falhava.
create or replace function _sharing_consents_guard() returns trigger language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' and not exists (select 1 from auth.users where id = old.user_id) then return old; end if;
  raise exception '% is append-only', tg_table_name using errcode = 'P0011';
end $$;
drop trigger if exists study_sharing_consents_immutable on study_sharing_consents;
create trigger study_sharing_consents_immutable before update or delete on study_sharing_consents
  for each row execute function _sharing_consents_guard();

select app_lock_tables(array['age_policy', 'user_birth', 'guardian_requests', 'guardian_grants', 'guardian_rate_events']);

-- 2. Cálculos de idade ----------------------------------------------------------------------------------------------
create or replace function _age_years(p_birth date) returns integer language sql stable set search_path = public, pg_temp as $$
  select extract(year from age((now() at time zone 'America/Sao_Paulo')::date, p_birth))::integer;
$$;

create or replace function _guardian_scope_ok(p_user uuid, p_scope text) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from guardian_grants where user_id = p_user and scope = p_scope order by id desc limit 1), false);
$$;

-- null = liberado; 'age_required' | 'guardian_required' = bloqueado (com a razão).
create or replace function _age_blocked(p_user uuid) returns text
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pol age_policy%rowtype; v_birth date; v_created timestamptz;
begin
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = p_user;
  if v_birth is null then
    if v_pol.unknown_blocked_since is null then return null; end if;
    select created_at into v_created from auth.users where id = p_user;
    if v_created is null or v_created < v_pol.unknown_blocked_since then return null; end if;
    if is_admin(p_user) or partner_user_active(p_user) then return null; end if;
    return 'age_required';
  end if;
  if _age_years(v_birth) < v_pol.use_guardian_below and not _guardian_scope_ok(p_user, 'use') then
    return 'guardian_required';
  end if;
  return null;
end $$;

-- Elegibilidade para compartilhar com professor. Menor (data conhecida) => autorização do responsável (escopo share).
-- Demais casos mantêm a regra anterior (verificação administrativa/sinal de plataforma; autodeclaração não basta).
create or replace function _share_eligible(p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_birth date; v_pol age_policy%rowtype;
begin
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = p_user;
  if v_birth is not null and _age_years(v_birth) < v_pol.share_guardian_below then
    return _guardian_scope_ok(p_user, 'share')
       and (_age_years(v_birth) >= v_pol.use_guardian_below or _guardian_scope_ok(p_user, 'use'));
  end if;
  -- Sem data de nascimento (conta antiga): regra vigente de 20261229 — elegibilidade verificada (admin, adulto
  -- autodeclarado ou autorização do responsável pelo fluxo antigo, method 'guardian_consent'); declaração de menor
  -- sem esse método não compartilha.
  return coalesce((select status = 'verified' from study_sharing_eligibility where user_id = p_user), false)
     and coalesce((select a.age_band = 'adult' or e.method = 'guardian_consent'
                     from user_age_declarations a, study_sharing_eligibility e
                    where a.user_id = p_user and e.user_id = p_user), true);
end $$;

create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and _share_eligible(p_student);
$$;

-- 3. Cliente: data de nascimento e situação ------------------------------------------------------------------------
create or replace function set_my_birth_date(p_date date) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_old date; v_age integer; v_band text;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_date is null or p_date > (now() at time zone 'America/Sao_Paulo')::date or p_date < date '1900-01-01' then
    raise exception 'invalid birth date' using errcode = 'P0053';
  end if;
  select birth_date into v_old from user_birth where user_id = v_uid;
  -- Corrigir para MAIS NOVO é livre; ficar mais velho depois de informado exige revisão do suporte (evita burlar o portão).
  if v_old is not null and p_date < v_old and _age_years(v_old) < 18 then
    raise exception 'birth date change requires review' using errcode = 'P0054';
  end if;
  insert into user_birth (user_id, birth_date) values (v_uid, p_date)
  on conflict (user_id) do update set birth_date = excluded.birth_date, recorded_at = now();
  v_age := _age_years(p_date);
  v_band := case when v_age < 13 then 'under_13' when v_age < 16 then '13_15' when v_age < 18 then '16_17' else 'adult' end;
  insert into user_age_declarations (user_id, age_band) values (v_uid, v_band)
  on conflict (user_id) do update set age_band = excluded.age_band, declared_at = now();
  -- Compartilhamento antes ativo deixa de valer se a pessoa passou a ser menor sem autorização do responsável.
  if not _share_eligible(v_uid) and coalesce((select granted from study_sharing_consents
       where user_id = v_uid order by id desc limit 1), false) then
    insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
    values (v_uid, false, 'auto-minor', v_age < 18, false, 'age_declaration');
  end if;
  begin perform maybe_grant_trial(v_uid); exception when others then null; end;
end $$;

create or replace function get_my_age_status() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_pol age_policy%rowtype; v_birth date; v_age integer; r guardian_requests%rowtype;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = v_uid;
  v_age := case when v_birth is null then null else _age_years(v_birth) end;
  select * into r from guardian_requests where user_id = v_uid order by created_at desc limit 1;
  return jsonb_build_object(
    'known', v_birth is not null,
    'minor', v_age is not null and v_age < 18,
    'needs_use', v_age is not null and v_age < v_pol.use_guardian_below,
    'use_granted', _guardian_scope_ok(v_uid, 'use'),
    'needs_share', v_age is not null and v_age < v_pol.share_guardian_below,
    'share_granted', _guardian_scope_ok(v_uid, 'share'),
    'needs_ai', v_age is not null and v_age < v_pol.ai_guardian_below,
    'ai_granted', _guardian_scope_ok(v_uid, 'ai'),
    'blocked', _age_blocked(v_uid),
    'request', case when r.id is null then null else jsonb_build_object(
      'status', case when r.status = 'pending' and r.expires_at < now() then 'expired' else r.status end,
      'expires_at', r.expires_at, 'want_share', r.want_share) end);
end $$;

-- 4. Funções da Edge Function (service role) ------------------------------------------------------------------------
-- Token: 64 hex (256 bits). Qualquer outro formato é inválido sem nem consultar o banco (entrada validada na borda de confiança).
create or replace function _guardian_hash(p_token text) returns text
language sql immutable set search_path = public, extensions, pg_temp as $$
  select case when p_token ~ '^[0-9a-f]{64}$' then encode(digest(p_token, 'sha256'), 'hex') end;
$$;

-- true = dentro do limite (e registra o evento); false = estourou (não registra: o bloqueio não se prolonga sozinho).
-- Serializado por chave para que rajadas concorrentes não passem do teto.
create or replace function _guardian_rate_hit(p_kind text, p_key text, p_limit integer, p_window interval) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_n integer;
begin
  if p_key is null then return true; end if;
  perform pg_advisory_xact_lock(hashtextextended('grate:' || p_kind || ':' || p_key, 0));
  select count(*) into v_n from guardian_rate_events where kind = p_kind and key_hash = p_key and at > now() - p_window;
  if v_n >= p_limit then return false; end if;
  insert into guardian_rate_events (kind, key_hash) values (p_kind, p_key);
  if random() < 0.02 then delete from guardian_rate_events where at < now() - interval '2 days'; end if;
  return true;
end $$;

-- Rota PÚBLICA do token (status/decide/set_scope/delete). Chamada pela Edge ANTES de qualquer ação. Devolve 'ok' | 'limited'.
--   * por IP (hash com HMAC no Edge): 120 chamadas / 10 min;  * por token: 60 / 10 min;
--   * por IP: 10 tentativas com token inexistente / 15 min (varredura) — depois disso tudo daquele IP é 'limited'.
-- Resposta idêntica para token inexistente e existente (a Edge só devolve 429 quando limitado). Sem dado novo guardado.
create or replace function guardian_public_check(p_ip_hash text, p_token text) returns text
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_ip text := case when p_ip_hash ~ '^[0-9a-f]{16,64}$' then p_ip_hash else 'noip' end; v_h text := _guardian_hash(p_token);
begin
  if (select count(*) from guardian_rate_events where kind = 'pub_miss' and key_hash = v_ip and at > now() - interval '15 minutes') >= 10 then
    return 'limited';
  end if;
  if not _guardian_rate_hit('pub_ip', v_ip, case when v_ip = 'noip' then 600 else 120 end, interval '10 minutes') then return 'limited'; end if;
  if v_h is null or not exists (select 1 from guardian_requests where token_hash = v_h) then
    insert into guardian_rate_events (kind, key_hash) values ('pub_miss', v_ip);
    return 'ok';
  end if;
  if not _guardian_rate_hit('pub_tok', v_h, 60, interval '10 minutes') then return 'limited'; end if;
  return 'ok';
end $$;

create or replace function guardian_create_request(p_user uuid, p_email text, p_want_share boolean, p_ip_hash text default null)
returns text language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_pol age_policy%rowtype; v_birth date; v_email text := lower(btrim(coalesce(p_email, ''))); v_token text; v_h text; v_own text;
        v_ip text := case when p_ip_hash ~ '^[0-9a-f]{16,64}$' then p_ip_hash end;
begin
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = p_user;
  if v_birth is null then raise exception 'birth date required' using errcode = 'P0053'; end if;
  if _age_years(v_birth) >= greatest(v_pol.use_guardian_below, v_pol.share_guardian_below, v_pol.ai_guardian_below) then
    raise exception 'guardian not applicable' using errcode = 'P0072';
  end if;
  if v_email !~ '^[^@\s]{1,64}@[^@\s]+\.[^@\s]+$' or length(v_email) > 254 then
    raise exception 'invalid guardian email' using errcode = 'P0073';
  end if;
  select lower(email) into v_own from auth.users where id = p_user;
  if v_own = v_email then raise exception 'guardian email must differ' using errcode = 'P0073'; end if;
  v_h := encode(digest(v_email, 'sha256'), 'hex');
  -- Pedidos/reenvios concorrentes da mesma conta se serializam aqui (o 2º enxerga o 1º e cai no limite de 5 min).
  perform pg_advisory_xact_lock(hashtextextended('guardian:' || p_user::text, 0));
  -- Limites: reenvio (1 a cada 5 min por conta), 5/24h por conta, 5/24h por DESTINO (e-mail), 20/24h por IP.
  if exists (select 1 from guardian_requests where user_id = p_user and created_at > now() - interval '5 minutes')
     or (select count(*) from guardian_requests where user_id = p_user and created_at > now() - interval '24 hours') >= 5
     or (select count(*) from guardian_requests where email_hash = v_h and created_at > now() - interval '24 hours') >= 5
     or not _guardian_rate_hit('req_ip', v_ip, 20, interval '24 hours') then
    raise exception 'too many requests' using errcode = 'P0074';
  end if;
  -- Minimização: pedidos vencidos perdem o e-mail do responsável.
  update guardian_requests set status = 'expired', guardian_email = null where status = 'pending' and expires_at < now();
  update guardian_requests set status = 'superseded', guardian_email = null where user_id = p_user and status = 'pending';
  v_token := encode(gen_random_bytes(32), 'hex');
  insert into guardian_requests (user_id, token_hash, guardian_email, email_hash, want_share, expires_at, text_version, ip_hash)
  values (p_user, encode(digest(v_token, 'sha256'), 'hex'), v_email, v_h, coalesce(p_want_share, false),
          now() + make_interval(days => v_pol.request_ttl_days), v_pol.guardian_text_version, v_ip);
  perform audit_event('guardian.request', 'user', p_user::text, null, jsonb_build_object('want_share', coalesce(p_want_share, false)), null);
  return v_token;
end $$;

create or replace function _guardian_req(p_token text) returns guardian_requests
language sql stable security definer set search_path = public, extensions, pg_temp as $$
  select * from guardian_requests where token_hash = _guardian_hash(p_token);
$$;

create or replace function guardian_status(p_token text) returns jsonb
language plpgsql stable security definer set search_path = public, extensions, pg_temp as $$
declare r guardian_requests%rowtype; v_state text; v_pol age_policy%rowtype; v_age integer; v_name text; v_mail text;
begin
  r := _guardian_req(p_token);
  if r.id is null or r.status = 'superseded' then return jsonb_build_object('state', 'invalid'); end if;
  v_state := case when r.status = 'pending' and r.expires_at < now() then 'expired' else r.status end;
  if v_state = 'expired' then return jsonb_build_object('state', 'expired'); end if;
  select * into v_pol from age_policy;
  select _age_years(birth_date) into v_age from user_birth where user_id = r.user_id;
  select split_part(btrim(coalesce(p.name, '')), ' ', 1) into v_name from profiles p where p.id = r.user_id;
  select regexp_replace(email, '^(.).*(@.).*(\..+)$', '\1***\2***\3') into v_mail from auth.users where id = r.user_id;
  return jsonb_build_object('state', v_state, 'child_name', v_name, 'child_email_masked', v_mail,
    'needs_use', v_age < v_pol.use_guardian_below, 'needs_share', v_age < v_pol.share_guardian_below,
    'needs_ai', v_age < v_pol.ai_guardian_below,
    'want_share', r.want_share, 'use_granted', _guardian_scope_ok(r.user_id, 'use'),
    'share_granted', _guardian_scope_ok(r.user_id, 'share'), 'ai_granted', _guardian_scope_ok(r.user_id, 'ai'),
    'text_version', r.text_version, 'expires_at', r.expires_at);
end $$;

-- Primeira autorização: uso único (pending -> granted), serializada por linha (duplo clique/concorrência = 1 só efeito).
-- p_declared = o responsável declarou ser maior de 18 e responsável. p_ai = autoriza enviar a redação a provedor externo de IA.
create or replace function guardian_decide(p_token text, p_use boolean, p_share boolean, p_declared boolean,
                                           p_ip_hash text default null, p_ai boolean default false)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare r guardian_requests%rowtype; v_pol age_policy%rowtype; v_age integer;
        v_ip text := case when p_ip_hash ~ '^[0-9a-f]{16,64}$' then p_ip_hash end;
begin
  select * into r from guardian_requests where token_hash = _guardian_hash(p_token) for update;
  if r.id is null then raise exception 'invalid token' using errcode = 'P0075'; end if;
  if r.status <> 'pending' then raise exception 'token already used' using errcode = 'P0076'; end if;
  if r.expires_at < now() then raise exception 'token expired' using errcode = 'P0077'; end if;
  if p_declared is not true then raise exception 'declaration required' using errcode = 'P0078'; end if;
  select * into v_pol from age_policy;
  select _age_years(birth_date) into v_age from user_birth where user_id = r.user_id;
  if v_age >= greatest(v_pol.use_guardian_below, v_pol.share_guardian_below, v_pol.ai_guardian_below) then
    raise exception 'guardian not applicable' using errcode = 'P0072';   -- a pessoa já passou dos limiares desde o pedido
  end if;
  if v_age < v_pol.use_guardian_below and p_use is not true then
    raise exception 'use authorization required' using errcode = 'P0078';
  end if;
  update guardian_requests set status = 'granted', granted_at = now(), ip_hash = coalesce(v_ip, ip_hash) where id = r.id;
  if p_use is true then
    insert into guardian_grants (user_id, scope, granted, request_id, text_version, ip_hash)
    values (r.user_id, 'use', true, r.id, r.text_version, v_ip);
  end if;
  if p_share is true then
    insert into guardian_grants (user_id, scope, granted, request_id, text_version, ip_hash)
    values (r.user_id, 'share', true, r.id, r.text_version, v_ip);
  end if;
  if p_ai is true then
    insert into guardian_grants (user_id, scope, granted, request_id, text_version, ip_hash)
    values (r.user_id, 'ai', true, r.id, r.text_version, v_ip);
  end if;
  perform audit_event('guardian.decide', 'user', r.user_id::text, null,
    jsonb_build_object('use', p_use is true, 'share', p_share is true, 'ai', p_ai is true, 'request', r.id), null);
  begin perform maybe_grant_trial(r.user_id); exception when others then null; end;
  return guardian_status(p_token);
end $$;

-- Depois da primeira autorização: concede/revoga cada escopo individualmente (mesmo link). Revogar vale sempre; conceder, só se
-- a pessoa ainda estiver abaixo do limiar do escopo. Serializada por linha.
create or replace function guardian_set_scope(p_token text, p_scope text, p_granted boolean, p_ip_hash text default null)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare r guardian_requests%rowtype; v_pol age_policy%rowtype; v_age integer; v_lim integer;
        v_ip text := case when p_ip_hash ~ '^[0-9a-f]{16,64}$' then p_ip_hash end;
begin
  select * into r from guardian_requests where token_hash = _guardian_hash(p_token) for update;
  if r.id is null or r.status <> 'granted' then raise exception 'invalid token' using errcode = 'P0075'; end if;
  if p_scope is null or p_scope not in ('use', 'share', 'ai') then raise exception 'invalid scope' using errcode = 'P0079'; end if;
  if p_granted is true then
    select * into v_pol from age_policy;
    select _age_years(birth_date) into v_age from user_birth where user_id = r.user_id;
    v_lim := case p_scope when 'use' then v_pol.use_guardian_below when 'share' then v_pol.share_guardian_below else v_pol.ai_guardian_below end;
    if v_age >= v_lim then raise exception 'guardian not applicable' using errcode = 'P0072'; end if;
  end if;
  insert into guardian_grants (user_id, scope, granted, request_id, text_version, ip_hash)
  values (r.user_id, p_scope, coalesce(p_granted, false), r.id, r.text_version, v_ip);
  perform audit_event('guardian.scope', 'user', r.user_id::text, null,
    jsonb_build_object('scope', p_scope, 'granted', p_granted is true, 'request', r.id), null);
  if p_scope = 'share' and not coalesce(p_granted, false) and coalesce((select granted from study_sharing_consents
       where user_id = r.user_id order by id desc limit 1), false) then
    insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
    values (r.user_id, false, 'guardian-revoked', true, false, 'age_declaration');
  end if;
  -- Contas antigas (sem data) tinham a autorização do responsável como elegibilidade 'guardian_consent': revogar o escopo a derruba.
  if p_scope = 'share' and not coalesce(p_granted, false) then
    update study_sharing_eligibility set status = 'revoked', verified_at = now(), note = 'guardian revoked'
     where user_id = r.user_id and method = 'guardian_consent' and status = 'verified';
  end if;
  if p_scope = 'use' and coalesce(p_granted, false) then
    begin perform maybe_grant_trial(r.user_id); exception when others then null; end;
  end if;
  return guardian_status(p_token);
end $$;

-- Exclusão pelo responsável: devolve o id da conta (a Edge Function revoga Apple e remove o usuário).
create or replace function guardian_account_for_delete(p_token text) returns uuid
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare r guardian_requests%rowtype;
begin
  r := _guardian_req(p_token);
  if r.id is null or r.status not in ('pending', 'granted') or (r.status = 'pending' and r.expires_at < now()) then
    raise exception 'invalid token' using errcode = 'P0075';
  end if;
  perform audit_event('guardian.delete_account', 'guardian_request', r.id::text, null, null, 'requested by guardian link');
  return r.user_id;
end $$;

create or replace function guardian_email_for(p_token text) returns text
language sql stable security definer set search_path = public, extensions, pg_temp as $$
  select guardian_email from guardian_requests where token_hash = _guardian_hash(p_token) and status in ('pending', 'granted');
$$;

-- Cancela um pedido que não pôde ser enviado (e-mail não saiu).
create or replace function guardian_cancel_request(p_token text) returns void
language sql security definer set search_path = public, extensions, pg_temp as $$
  update guardian_requests set status = 'superseded', guardian_email = null
   where token_hash = _guardian_hash(p_token) and status = 'pending';
$$;

-- 5. Administração: política e ativação -----------------------------------------------------------------------------
create or replace function admin_set_age_policy(p_patch jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_before jsonb;
begin
  perform require_admin();
  select to_jsonb(a) into v_before from age_policy a;
  update age_policy set
    use_guardian_below = coalesce((p_patch->>'use_guardian_below')::integer, use_guardian_below),
    share_guardian_below = coalesce((p_patch->>'share_guardian_below')::integer, share_guardian_below),
    ai_guardian_below = coalesce((p_patch->>'ai_guardian_below')::integer, ai_guardian_below),
    unknown_blocked_since = case when p_patch ? 'unknown_blocked_since'
      then nullif(p_patch->>'unknown_blocked_since', '')::timestamptz else unknown_blocked_since end,
    guardian_text_version = coalesce(p_patch->>'guardian_text_version', guardian_text_version),
    request_ttl_days = coalesce((p_patch->>'request_ttl_days')::integer, request_ttl_days),
    updated_at = now();
  perform audit_event('age_policy.update', 'age_policy', 'singleton', v_before, (select to_jsonb(a) from age_policy a), null);
end $$;

-- 6. Compartilhamento: usa a elegibilidade nova ---------------------------------------------------------------------
create or replace function set_study_sharing(
  p_granted boolean, p_version text, p_declared_minor boolean default false,
  p_guardian_consent boolean default false
) returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_birth date; v_band text; v_minor boolean; v_guardian boolean;
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not _share_eligible(auth.uid()) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  select birth_date into v_birth from user_birth where user_id = auth.uid();
  select age_band into v_band from user_age_declarations where user_id = auth.uid();
  -- Parâmetros de menor/responsável vindos do cliente NÃO valem: a elegibilidade é a registrada no servidor.
  -- Menor = faixa de menor E (sem data ou ainda abaixo do limiar de compartilhamento): a faixa fica velha quando a pessoa faz 18.
  v_minor := coalesce(v_band <> 'adult', false)
             and not (v_birth is not null and _age_years(v_birth) >= (select share_guardian_below from age_policy));
  -- Base do responsável: escopo 'share' (cadastro assistido) OU elegibilidade 'guardian_consent' (fluxo anterior, conta sem data).
  v_guardian := p_granted and v_minor and (_guardian_scope_ok(auth.uid(), 'share')
    or exists (select 1 from study_sharing_eligibility where user_id = auth.uid() and status = 'verified' and method = 'guardian_consent'));
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40), v_minor, v_guardian);
end $$;

create or replace function get_study_sharing() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('granted', c.granted, 'version', c.consent_version,
      'declared_minor', c.declared_minor, 'guardian_consent', c.guardian_consent, 'recorded_at', c.recorded_at,
      'eligible', _share_eligible(auth.uid()),
      'needs_guardian', coalesce((select _age_years(birth_date) < (select share_guardian_below from age_policy)
                                   from user_birth where user_id = auth.uid()), false))
    from study_sharing_consents c where c.user_id = auth.uid() order by c.id desc limit 1),
    jsonb_build_object('granted', false, 'eligible', _share_eligible(auth.uid()),
      'needs_guardian', coalesce((select _age_years(birth_date) < (select share_guardian_below from age_policy)
                                   from user_birth where user_id = auth.uid()), false)))
  where auth.uid() is not null;
$$;

-- 7. Teste grátis só começa depois de a exigência de idade estar cumprida -------------------------------------------
create or replace function maybe_grant_trial(p_user uuid) returns void
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_cfg commercial_config%rowtype; u record; v_ver timestamptz; v_end timestamptz; v_hashes text[]; v_key text; v_start timestamptz;
begin
  select * into v_cfg from commercial_config;
  if v_cfg.launch_marker is null then return; end if;
  if social_signup_pending(p_user) then return; end if;   -- cadastro social incompleto não ganha teste
  if _age_blocked(p_user) is not null then return; end if; -- menor sem autorização / idade pendente: sem teste ainda
  select id, email, created_at into u from auth.users where id = p_user;
  if not found then return; end if;
  v_hashes := _trial_identity_hashes(p_user);
  if u.email is null and cardinality(v_hashes) = 0 then return; end if;
  select verified_at into v_ver from email_verifications
   where user_id = p_user and method in ('otp', 'google', 'apple');
  if v_ver is null then return; end if;
  if u.created_at < v_cfg.launch_marker then return; end if;
  if is_admin(p_user) or partner_user_active(p_user) then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('trial:' || p_user::text, 0));
  if cardinality(v_hashes) > 0 and exists (select 1 from trial_identity_grants where identity_hash = any (v_hashes)) then
    return;
  end if;
  v_key := coalesce(u.email, v_hashes[1]);
  -- As 72h contam a partir do momento em que o acesso foi realmente liberado (data informada / responsável autorizou).
  v_start := greatest(v_ver,
    coalesce((select recorded_at from user_birth where user_id = p_user), v_ver),
    coalesce((select max(recorded_at) from guardian_grants where user_id = p_user and scope = 'use' and granted), v_ver));
  v_end := v_start + make_interval(hours => v_cfg.trial_hours);
  insert into trial_grants (user_id, email_fingerprint, ends_at)
  values (p_user, email_fingerprint(v_key), v_end) on conflict do nothing;
  if found then
    insert into entitlements (user_id, source, state, starts_at, ends_at, note)
    values (p_user, 'trial', 'active', v_start, v_end, 'auto') on conflict do nothing;
    insert into trial_identity_grants (identity_hash) select unnest(v_hashes) on conflict do nothing;
  end if;
end $$;

-- 8. get_my_access: sem autorização offline para quem está barrado por idade ----------------------------------------
create or replace function get_my_access() returns jsonb
language plpgsql volatile security definer set search_path = public, extensions, pg_temp as $$
declare
  v_uid uuid := auth.uid(); v_cfg commercial_config%rowtype; v_acc jsonb;
  v_enforced boolean; v_allowed boolean; v_staff boolean; v_until timestamptz;
  v_exp timestamptz; v_token text; v_now timestamptz := now(); v_age text;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  select * into v_cfg from commercial_config;
  perform _apply_signup_referral(v_uid);
  perform _apply_signup_legal(v_uid);
  perform maybe_grant_trial(v_uid);
  v_acc := compute_access(v_uid);
  v_age := _age_blocked(v_uid);
  v_enforced := v_cfg.enforcement_enabled and not v_cfg.emergency_disable;
  v_allowed := ((not v_enforced) or (v_acc->>'has_access')::boolean) and v_age is null;
  v_staff := (v_acc->'roles'->>'admin')::boolean or (v_acc->'roles'->>'partner')::boolean;
  v_until := nullif(v_acc->>'access_until', '')::timestamptz;
  v_exp := case
    when not v_enforced then v_now + interval '24 hours'
    else least(coalesce(v_until, 'infinity'::timestamptz),
               v_now + make_interval(hours => case when v_staff
                 then v_cfg.offline_ttl_hours_staff else v_cfg.offline_ttl_hours_user end))
  end;
  if v_allowed and not must_verify_email(v_uid) then
    v_token := sign_access_token(jsonb_build_object(
      'v', 1, 'sub', v_uid, 'iat', floor(extract(epoch from v_now))::bigint,
      'exp', floor(extract(epoch from v_exp))::bigint, 'enforced', v_enforced,
      'allowed', true, 'roles', v_acc->'roles',
      'sources', (select coalesce(jsonb_agg(s->>'source'), '[]'::jsonb) from jsonb_array_elements(v_acc->'sources') s)));
  end if;
  return jsonb_build_object(
    'server_time', v_now, 'enforced', v_enforced, 'allowed', v_allowed,
    'has_access', v_acc->'has_access', 'roles', v_acc->'roles', 'sources', v_acc->'sources',
    'access_until', v_acc->'access_until', 'indefinite', v_acc->'indefinite',
    'email_verified', email_is_verified(v_uid), 'must_verify_email', must_verify_email(v_uid),
    'age_block', v_age,
    'min_version', jsonb_build_object('android', v_cfg.min_version_android,
      'ios', v_cfg.min_version_ios, 'web', v_cfg.min_version_web),
    'offline_grant', v_token);
end $$;

-- 9. Portão do servidor ---------------------------------------------------------------------------------------------
-- Rebase 20270101: corpo de 20261230000102 (gate de conteúdo, exceção legada limitada, erro estruturado PT402) + bloco de idade.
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


select app_grant_functions(array['_age_years', '_guardian_scope_ok', '_age_blocked', '_share_eligible', '_student_shares',
  '_sharing_consents_guard', '_guardian_req', '_guardian_hash', '_guardian_rate_hit', 'guardian_public_check', 'guardian_create_request', 'guardian_status', 'guardian_decide', 'guardian_set_scope',
  'guardian_account_for_delete', 'guardian_email_for', 'guardian_cancel_request', '_guardian_grants_no_update',
  'maybe_grant_trial'], array[]::text[]);
select app_grant_functions(array['set_my_birth_date', 'get_my_age_status', 'admin_set_age_policy', 'set_study_sharing',
  'get_study_sharing', 'get_my_access'], array['authenticated']);
select app_grant_functions(array['app_pre_request'], array['anon', 'authenticated']);
notify pgrst, 'reload schema';
