-- Safe rollback for development only. Refuse to destroy any stored content or progress.
-- If data exists, design an archive/restore migration instead; do not truncate.
do $$
begin
 if exists(select 1 from public.flashcards) or exists(select 1 from public.user_flashcard_reviews)
 or exists(select 1 from public.user_flashcard_state) or exists(select 1 from public.flashcard_import_batches) then
  raise exception 'flashcards rollback refused: preserve content and review history';
 end if;
end $$;
do $$ begin
 if exists(select 1 from public.learning_track_steps where kind in ('flashcards','error_review')) then
  raise exception 'flashcards rollback refused: trail steps use flashcards/error_review';
 end if;
end $$;
alter table public.learning_track_steps drop constraint learning_track_steps_kind_check;
alter table public.learning_track_steps add constraint learning_track_steps_kind_check
  check (kind in ('theory','practice','mixed','review','assessment','mock'));
drop trigger user_track_step_progress_study_guard on public.user_track_step_progress;
drop function public.complete_study_step(uuid,text);
drop function public.next_flashcard_node(uuid);
drop function public.get_study_step_status(uuid);
drop function app_private.guard_study_step_completion();
drop function app_private.study_step_status(uuid,uuid);
drop function public.admin_review_flashcard_translation(text,text,integer,integer,boolean);
drop function public.admin_review_flashcard(text,integer,boolean);
drop function public.admin_get_flashcard_history(text);
drop function public.admin_list_flashcard_reviews(text,integer,text,text,uuid,text);
drop function public.content_register_flashcard_batch(text,text,jsonb);
drop function public.validate_flashcard_session(jsonb,text);
drop function public.get_flashcard_stats(text);
drop function public.get_flashcard_history(timestamptz,uuid,integer);
drop function public.set_flashcard_suspended(text,boolean);
drop function public.get_flashcard_session(uuid,text,text,text,integer,integer,text);
drop function public.get_flashcard_overview(text,text);
drop function public.get_due_summary(text);
drop function public.get_flashcard_node_availability(uuid);
drop function public.content_review_flashcard(text,integer,uuid,boolean);
drop function public.content_upsert_flashcard(jsonb);
drop function public.content_review_flashcard_translation(text,text,int,int,uuid,boolean);
drop function public.content_upsert_flashcard_translation(jsonb);
drop function public.submit_flashcard_reviews(jsonb);
drop function app_private.flashcard_advance(uuid,text,uuid[]);
drop function app_private.flashcard_replay(uuid,text);
drop function app_private.flashcard_sm2(text,text,integer,integer,integer,integer,integer,timestamptz);
drop function app_private.flashcard_require_access();
drop table public.flashcard_import_batches,public.user_flashcard_reviews,public.user_flashcard_state,public.flashcard_versions,public.flashcard_translation_versions,public.flashcard_translations,public.flashcard_categories,public.flashcards;
notify pgrst,'reload schema';
