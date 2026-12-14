-- Flashcards: remove a cota diaria de cartoes novos de get_flashcard_session.
-- Assinatura inalterada (apps antigos continuam chamando com p_new_limit, agora ignorado).
-- Nao altera dados, SM-2, historico, acesso Premium nem grants.
CREATE OR REPLACE FUNCTION public.get_flashcard_session(p_node_id uuid DEFAULT NULL::uuid, p_subject text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_locale text DEFAULT 'pt-BR'::text, p_limit integer DEFAULT 20, p_new_limit integer DEFAULT 10, p_mode text DEFAULT 'mixed'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'pg_temp'
 SET jit TO 'off'
AS $function$
declare u uuid:=app_private.flashcard_require_access(); result jsonb; picked jsonb; lim integer:=least(100,greatest(1,coalesce(p_limit,20))); fresh integer;
begin
 if p_mode is null or p_mode not in ('mixed','due','new') then raise sqlstate 'PT400' using message='invalid_session_mode'; end if;
 -- Sem cota diaria de novos: p_new_limit e mantido so por compatibilidade com versoes antigas do app e e ignorado.
 fresh := lim;
 with due as materialized (
 select f.id,s.due_at,0 as priority
 from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id
 where p_mode<>'new' and s.user_id=u and not s.suspended and s.due_at<=now() and f.published
 and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 order by s.due_at,f.id limit lim
 ), fresh_cards as (
 select f.id,null::timestamptz as due_at,1 as priority from public.flashcards f
 where p_mode<>'due' and f.published and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 and not exists(select 1 from public.user_flashcard_state s where s.user_id=u and s.flashcard_id=f.id)
 order by f.id limit (select least(fresh,lim-count(*)::integer) from due)
 ), chosen as (select * from due union all select * from fresh_cards)
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'due_at',due_at,'priority',priority)),'[]') into picked from chosen;
 -- Final join from the (at most 100) chosen ids: joining the CTE directly made the planner expect ~24k rows and seq-scan all cards.
 select coalesce(jsonb_agg(jsonb_build_object(
 'id',f.id,'catalog_node_id',f.catalog_node_id,'subject',f.subject,'kind',f.kind,'level',f.level,'version',f.version,
 'front_md',coalesce(t.front_md,f.front_md),'back_md',coalesce(t.back_md,f.back_md),
 'hint_md',case when t.locale is null then f.hint_md else t.hint_md end,
 'requested_locale_served',coalesce(p_locale,'pt-BR')='pt-BR' or t.locale is not null,'translation_revision',coalesce(t.revision,0),
 'state',s.state,'due_at',s.due_at,'interval_days',coalesce(s.interval_days,0),'ease',coalesce(s.ease,2.50),'reps',coalesce(s.reps,0),'lapses',coalesce(s.lapses,0))
 order by ch.priority,ch.due_at,ch.id),'[]') into result
 from jsonb_to_recordset(picked) as ch(id text,due_at timestamptz,priority integer) join public.flashcards f on f.id=ch.id
 left join public.flashcard_translations t on t.flashcard_id=f.id and t.locale=p_locale and t.source_version=f.version and t.approved
 left join public.user_flashcard_state s on s.user_id=u and s.flashcard_id=f.id;
 return result;
end $function$
;
