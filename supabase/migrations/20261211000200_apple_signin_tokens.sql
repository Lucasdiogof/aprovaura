-- Refresh token da Apple (cifrado AES-GCM pela Edge Function) para revogação na exclusão da conta.
-- Só service_role acessa (tabela travada); some junto com a conta (cascade). Rollback: supabase/rollbacks/20261211000200_apple_signin_tokens.down.sql
create table if not exists apple_signin_tokens (
  user_id uuid primary key references auth.users (id) on delete cascade,
  client text not null check (client in ('native', 'web')),
  token_enc text not null,
  updated_at timestamptz not null default now()
);
select app_lock_tables(array['apple_signin_tokens']);
