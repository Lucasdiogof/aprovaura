-- Praticar: ordena as matérias de cada objetivo pelo que a pessoa já vem estudando.
-- ADITIVA e SOMENTE LEITURA: uma função nova; nenhuma tabela/linha é tocada.
-- Rollback: supabase/rollbacks/20261216000100_my_subject_activity.down.sql
--
-- SECURITY INVOKER (padrão): lê user_question_progress sob RLS e ainda filtra por auth.uid().
-- Sem sessão (auth.uid() nulo) devolve zero linhas. Mesma regra de categoria de
-- content_category_subjects (questão sem categoria conta como enem/vestibular).
-- Depende de: 20261214000100_category_aware_rpcs.sql e progress_schema.sql.
create or replace function my_subject_activity(p_category text)
returns table (subject text, answered bigint, last_answered_at timestamptz)
language sql stable
as $$
  select cn.subject, count(*)::bigint as answered, max(p.answered_at) as last_answered_at
  from user_question_progress p
  join questions q on q.id = p.question_id
  join catalog_nodes cn on cn.id = q.catalog_node_id
  where p.user_id = auth.uid()
    and (exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
         or (p_category in ('enem', 'vestibular')
             and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  group by cn.subject;
$$;

revoke all on function my_subject_activity(text) from public, anon;
grant execute on function my_subject_activity(text) to authenticated;
