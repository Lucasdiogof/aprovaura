-- Revisao editorial autenticada: so admin, versao exata, humana; aluno e anon recusados. Tudo em rollback.
begin;
update commercial_config set enforcement_enabled=false;
insert into auth.users(id,email,email_confirmed_at,created_at) values
 ('fc300000-0000-0000-0000-000000000001','adm@fixture.test',now(),now()),
 ('fc300000-0000-0000-0000-000000000002','aluno@fixture.test',now(),now());
insert into app_admins(user_id) values('fc300000-0000-0000-0000-000000000001');
insert into email_verifications(user_id,verified_at,method) values('fc300000-0000-0000-0000-000000000001',now(),'otp');
insert into catalog_nodes(id,subject,title) values('fc300001-0000-0000-0000-000000000001','testmat','SYNTHETIC');
select public.content_upsert_flashcard(jsonb_build_object('id','FC-testmat-fc300001-0001','catalog_node_id','fc300001-0000-0000-0000-000000000001',
 'subject','testmat','kind','conceito','level','fundamental','front_md','SYNTHETIC FRONT','back_md','SYNTHETIC BACK','categories',jsonb_build_array('enem'),
 'review_state','rascunho','requires_human_review',true,'version',1,
 'translations',jsonb_build_object('en',jsonb_build_object('front_md','SYNTHETIC FRONT EN','back_md','SYNTHETIC BACK EN','source_version',1))));
grant usage on schema public to authenticated, anon;

set local role authenticated;
select set_config('request.jwt.claim.sub','fc300000-0000-0000-0000-000000000002',true);
do $$ begin
 begin perform public.admin_review_flashcard('FC-testmat-fc300001-0001',1,true); raise exception 'aluno aprovou';
 exception when sqlstate '42501' then null; end;
 begin perform public.admin_list_flashcard_reviews(); raise exception 'aluno listou';
 exception when sqlstate '42501' then null; end;
 begin perform public.admin_review_flashcard_translation('FC-testmat-fc300001-0001','en',1,1,true); raise exception 'aluno aprovou traducao';
 exception when sqlstate '42501' then null; end;
end $$;
reset role;
set local role anon;
do $$ begin
 begin perform public.admin_review_flashcard('FC-testmat-fc300001-0001',1,true); raise exception 'anon aprovou';
 exception when insufficient_privilege then null; end;
end $$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub','fc300000-0000-0000-0000-000000000001',true);
do $$
declare l jsonb;
begin
 l:=public.admin_list_flashcard_reviews();
 assert jsonb_array_length(l)=1 and l->0->>'id'='FC-testmat-fc300001-0001', 'lista de pendentes';
 assert (l->0->'translations'->0->>'approved')::boolean=false, 'traducao nasce nao aprovada';
 begin perform public.admin_review_flashcard('FC-testmat-fc300001-0001',2,true); raise exception 'versao errada aprovou';
 exception when sqlstate 'PT409' then null; end;
 perform public.admin_review_flashcard('FC-testmat-fc300001-0001',1,true);
 assert jsonb_array_length(public.admin_list_flashcard_reviews())=1, 'traducao pendente continua listada';
 begin perform public.admin_review_flashcard_translation('FC-testmat-fc300001-0001','en',1,9,true); raise exception 'revisao errada aprovou';
 exception when sqlstate 'PT409' then null; end;
end $$;
reset role;
do $$ begin
 assert (select published and review_state='aprovada' and reviewed_by='fc300000-0000-0000-0000-000000000001'::uuid
   from public.flashcards where id='FC-testmat-fc300001-0001'), 'aprovacao humana rastreada pelo admin autenticado';
 assert not (select approved from public.flashcard_translations where flashcard_id='FC-testmat-fc300001-0001' and locale='en'), 'traducao independente: segue pendente';
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','fc300000-0000-0000-0000-000000000001',true);
select public.admin_review_flashcard_translation('FC-testmat-fc300001-0001','en',1,1,true);
do $$ begin assert jsonb_array_length(public.admin_list_flashcard_reviews())=0, 'nada pendente'; end $$;
select public.admin_review_flashcard('FC-testmat-fc300001-0001',1,false);
reset role;
do $$ begin
 assert (select approved from public.flashcard_translations where flashcard_id='FC-testmat-fc300001-0001' and locale='en'), 'traducao aprovada';
 assert not (select published from public.flashcards where id='FC-testmat-fc300001-0001'), 'despublicar';
end $$;
do $$ begin raise notice 'ok - TESTES % PASSARAM', 'test_flashcards_admin'; end $$;
rollback;
