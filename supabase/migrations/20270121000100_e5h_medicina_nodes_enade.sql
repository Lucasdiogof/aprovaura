-- E5h: vincula os 8 nos de topico de medicina a categoria ENADE (hoje so 'concurso'), para que questoes ENADE de medicina aparecam na navegacao por topico.
-- NAO APLICAR sem autorizacao do dono. Aditiva e idempotente: so insere em catalog_node_categories (nenhum no, titulo ou questao muda; nenhuma categoria e removida).
-- Ids lidos da producao em 2026-12-28 (SELECT read-only; tool/content/curriculum/topicos_servidor.json). So vincula no que existe (where exists), nunca cria no.
-- Antes: tool/db/checkup_medicina_enade.sql (esperado: 8 nos, 0 com enade). Depois: o mesmo (8 com enade). Reverter: supabase/rollbacks/20270121000100_e5h_medicina_nodes_enade.down.sql
begin;

insert into catalog_node_categories (catalog_node_id, category)
select n.id, 'enade'
from catalog_nodes n
join (values
    ('8a17f69f-923f-0496-e91d-afba1c010ffb'),
    ('1d639b0a-2eba-03aa-9395-5596b7e1f978'),
    ('5ddc35b6-b6f5-9596-9e81-a9eecbd341d1'),
    ('f6276dd1-6303-9ed0-8a6b-d83c550ce457'),
    ('22f41a9b-cfc8-db15-4f88-5876bbd006ec'),
    ('62dfa3c1-e836-ee04-a407-0835a36fb31e'),
    ('33a9daf0-cbc7-12d9-5b4c-460fbd1ac6d3'),
    ('34b5e5bb-b47c-fb9e-16a3-ae6d1c3900f8')
) v(id) on n.id = v.id::uuid
where n.subject = 'medicina' and n.parent_id is null
on conflict (catalog_node_id, category) do nothing;

commit;
