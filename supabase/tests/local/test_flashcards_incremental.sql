-- Disposable DB only. Run in isolation after migrations.
\set ON_ERROR_STOP on
begin;
insert into auth.users(id,email,created_at) values('fc100000-0000-0000-0000-000000000001','fc1@fixture.test',now());
insert into catalog_nodes(id,subject,title) values('fc100001-0000-0000-0000-000000000001','testmat','Synthetic');
insert into flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,version)
values('FC-testmat-fc100001-0001','fc100001-0000-0000-0000-000000000001','testmat','conceito','fundamental','SYNTHETIC FRONT','SYNTHETIC BACK',1);
do $$
declare u uuid:='fc100000-0000-0000-0000-000000000001'; c text:='FC-testmat-fc100001-0001'; e uuid; t timestamptz:=now()-interval '1 hour'; a jsonb; b jsonb; i int;
begin
 for i in 1..10 loop
   e:=gen_random_uuid();
   insert into user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at) values(u,e,c,1+(i%4),t+make_interval(mins=>i));
   a:=app_private.flashcard_advance(u,c,array[e]);
   b:=app_private.flashcard_replay(u,c);
   assert a=b,'incremental mismatch';
 end loop;
 e:=gen_random_uuid();
 insert into user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at) values(u,e,c,1,t);
 a:=app_private.flashcard_advance(u,c,array[e]); b:=app_private.flashcard_replay(u,c);
 assert a=b,'late event mismatch';
 update user_flashcard_state set suspended=true where user_id=u and flashcard_id=c;
 e:=gen_random_uuid();
 insert into user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at) values(u,e,c,4,t+interval '30 minutes');
 a:=app_private.flashcard_advance(u,c,array[e]); b:=app_private.flashcard_replay(u,c);
 assert a=b and (select suspended from user_flashcard_state where user_id=u and flashcard_id=c),'suspension must survive replay';
end $$;
do $$ begin raise notice 'ok - TESTES % PASSARAM', 'test_flashcards_incremental'; end $$;
rollback;
