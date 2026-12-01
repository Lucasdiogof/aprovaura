-- Parte 2 do teste (nao e test_*.sql de proposito): roda DEPOIS de test_legacy_gate.sql + o .down, na mesma sessao:
--   cat test_legacy_gate.sql ../../rollbacks/20261230000102_content_gate.down.sql legacy_gate_after_rollback.part.sql | docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1
\set A '''00000000-0000-0000-0000-0000000000c2'''
\set F '''00000000-0000-0000-0000-0000000000c3'''
\set O '''00000000-0000-0000-0000-0000000000c1'''
-- 4. ROLLBACK restaura (aplica o .down e reverifica) -------------------------------------------------------------------
select set_config('request.headers', '{"user-agent":"curl"}', false);
select t_ok(t_rows(:F, 'questions') = 2 and t_rows(null, 'servable_questions') = 2, 'rollback: RLS/view voltam a abrir leitura publica');
update commercial_config set legacy_grace_until = null;
select t_ok(t_gate(:O, '/questions') = '', 'rollback: excecao original (cabecalho omitido) volta');
select t_ok(t_gate(:F, '/questions') = '', 'rollback: conta nova sem cabecalho tambem volta a passar (comportamento anterior)');
select set_config('request.headers', '{"x-aura-client":"1"}', false);
select t_ok(t_gate(:F, '/questions') = 'PT402', 'rollback: com cabecalho o hook segue exigindo acesso');

\echo TODOS OS TESTES PASSARAM
