\set ON_ERROR_STOP on
-- All fixtures synthetic, transactional, never production.
begin;
grant usage on schema public to anon,authenticated,service_role;
update commercial_config set enforcement_enabled=false;
insert into auth.users(id,email,email_confirmed_at,created_at) values
 ('fc200000-0000-0000-0000-000000000001','fc2a@fixture.test',now(),now()),
 ('fc200000-0000-0000-0000-000000000002','fc2b@fixture.test',now(),now()-interval '60 days'),
 ('fc200000-0000-0000-0000-000000000009','fc2admin@fixture.test',now(),now());
insert into app_admins(user_id) values('fc200000-0000-0000-0000-000000000009');
insert into catalog_nodes(id,subject,title) values('fc200001-0000-0000-0000-000000000001','testmat','Synthetic fixture');
create temp table fc_fixture_records as
 select jsonb_build_object('id','FC-testmat-fc200001-'||lpad(i::text,4,'0'),
 'catalog_node_id','fc200001-0000-0000-0000-000000000001','subject','testmat','kind','conceito',
 'level','fundamental','front_md','SYNTHETIC FRONT '||i,'back_md','SYNTHETIC BACK '||i,
 'categories',jsonb_build_array('enem'),'review_state','rascunho','requires_human_review',true,'version',1) r
 from generate_series(1,30) i;
grant select on fc_fixture_records to service_role;
set local role service_role;
do $$
declare r jsonb; admin_id uuid:='fc200000-0000-0000-0000-000000000009'; tr jsonb; 
begin
 for r in select f.r from fc_fixture_records f loop
   assert public.content_upsert_flashcard(r)='inserted';
   assert public.content_upsert_flashcard(r)='unchanged';
   assert not (select published from public.flashcards where id=r->>'id');
   perform public.content_review_flashcard(r->>'id',1,admin_id,true);
   assert public.content_upsert_flashcard(r)='unchanged';
   assert (select published from public.flashcards where id=r->>'id');
 end loop;
 tr:=jsonb_build_object('target_type','flashcard','target_id','FC-testmat-fc200001-0030','locale','en','source_version',1,'front_md','SYNTHETIC EN','back_md','SYNTHETIC BACK EN');
 assert public.content_upsert_flashcard_translation(tr)='inserted';
 assert public.content_upsert_flashcard_translation(tr)='unchanged';
 assert not (select approved from public.flashcard_translations where flashcard_id=tr->>'target_id' and locale='en');
 perform public.content_review_flashcard_translation(tr->>'target_id','en',1,1,admin_id,true);
 assert public.content_upsert_flashcard_translation(tr)='unchanged';
 assert (select approved from public.flashcard_translations where flashcard_id=tr->>'target_id' and locale='en');
 assert public.content_upsert_flashcard_translation(tr||'{"front_md":"SYNTHETIC EN V2"}')='updated';
 assert public.content_upsert_flashcard_translation(tr)='unchanged';
 assert (select revision=2 and not approved from public.flashcard_translations where flashcard_id=tr->>'target_id' and locale='en');
 assert (select version=1 and published from public.flashcards where id=tr->>'target_id');
 begin
   perform public.content_review_flashcard_translation(tr->>'target_id','en',1,1,admin_id,true);
   raise exception 'stale approval accepted';
 exception when sqlstate 'PT409' then null; end;
 begin
   perform public.content_upsert_flashcard_translation(tr||'{"source_version":2}');
   raise exception 'wrong source version accepted';
 exception when sqlstate 'PT409' then null; end;
 begin
   perform public.content_upsert_flashcard(tr||'{"id":"FC-testmat-fc200001-0030","published":true}');
   raise exception 'external publication accepted';
 exception when sqlstate 'PT400' then null; end;
 assert public.content_register_flashcard_batch('SYNTHETIC_BATCH',repeat('a',64),'{"cards":30}')='inserted';
 assert public.content_register_flashcard_batch('SYNTHETIC_BATCH',repeat('a',64),'{"cards":30}')='unchanged';
 begin
   perform public.content_register_flashcard_batch('SYNTHETIC_BATCH',repeat('b',64),'{}');
   raise exception 'batch digest conflict accepted';
 exception when sqlstate 'PT409' then null; end;
end $$;
reset role;
select set_config('request.jwt.claim.sub','fc200000-0000-0000-0000-000000000001',true);
set local role authenticated;
do $$
declare deck jsonb; evt jsonb; receipt jsonb; evts jsonb; hist jsonb; next_hist jsonb; t text:=to_char(now() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'); i int; c text;
begin
 assert not has_table_privilege('authenticated','public.flashcards','SELECT');
 assert not has_table_privilege('authenticated','public.user_flashcard_state','UPDATE');
 assert not has_table_privilege('authenticated','public.user_flashcard_reviews','INSERT');
 assert not has_function_privilege('authenticated','public.content_upsert_flashcard_translation(jsonb)','EXECUTE');
 assert not has_function_privilege('anon','public.get_flashcard_stats(text)','EXECUTE');
 -- Initial new selection.
 deck:=public.get_flashcard_session(p_limit=>8,p_new_limit=>20,p_mode=>'new');
 assert jsonb_array_length(deck)=8;
 evts:='[]';
 for i in 0..7 loop
   evts:=evts||jsonb_build_array(jsonb_build_object('id',gen_random_uuid(),'flashcard_id',deck->i->>'id',
   'grade',4,'reviewed_at',t,'content_version',1,'owner_id',auth.uid()));
 end loop;
 receipt:=public.submit_flashcard_reviews(evts);
 assert jsonb_array_length(receipt->'accepted')=8;
 receipt:=public.submit_flashcard_reviews(evts);
 assert jsonb_array_length(receipt->'duplicates')=8 and jsonb_array_length(receipt->'accepted')=0;
 assert (public.get_flashcard_stats('enem')->>'studied')::int=8;
 assert (public.get_flashcard_stats('enem')->>'learned')::int=8;
 assert (public.get_flashcard_stats('enem')->>'reviews_today')::int=8;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>20))=5;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>20,p_new_limit=>20))=12;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>8))=0;
 -- Create a due card by suspending then unsuspending an unseen card.
 c:='FC-testmat-fc200001-0029';
 perform public.set_flashcard_suspended(c,true);
 perform public.set_flashcard_suspended(c,false);
 deck:=public.get_flashcard_session(p_limit=>5,p_new_limit=>20);
 assert jsonb_array_length(deck)=5 and deck->0->>'id'=c;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>8))=1;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>20,p_mode=>'due'))=1;
 assert not exists(select 1 from jsonb_array_elements(public.get_flashcard_session(p_limit=>5,p_new_limit=>20,p_mode=>'new')) x where x->>'id'=c);
 -- A later session consumes remaining new budget, not per session capacity.
 deck:=public.get_flashcard_session(p_limit=>2,p_new_limit=>10,p_mode=>'new');
 assert jsonb_array_length(deck)=2;
 for i in 0..1 loop
   evt:=jsonb_build_object('id',gen_random_uuid(),'flashcard_id',deck->i->>'id','grade',4,'reviewed_at',t,'content_version',1);
   assert jsonb_array_length(public.submit_flashcard_reviews(jsonb_build_array(evt))->'accepted')=1;
 end loop;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>10,p_mode=>'new'))=0;
 -- Permanent and partial rejections, no batch-wide loss.
 evt:=jsonb_build_object('id',gen_random_uuid(),'flashcard_id',c,'grade',3,'reviewed_at',t,'content_version',1);
 receipt:=public.submit_flashcard_reviews(jsonb_build_array(evt,
   evt||jsonb_build_object('id',gen_random_uuid(),'content_version',999),
   evt||jsonb_build_object('id',gen_random_uuid(),'owner_id','fc200000-0000-0000-0000-000000000002'),
   evt||jsonb_build_object('id',gen_random_uuid(),'reviewed_at','2000-01-01T00:00:00Z')));
 assert jsonb_array_length(receipt->'accepted')=1 and jsonb_array_length(receipt->'rejected')=3;
 assert jsonb_array_length(public.submit_flashcard_reviews(jsonb_build_array(evt||'{"grade":4}'))->'rejected')=1;
 hist:=public.get_flashcard_history(p_limit=>5);
 assert jsonb_array_length(hist)=5;
 next_hist:=public.get_flashcard_history((hist->4->>'reviewed_at')::timestamptz,(hist->4->>'id')::uuid,5);
 assert jsonb_array_length(next_hist)=5;
 assert not exists(select 1 from jsonb_array_elements(hist) a join jsonb_array_elements(next_hist) b on a->>'id'=b->>'id');
 -- Stale, unapproved translation falls back, even on a published base.
 deck:=public.get_flashcard_session(p_locale=>'en',p_limit=>100,p_new_limit=>100,p_mode=>'new');
 assert exists(select 1 from jsonb_array_elements(deck) x where x->>'id'='FC-testmat-fc200001-0030' and x->>'translation_revision'='0');
 assert jsonb_array_length(public.validate_flashcard_session('[{"id":"FC-testmat-fc200001-0030"}]','en'))=1;
end $$;
reset role;
select set_config('request.jwt.claim.sub','fc200000-0000-0000-0000-000000000002',true);
set local role authenticated;
do $$
begin
 assert (public.get_flashcard_stats('enem')->>'studied')::int=0;
 assert jsonb_array_length(public.get_flashcard_history())=0;
 assert jsonb_array_length(public.get_flashcard_session(p_limit=>5,p_new_limit=>5,p_mode=>'new'))=5;
 -- Disponibilidade por tópico: só publicados; tópico sem cartões = 0, não erro.
 assert (public.get_flashcard_node_availability('fc200001-0000-0000-0000-000000000001'::uuid)->>'published')::int>0;
 assert (public.get_flashcard_node_availability(gen_random_uuid())->>'published')::int=0;
 assert not has_function_privilege('anon','public.get_flashcard_node_availability(uuid)','EXECUTE');
end $$;
reset role;
update commercial_config set enforcement_enabled=true,launch_marker=now()-interval '1 day';
set local role authenticated;
do $$
begin
 begin perform public.get_flashcard_session(); raise exception 'Premium gate bypass';
 exception when sqlstate 'PT402' then null; end;
 begin perform public.get_flashcard_stats(); raise exception 'Premium gate bypass';
 exception when sqlstate 'PT402' then null; end;
 begin perform public.get_flashcard_node_availability(gen_random_uuid()); raise exception 'Premium gate bypass';
 exception when sqlstate 'PT402' then null; end;
 begin perform public.validate_flashcard_session('[]'); raise exception 'Premium gate bypass';
 exception when sqlstate 'PT402' then null; end;
end $$;
reset role;
do $$ begin raise notice 'ok - TESTES % PASSARAM', 'test_flashcards_rpc'; end $$;
rollback;
