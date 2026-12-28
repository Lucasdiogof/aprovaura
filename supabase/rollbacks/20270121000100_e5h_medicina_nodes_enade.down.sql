-- Rollback da E5h: remove SOMENTE o vinculo 'enade' dos 8 nos de medicina. Na leitura de 2026-12-28 nenhum deles tinha 'enade' antes da migration,
-- entao remover estas linhas devolve o estado anterior. O vinculo 'concurso' (e qualquer outro) nao e tocado.
begin;

delete from catalog_node_categories
where category = 'enade'
  and catalog_node_id in (
    '8a17f69f-923f-0496-e91d-afba1c010ffb'::uuid, '1d639b0a-2eba-03aa-9395-5596b7e1f978'::uuid, '5ddc35b6-b6f5-9596-9e81-a9eecbd341d1'::uuid, 'f6276dd1-6303-9ed0-8a6b-d83c550ce457'::uuid,
    '22f41a9b-cfc8-db15-4f88-5876bbd006ec'::uuid, '62dfa3c1-e836-ee04-a407-0835a36fb31e'::uuid, '33a9daf0-cbc7-12d9-5b4c-460fbd1ac6d3'::uuid, '34b5e5bb-b47c-fb9e-16a3-ae6d1c3900f8'::uuid
  );

commit;
