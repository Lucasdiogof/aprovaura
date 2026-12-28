-- Checkup SOMENTE LEITURA do vinculo ENADE dos nos de medicina (E5h). Nao grava nada. Rode em transacao read only.
-- Esperado ANTES da migration: nos=8, com_enade=0, com_concurso=8. DEPOIS: nos=8, com_enade=8, com_concurso=8.
select count(*)                                                        as nos,
       count(*) filter (where 'enade'    = any(cats))                  as com_enade,
       count(*) filter (where 'concurso' = any(cats))                  as com_concurso
from (
  select n.id, coalesce(array_agg(c.category) filter (where c.category is not null), '{}') as cats
  from catalog_nodes n
  left join catalog_node_categories c on c.catalog_node_id = n.id
  where n.subject = 'medicina' and n.parent_id is null
  group by n.id
) t;

-- Nos de medicina que ficaram sem 'enade' (vazio = ok depois da migration)
select n.id, n.title
from catalog_nodes n
where n.subject = 'medicina' and n.parent_id is null
  and not exists (select 1 from catalog_node_categories c where c.catalog_node_id = n.id and c.category = 'enade')
order by n.order_index;
