-- Testes LOCAIS da migration 20270115000100 (avaliacao final com aprovacao por acerto). Rode DEPOIS de test_learning_theory_tracks.sql
-- (reusa t_ok/t_errm/t_as e o usuario u1): docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_assessment_pass_pct.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
reset role;
update commercial_config set enforcement_enabled = false;  -- o teste de Trilhas termina com o gate ligado
insert into catalog_nodes (id, subject, parent_id, title) values ('1e000000-0000-0000-0000-00000000c001', 'testmat', null, 'Av raiz'), ('1e000000-0000-0000-0000-00000000c002', 'testmat', null, 'Av limite');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty)
select ('1e000000-0000-0000-0000-0000000000c' || n)::uuid, '1e000000-0000-0000-0000-00000000c001', 'qa' || n, '{a,b,c,d}', 0, 'facil' from generate_series(1, 5) n;
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-av', 'Trilha avaliacao', 'd', array['testmat'], null, 'publicada', true, null, null, 1, 1, null,
  jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'assessment', 'title', 'Avaliacao', 'practice_target', 5, 'config', '{"pass_pct":70}'::jsonb,
    'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000c001')))) as tav \gset
select content_upsert_learning_track('trilha-pr', 'Trilha pratica', 'd', array['testmat'], null, 'publicada', true, null, null, 1, 1, null,
  jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'Pratica', 'practice_target', 5, 'config', '{"pass_pct":70}'::jsonb,
    'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000c001')))) as tpr \gset
select id as sav from learning_track_steps where track_id = :'tav' \gset
select id as spr from learning_track_steps where track_id = :'tpr' \gset

-- aluno u1 acerta 3 de 5 (60%)
reset role;
insert into user_question_progress (user_id, question_id, is_correct)
select '1e000000-0000-0000-0000-000000000001', ('1e000000-0000-0000-0000-0000000000c' || n)::uuid, n <= 3 from generate_series(1, 5) n;
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((get_learning_track('trilha-av')#>>'{steps,0,pass_pct}')::int = 70 and (get_learning_track('trilha-av')#>>'{steps,0,practice_correct}')::int = 3,
  'passo assessment expoe pass_pct e practice_correct');
select t_ok(get_learning_track('trilha-pr')#>'{steps,0,pass_pct}' = 'null'::jsonb, 'passo que nao e assessment nao tem pass_pct (config ignorada)');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'sav', 'practice_done')) = 'PT422|pass_score_not_reached|correct=3;answered=5;required_pct=70',
  'avaliacao 3/5 (60%): practice_done recusado com numeros');
select t_ok(record_track_step_progress(:'spr'::uuid, 'practice_done')->>'state' = 'completed', 'passo nao-assessment com 60% continua concluindo (sem regressao)');

-- refaz as 2 erradas (a ultima resposta vale): 5/5 certas
reset role;
update user_question_progress set is_correct = true where user_id = '1e000000-0000-0000-0000-000000000001' and question_id in
  ('1e000000-0000-0000-0000-0000000000c4', '1e000000-0000-0000-0000-0000000000c5');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select record_track_step_progress(:'sav'::uuid, 'practice_done') as r \gset
select t_ok(:'r'::jsonb->>'state' = 'completed' and (:'r'::jsonb->>'practice_correct')::int = 5, 'avaliacao 5/5: concluida');

-- limite: 7 de 10 = exatamente 70% passa; 6 de 10 nao
reset role;
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty)
select ('1e000000-0000-0000-0000-00000000d0' || lpad(n::text, 2, '0'))::uuid, '1e000000-0000-0000-0000-00000000c002', 'qb' || n, '{a,b,c,d}', 0, 'facil' from generate_series(1, 10) n;
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-lim', 'Limite', 'd', array['testmat'], null, 'publicada', true, null, null, 1, 1, null,
  jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'assessment', 'title', 'Av limite', 'practice_target', 10, 'config', '{"pass_pct":70}'::jsonb,
    'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000c002')))) as tlim \gset
select id as slim from learning_track_steps where track_id = :'tlim' \gset
reset role;
insert into user_question_progress (user_id, question_id, is_correct)
select '1e000000-0000-0000-0000-000000000001', ('1e000000-0000-0000-0000-00000000d0' || lpad(n::text, 2, '0'))::uuid, n <= 6 from generate_series(1, 10) n;
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'slim', 'practice_done')) = 'PT422|pass_score_not_reached|correct=6;answered=10;required_pct=70', '6/10 (60%) recusado');
reset role;
update user_question_progress set is_correct = true where user_id = '1e000000-0000-0000-0000-000000000001' and question_id = '1e000000-0000-0000-0000-00000000d007';
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(record_track_step_progress(:'slim'::uuid, 'practice_done')->>'state' = 'completed', '7/10 (exatamente 70%) aprovado');
\echo TESTES PASSARAM
