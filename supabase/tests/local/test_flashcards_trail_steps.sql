-- RPCs de progresso das etapas flashcards/error_review: criterio verificavel, sem conclusao indevida. Tudo em rollback.
begin;
update commercial_config set enforcement_enabled=false;
insert into auth.users(id,email,email_confirmed_at,created_at) values
 ('fc400000-0000-0000-0000-000000000001','u1@t.test',now(),now()),
 ('fc400000-0000-0000-0000-000000000002','u2@t.test',now(),now()),
 ('fc400000-0000-0000-0000-000000000009','adm@t.test',now(),now());
insert into catalog_nodes(id,subject,title) values
 ('fc400001-0000-0000-0000-000000000001','testmat','T1'),
 ('fc400001-0000-0000-0000-000000000002','testmat','T2'),
 ('fc400001-0000-0000-0000-000000000003','testmat','Vazio');
insert into learning_tracks(id,slug,title,status,published) values('fc400002-0000-0000-0000-000000000001','trilha-fc','Trilha','publicada',true);
insert into learning_track_steps(id,track_id,position,kind,title,prerequisite_positions) values
 ('fc400003-0000-0000-0000-000000000001','fc400002-0000-0000-0000-000000000001',1,'flashcards','Cartoes','{}'),
 ('fc400003-0000-0000-0000-000000000002','fc400002-0000-0000-0000-000000000001',2,'error_review','Erros','{}'),
 ('fc400003-0000-0000-0000-000000000003','fc400002-0000-0000-0000-000000000001',3,'flashcards','Cartoes vazios','{}'),
 ('fc400003-0000-0000-0000-000000000004','fc400002-0000-0000-0000-000000000001',4,'error_review','Erros sem escopo','{}');
insert into learning_track_step_nodes(step_id,catalog_node_id) values
 ('fc400003-0000-0000-0000-000000000001','fc400001-0000-0000-0000-000000000001'),
 ('fc400003-0000-0000-0000-000000000001','fc400001-0000-0000-0000-000000000002'),
 ('fc400003-0000-0000-0000-000000000002','fc400001-0000-0000-0000-000000000001'),
 ('fc400003-0000-0000-0000-000000000003','fc400001-0000-0000-0000-000000000003');
-- 2 cartoes publicados no T1, 1 no T2 (3 no total: alvo = min(10,3)=3); T3 sem cartao.
insert into flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,version,review_state,requires_human_review,published,reviewed_by,reviewed_at)
 select 'FC-testmat-fc400001-000'||i, case when i<=2 then 'fc400001-0000-0000-0000-000000000001'::uuid else 'fc400001-0000-0000-0000-000000000002'::uuid end,
 'testmat','conceito','fundamental','SYNTHETIC F'||i,'SYNTHETIC B'||i,1,'aprovada',false,true,'fc400000-0000-0000-0000-000000000009',now() from generate_series(1,3) i;
insert into questions(id,catalog_node_id,prompt,options,correct_index,difficulty) values
 ('fc400004-0000-0000-0000-000000000001','fc400001-0000-0000-0000-000000000001','q1','{a,b,c,d}',0,'facil'),
 ('fc400004-0000-0000-0000-000000000002','fc400001-0000-0000-0000-000000000001','q2','{a,b,c,d}',0,'facil');
insert into question_categories(question_id,category) values ('fc400004-0000-0000-0000-000000000001','enem'),('fc400004-0000-0000-0000-000000000002','enem');
grant usage on schema public to authenticated,anon;

create function pg_temp.as_user(u text) returns void language plpgsql as $$
begin reset role; perform set_config('request.jwt.claim.sub',u,false); set role authenticated; end $$;
create function pg_temp.err(q text) returns text language plpgsql as $$
begin execute q; return ''; exception when others then return sqlstate||'|'||sqlerrm; end $$;
create function pg_temp.study(u uuid,c text,n int) returns void language plpgsql as $$
begin
 insert into public.user_flashcard_state(user_id,flashcard_id,state,due_at,interval_days,ease,reps,first_reviewed_at,last_reviewed_at)
 select u,id,'review',now()+interval '1 day',1,2.5,1,now(),now() from public.flashcards where id=c;
end $$;

select pg_temp.as_user('fc400000-0000-0000-0000-000000000001');
do $$
declare st jsonb; nx jsonb; r jsonb; e text;
begin
 -- anonimo/sem login e etapa de outro tipo
 st:=public.get_study_step_status('fc400003-0000-0000-0000-000000000001');
 assert st->>'state'='pending' and (st->>'available')::int=3 and (st->>'required')::int=3 and (st->>'nodes')::int=2, 'flashcards pendente: '||st;
 -- conclusao indevida: evento do cliente, RPC dedicada e escrita direta devem falhar
 e:=pg_temp.err($q$select record_track_step_progress('fc400003-0000-0000-0000-000000000001','theory_done')$q$);
 assert e like 'PT422%', 'theory_done nao conclui flashcards: '||e;
 e:=pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000001')$q$);
 assert e like 'PT422|study_step_criteria_not_met%', 'sem estudo nao conclui: '||e;
 assert not exists(select 1 from public.user_track_step_progress where completed_at is not null) , 'nada gravado';
 -- etapa vazia: nao conclui por estado vazio
 st:=public.get_study_step_status('fc400003-0000-0000-0000-000000000003');
 assert st->>'state'='unavailable', 'sem cartao publicado = unavailable';
 e:=pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000003')$q$);
 assert e like 'PT422%', 'etapa vazia nao conclui: '||e;
 -- error_review sem historico e sem escopo
 assert public.get_study_step_status('fc400003-0000-0000-0000-000000000002')->>'state'='unavailable', 'sem respostas = unavailable';
 assert public.get_study_step_status('fc400003-0000-0000-0000-000000000004')->>'state'='unavailable', 'sem escopo = unavailable';
 assert pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000002')$q$) like 'PT422%', 'erro sem historico nao conclui';
 -- tipo errado
 assert pg_temp.err($q$select next_flashcard_node('fc400003-0000-0000-0000-000000000002')$q$) like 'PT409|step_unavailable%', 'next so para flashcards';
 -- rodizio sem cartao baixado: T1 e T2 sem cobertura -> o primeiro por id
 nx:=public.next_flashcard_node('fc400003-0000-0000-0000-000000000001');
 assert nx->>'node_id'='fc400001-0000-0000-0000-000000000001' and (nx->>'uncovered_nodes')::int=2, 'rodizio 1: '||nx;
end $$;
-- estuda 2 cartoes de T1 (cobertura parcial): proximo = T2 (ainda sem cobertura), nao conclui
reset role;
select pg_temp.study('fc400000-0000-0000-0000-000000000001'::uuid,'FC-testmat-fc400001-0001',0),
       pg_temp.study('fc400000-0000-0000-0000-000000000001'::uuid,'FC-testmat-fc400001-0002',0);
select pg_temp.as_user('fc400000-0000-0000-0000-000000000001');
do $$
declare nx jsonb; st jsonb;
begin
 nx:=public.next_flashcard_node('fc400003-0000-0000-0000-000000000001');
 assert nx->>'node_id'='fc400001-0000-0000-0000-000000000002' and (nx->>'uncovered_nodes')::int=1, 'rodizio 2 vai ao topico ignorado: '||nx;
 st:=public.get_study_step_status('fc400003-0000-0000-0000-000000000001');
 assert st->>'state'='pending' and (st->>'nodes_covered')::int=1 and (st->>'studied')::int=2, 'cobertura parcial: '||st;
 assert pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000001')$q$) like 'PT422%', 'cobertura parcial nao conclui';
end $$;
reset role;
select pg_temp.study('fc400000-0000-0000-0000-000000000001'::uuid,'FC-testmat-fc400001-0003',0);
select pg_temp.as_user('fc400000-0000-0000-0000-000000000001');
do $$
declare st jsonb; r jsonb; nx jsonb;
begin
 st:=public.get_study_step_status('fc400003-0000-0000-0000-000000000001');
 assert st->>'state'='met', 'criterio cumprido: '||st;
 r:=public.complete_study_step('fc400003-0000-0000-0000-000000000001');
 assert r->>'state'='completed' and r->>'kind'='flashcards', 'etapa concluida: '||r;
 assert public.complete_study_step('fc400003-0000-0000-0000-000000000001')->>'state'='completed', 'idempotente';
 nx:=public.next_flashcard_node('fc400003-0000-0000-0000-000000000001');
 assert nx->>'node_id' is null, 'nada a estudar agora (tudo coberto, nada vencido, sem novos): '||nx;
 -- outro usuario nao herda o progresso
end $$;
select pg_temp.as_user('fc400000-0000-0000-0000-000000000002');
do $$ begin
 assert public.get_study_step_status('fc400003-0000-0000-0000-000000000001')->>'state'='pending', 'isolamento entre usuarios';
 assert pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000001')$q$) like 'PT422%', 'outro usuario nao conclui';
end $$;
-- error_review: u1 respondeu errado -> pendente; corrigiu -> concluida
reset role;
insert into user_question_progress(user_id,question_id,is_correct,source) values
 ('fc400000-0000-0000-0000-000000000001','fc400004-0000-0000-0000-000000000001',false,'practice'),
 ('fc400000-0000-0000-0000-000000000001','fc400004-0000-0000-0000-000000000002',true,'practice');
select pg_temp.as_user('fc400000-0000-0000-0000-000000000001');
do $$
declare st jsonb;
begin
 st:=public.get_study_step_status('fc400003-0000-0000-0000-000000000002');
 assert st->>'state'='pending' and (st->>'pending')::int=1, 'erro pendente bloqueia: '||st;
 assert pg_temp.err($q$select complete_study_step('fc400003-0000-0000-0000-000000000002')$q$) like 'PT422%', 'pendente nao conclui';
end $$;
reset role;
update user_question_progress set is_correct=true where user_id='fc400000-0000-0000-0000-000000000001' and question_id='fc400004-0000-0000-0000-000000000001';
select pg_temp.as_user('fc400000-0000-0000-0000-000000000001');
do $$ begin
 assert public.get_study_step_status('fc400003-0000-0000-0000-000000000002')->>'state'='met', 'sem pendencias = cumprido';
 assert public.complete_study_step('fc400003-0000-0000-0000-000000000002')->>'state'='completed', 'erros concluida';
end $$;
-- gatilho: escrita direta (mesmo como dono) em etapa nao cumprida e recusada
reset role;
do $$ declare e text; begin
 e:=pg_temp.err($q$insert into user_track_step_progress(user_id,step_id,completed_at) values('fc400000-0000-0000-0000-000000000002','fc400003-0000-0000-0000-000000000003',now())$q$);
 assert e like 'PT422|study_step_criteria_not_met%', 'gatilho barra gravacao direta: '||e;
end $$;
-- Sequencia: estas RPCs nao chamam register_activity_completion
do $$ begin assert not exists(select 1 from user_streaks where user_id::text like 'fc4%'), 'nao altera sequencia'; end $$;
do $$ begin raise notice 'ok - TESTES % PASSARAM', 'test_flashcards_trail_steps'; end $$;
rollback;
