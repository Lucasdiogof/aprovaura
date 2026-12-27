-- Rollback de 20270120000200. O app cai no fallback embutido quando a funcao nao existe.
begin;
drop function if exists public.list_catalog_subjects(text);
drop table if exists public.catalog_subject_translations;
drop table if exists public.catalog_subjects;
notify pgrst, 'reload schema';
commit;
