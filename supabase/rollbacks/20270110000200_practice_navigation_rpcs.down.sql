-- Reverte 20270110000200. As RPCs antigas nunca foram alteradas, entao apps antigos seguem funcionando.
drop function if exists public.practice_overview();
drop function if exists public.catalog_children_overview(text, uuid, text, text, text);
drop function if exists public.get_catalog_questions_page(uuid, text, text, text, integer, uuid, integer);
drop index if exists public.questions_node_order_id_idx;
