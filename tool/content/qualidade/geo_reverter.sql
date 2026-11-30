-- reverte os movimentos de nó do lote geo_nos_20261201 (só se o nó atual == depois)
with g as (select * from public.editorial_revisao_log where lote='geo_nos_20261201' and campo='catalog_node_id' and revertido_em is null),
up as (update public.questions t set catalog_node_id=(g.antes #>> '{}')::uuid from g where t.id=g.row_id and to_jsonb(t.catalog_node_id) is not distinct from g.depois returning g.id),
mk as (update public.editorial_revisao_log l set revertido_em=now() from up where l.id=up.id returning 1)
select (select count(*) from g) alvo,(select count(*) from up) revertidos;
