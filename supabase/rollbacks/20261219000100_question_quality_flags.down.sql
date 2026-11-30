-- Rollback de 20261219000100_question_quality_flags.sql (descarta apenas a fila de flags; `questions` não foi tocada).
drop table if exists question_quality_flags;
