-- Volta às assinaturas de supabase/i18n_catalog_questions_rpcs.sql: remove as novas e reexecute esse arquivo.
drop function if exists content_category_subjects(text);
drop function if exists catalog_children(text, uuid, text, text);
drop function if exists catalog_children_with_difficulty(text, uuid, text, text, text);
drop function if exists get_catalog_questions(uuid, text, text, text);
drop function if exists get_quick_practice_questions(integer, text, text);
