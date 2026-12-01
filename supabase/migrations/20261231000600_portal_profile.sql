-- Meu perfil (portal): o próprio usuário edita SÓ o nome de exibição, por RPC security definer.
-- Aditiva: nenhuma tabela/coluna nova. Papel, status de parceria, comissão e permissões vivem em app_admins/partners
-- (travadas por app_lock_tables, sem acesso direto) e esta RPC não as toca.
create or replace function update_my_profile_name(p_name text) returns text
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_name text := btrim(coalesce(p_name, ''));
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if char_length(v_name) < 2 or char_length(v_name) > 80 then
    raise exception 'invalid name' using errcode = '22023';
  end if;
  insert into profiles (id, name) values (v_uid, v_name)
    on conflict (id) do update set name = excluded.name;
  return v_name;
end $$;

select app_grant_functions(array['update_my_profile_name'], array['authenticated']);
