begin;
drop trigger if exists guard_catalog_node_delete on public.catalog_nodes;
drop function if exists app_private.guard_catalog_node_delete();
commit;
