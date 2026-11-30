-- Fila de revisão de QUALIDADE DE CONTEÚDO das questões (auditoria 30/11/2026). ADITIVA e REVERSÍVEL
-- (rollback: supabase/rollbacks/20261219000100_question_quality_flags.down.sql). NÃO altera `questions`, gabaritos, textos nem o que é servido:
-- só registra suspeitas para decisão humana. Uma flag por (questão, tipo); recarga idempotente (on conflict do nothing).
-- Acesso: RLS ligada SEM políticas + revoke de anon/authenticated => só service_role/postgres (admin via painel/CLI) lê e escreve.
create table if not exists question_quality_flags (
  id             bigint generated always as identity primary key,
  question_id    uuid not null references questions (id) on delete cascade,
  tipo           text not null check (tipo in ('alternativas_repetidas', 'alternativas_quase_repetidas', 'alternativa_contida_em_outra', 'explicacao_contradiz_gabarito',
                   'gabarito_suspeito', 'explicacao_superficial', 'enunciado_truncado', 'dependente_de_imagem', 'dependente_de_texto', 'placeholder',
                   'desatualizada', 'pista_de_formato', 'todas_as_anteriores', 'ambiguidade_possivel')),
  severidade     text not null check (severidade in ('alta', 'media', 'baixa')),
  evidencia      text not null,
  estado         text not null default 'aberta' check (estado in ('aberta', 'em_analise', 'confirmada', 'descartada', 'corrigida', 'quarentena')),
  opcao_sugerida smallint check (opcao_sugerida between 0 and 3),  -- só para gabarito_suspeito/explicacao_contradiz: índice 0-3 sugerido (NÃO aplicado)
  detector       text not null default 'det',                       -- det (determinístico) | cego (resolução cega) | manual
  revisor        text,
  criado_em      timestamptz not null default now(),
  revisado_em    timestamptz,
  unique (question_id, tipo)
);
create index if not exists question_quality_flags_fila_idx on question_quality_flags (estado, severidade, tipo);
alter table question_quality_flags enable row level security;
revoke all on question_quality_flags from anon, authenticated;
grant all on question_quality_flags to service_role;
comment on table question_quality_flags is 'Suspeitas de defeito de conteúdo por questão (fila de decisão humana). Interna: sem acesso de anon/authenticated. Não altera questions.';
