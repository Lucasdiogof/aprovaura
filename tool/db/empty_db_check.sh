#!/usr/bin/env bash
# Valida as migrações comerciais (14) num Postgres descartável e VAZIO (Docker), sem tocar em produção.
# Base legada (profiles/essays) vem dos .sql raiz mínimos necessários; auth/roles do Supabase são stubs.
set -u
cd "$(dirname "$0")/../.."
NAME=${EMPTY_DB_NAME:-aura-empty-check}  # sobrescreva p/ não colidir com outro container
docker rm -f $NAME >/dev/null 2>&1
docker run -d --name $NAME -p 127.0.0.1:${PORT:-55432}:5432 -e POSTGRES_PASSWORD=x postgres:16-alpine >/dev/null
for i in $(seq 1 30); do docker exec $NAME pg_isready -U postgres >/dev/null 2>&1 && break; sleep 1; done
sleep 2
psqlx() { docker exec -i $NAME psql -U postgres -v ON_ERROR_STOP=1 -q "$@"; }
psqlx <<'SQL'
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls; create role authenticator noinherit login;
create schema auth; create schema extensions; create extension if not exists pgcrypto with schema extensions;
create table auth.users (id uuid primary key default gen_random_uuid(), email text, email_confirmed_at timestamptz,
  raw_user_meta_data jsonb default '{}', created_at timestamptz default now(), last_sign_in_at timestamptz, banned_until timestamptz,
  instance_id uuid, aud text, role text, updated_at timestamptz default now(), encrypted_password text, confirmation_sent_at timestamptz);
create table auth.identities (id uuid primary key default gen_random_uuid(), user_id uuid, provider text, provider_id text, identity_data jsonb default '{}', created_at timestamptz default now());
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create function auth.jwt() returns jsonb language sql stable as $$ select '{}'::jsonb $$;
create function auth.role() returns text language sql stable as $$ select current_setting('role', true) $$;
grant usage on schema public, auth to anon, authenticated, service_role;
SQL
FILES="${BASE_FILES:-supabase/profiles_schema.sql supabase/profiles_username_claim.sql supabase/profiles_username_unique.sql supabase/catalog_schema.sql supabase/questions_schema.sql supabase/difficulty_schema.sql supabase/progress_schema.sql supabase/xp_schema.sql supabase/quiz_xp_ledger.sql supabase/streaks_schema.sql supabase/favorites_schema.sql supabase/error_review_schema.sql supabase/essays.sql supabase/mock_exams.sql supabase/catalog_manual_difficulty.sql supabase/dossiers_schema.sql supabase/dossier_questions_schema.sql supabase/i18n_translations_schema.sql supabase/i18n_catalog_questions_rpcs.sql supabase/error_review_by_source.sql supabase/profile_stats.sql}"
for f in $FILES supabase/migrations/*.sql; do
  if psqlx -f - < "$f" >${TMPDIR:-/tmp}/empty_db_out.txt 2>&1; then echo "OK   $f"; else echo "FAIL $f"; head -5 ${TMPDIR:-/tmp}/empty_db_out.txt; break; fi
done
[ "${KEEP:-0}" = 1 ] || docker rm -f $NAME >/dev/null 2>&1
