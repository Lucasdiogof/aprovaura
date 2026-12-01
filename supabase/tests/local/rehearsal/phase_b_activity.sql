-- Atividade DEPOIS da migração (antes do rollback da fase B): responsável decide pela página nova sobre um pedido migrado.
\set ON_ERROR_STOP on
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
select t_ok(guardian_decide((select token from fx.tok where name = 'pending_valid'), false, true, true, null)->>'state' = 'granted', '5a decidir sobre token antigo pendente funciona');
select t_ok(_guardian_scope_ok('11111111-0000-0000-0000-000000000006', 'share'), '5b autorização de compartilhamento registrada');
select guardian_set_scope((select token from fx.tok where name = 'confirmed'), 'share', false);
select t_ok(not _student_shares('11111111-0000-0000-0000-000000000005'), '5c responsável revoga pelo link antigo');
