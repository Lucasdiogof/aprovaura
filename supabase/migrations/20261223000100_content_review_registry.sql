-- Registro de revisão por AGENTES (protocolo revisao-agentes-v1): quem revisou cada questão, com que resultado e justificativa.
-- ADITIVA e REVERSÍVEL (rollback: supabase/rollbacks/20261223000100_content_review_registry.down.sql). Não altera `questions`.
-- revisor_tipo é SEMPRE 'agente_ia' (CHECK): revisão por IA nunca é registrada como revisão humana.
create table if not exists content_review_registry (
  id uuid primary key default gen_random_uuid(),
  source_key text not null,
  batch_code text,
  question_id uuid references questions(id) on delete set null,
  materia text not null,
  topico text,
  classificacao text not null check (classificacao in ('aprovada', 'corrigida_aprovada', 'reescrita', 'revisao_humana', 'rejeitada')),
  revisor_tipo text not null default 'agente_ia' check (revisor_tipo = 'agente_ia'),
  protocolo text not null default 'revisao-agentes-v1',
  revisores jsonb not null default '[]'::jsonb,
  motivos jsonb not null default '[]'::jsonb,
  fontes_verificadas jsonb not null default '[]'::jsonb,
  vigencia text,
  dificuldade_final text,
  texto_sha256 text,
  reviewed_on date not null,
  created_at timestamptz not null default now(),
  unique (source_key, protocolo)
);
create index if not exists content_review_registry_q_idx on content_review_registry (question_id);
create index if not exists content_review_registry_class_idx on content_review_registry (materia, classificacao);
alter table content_review_registry enable row level security;  -- sem policies: só service_role/postgres leem e gravam
revoke all on content_review_registry from public;
