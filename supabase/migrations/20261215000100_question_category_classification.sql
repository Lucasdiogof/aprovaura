-- Registro de confianca/metodo/revisao da classificacao por categoria (backfill das questoes antigas).
-- ADITIVA: so uma tabela nova, sem leitura publica. Nao toca em questions, question_categories (estrutura) nem dados de usuario.
-- Rollback: supabase/rollbacks/20261215000100_question_category_classification.down.sql
create table if not exists question_category_classification (
  question_id uuid primary key references questions (id) on delete cascade,
  method text not null check (method in ('matriz_materia+classificacao_ia_agentes')),
  confidence text not null check (confidence in ('alta', 'media', 'baixa')),
  proposed_categories text[] not null,
  applied_categories text[] not null,
  dropped_categories text[] not null default '{}',
  review_state text not null check (review_state in ('auto', 'auto_com_pendencia', 'pendente')),
  reason text,
  batch_code text not null,
  created_at timestamptz not null default now()
);
create index if not exists question_category_classification_review_idx
  on question_category_classification (review_state) where review_state <> 'auto';
alter table question_category_classification enable row level security;
revoke all on question_category_classification from anon, authenticated;
