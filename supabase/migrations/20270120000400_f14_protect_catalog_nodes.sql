-- F14: apagar um no de catalogo nunca leva conteudo ou progresso junto (hoje questions cai em cascata).
-- Vale tambem para a cascata a partir do no pai.
begin;

create or replace function app_private.guard_catalog_node_delete() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if exists (select 1 from questions where catalog_node_id = old.id)
     or exists (select 1 from theory_sheets where catalog_node_id = old.id)
     or exists (select 1 from flashcards where catalog_node_id = old.id)
     or exists (select 1 from user_region_progress where catalog_node_id = old.id)
     or exists (select 1 from learning_track_step_nodes where catalog_node_id = old.id) then
    raise exception 'catalog_node % tem questoes, fichas, flashcards, trilhas ou progresso', old.id
      using errcode = 'foreign_key_violation';
  end if;
  return old;
end $$;
revoke all on function app_private.guard_catalog_node_delete() from public, anon, authenticated;

drop trigger if exists guard_catalog_node_delete on public.catalog_nodes;
create trigger guard_catalog_node_delete before delete on public.catalog_nodes
  for each row execute function app_private.guard_catalog_node_delete();

commit;
