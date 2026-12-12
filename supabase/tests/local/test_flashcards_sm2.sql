-- Synthetic scheduler vectors; run against disposable PostgreSQL after migrations.
begin;
do $$
declare v jsonb; t timestamptz:='2026-01-01T12:00:00Z';
begin
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','learning',0,250,0,0,1,t);
 assert v->>'state'='learning' and (v->>'due_at')::timestamptz=t+interval '60 seconds' and (v->>'ease_hundredths')::int=230;
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','learning',0,250,0,0,2,t);
 assert (v->>'due_at')::timestamptz=t+interval '600 seconds' and (v->>'ease_hundredths')::int=235;
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','learning',0,250,0,0,3,t);
 assert (v->>'reps')::int=1 and (v->>'due_at')::timestamptz=t+interval '600 seconds';
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','learning',0,250,1,0,3,t);
 assert v->>'state'='review' and (v->>'interval_days')::int=1;
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','learning',0,250,0,0,4,t);
 assert (v->>'interval_days')::int=4 and (v->>'ease_hundredths')::int=265;
 v:=app_private.flashcard_sm2('FC-teste-00000000-0001','review',6,130,2,3,1,t);
 assert v->>'state'='relearning' and (v->>'lapses')::int=4 and (v->>'ease_hundredths')::int=130;
 assert not has_table_privilege('authenticated','public.flashcards','SELECT');
 assert not has_table_privilege('authenticated','public.user_flashcard_reviews','INSERT');
 assert not has_function_privilege('anon','public.get_due_summary(text)','EXECUTE');
 assert not has_function_privilege('authenticated','public.content_upsert_flashcard(jsonb)','EXECUTE');
 assert has_function_privilege('service_role','public.content_upsert_flashcard(jsonb)','EXECUTE');
end $$;
do $$ begin raise notice 'ok - TESTES % PASSARAM', 'test_flashcards_sm2'; end $$;
rollback;
