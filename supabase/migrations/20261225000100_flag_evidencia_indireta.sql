-- Novo tipo de flag de qualidade: 'evidencia_indireta' (questao aprovada por agentes com fonte secundaria/nao oficial/parafrase; a evidencia que faltou fica em `evidencia`).
-- ADITIVA e REVERSIVEL (rollbacks/20261225000100_flag_evidencia_indireta.down.sql). Nao altera `questions`.
alter table question_quality_flags drop constraint if exists question_quality_flags_tipo_check;
alter table question_quality_flags add constraint question_quality_flags_tipo_check check (tipo in ('alternativas_repetidas', 'alternativas_quase_repetidas', 'alternativa_contida_em_outra',
  'explicacao_contradiz_gabarito', 'gabarito_suspeito', 'explicacao_superficial', 'enunciado_truncado', 'dependente_de_imagem', 'dependente_de_texto', 'placeholder',
  'desatualizada', 'pista_de_formato', 'todas_as_anteriores', 'ambiguidade_possivel', 'evidencia_indireta'));
