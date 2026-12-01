-- Esqueleto MÍNIMO do Supabase para testar migrations em um Postgres descartável (Docker). Não é o GoTrue real.
create extension if not exists pgcrypto;
do $$ declare r text; begin
  foreach r in array array['anon','authenticated','service_role','supabase_auth_admin','authenticator'] loop
    if not exists (select 1 from pg_roles where rolname = r) then
      execute format('create role %I nologin%s', r, case when r = 'service_role' then ' bypassrls' else '' end);
    end if;
  end loop;
end $$;
create schema if not exists extensions; create extension if not exists pgcrypto with schema extensions;
create schema if not exists auth;
create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(), email text, encrypted_password text,
  email_confirmed_at timestamptz, created_at timestamptz not null default now(),
  raw_app_meta_data jsonb not null default '{}'::jsonb, raw_user_meta_data jsonb not null default '{}'::jsonb,
  is_anonymous boolean not null default false, last_sign_in_at timestamptz, confirmation_sent_at timestamptz, recovery_sent_at timestamptz);
create table if not exists auth.identities (
  id uuid primary key default gen_random_uuid(), provider_id text not null, user_id uuid not null references auth.users(id) on delete cascade,
  identity_data jsonb not null default '{}'::jsonb, provider text not null, created_at timestamptz not null default now(), unique (provider_id, provider));
create or replace function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create or replace function auth.role() returns text language sql stable as $$ select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''), 'anon') $$;
create or replace function auth.jwt() returns jsonb language sql stable as $$ select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
grant usage on schema auth to anon, authenticated, service_role;
