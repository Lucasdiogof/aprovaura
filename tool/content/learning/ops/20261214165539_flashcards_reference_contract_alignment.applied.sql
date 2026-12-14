-- Align reference validation with schema_referencia.json 1.1.0; no change to review or publication.
do $alignment$
declare original text; patched text; previous_acl aclitem[]; previous_owner oid; previous_config text[];
begin
 select pg_get_functiondef(oid),proacl,proowner,proconfig into strict original,previous_acl,previous_owner,previous_config from pg_proc where oid='public.content_upsert_flashcard(jsonb)'::regprocedure;
 if position($old$if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then$old$ in original)=0 or length(original)-length(replace(original,$old$if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then$old$,''))<>length($old$if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then$old$) then
   raise exception 'unexpected_flashcard_import_definition';
 end if;
 patched:=replace(original,$old$if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then$old$,$new$if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where
   jsonb_typeof(v) is distinct from 'object'
   or jsonb_typeof(v->'source') is distinct from 'string' or length(v->>'source') not between 3 and 600
   or jsonb_typeof(v->'citation') is distinct from 'string' or length(v->>'citation') not between 3 and 600
   or (v ? 'type' and (jsonb_typeof(v->'type') is distinct from 'string' or v->>'type' not in ('legislacao','norma_oficial','site_oficial','artigo','livro','curricular','outro')))
   or (v ? 'url' and (jsonb_typeof(v->'url') is distinct from 'string' or length(v->>'url')>600 or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$'))
   or (v->>'type' in ('legislacao','norma_oficial','site_oficial','artigo') and not (v ? 'url'))
 ) then$new$);
 execute patched;
 if not exists(select 1 from pg_proc where oid='public.content_upsert_flashcard(jsonb)'::regprocedure and proacl is not distinct from previous_acl and proowner=previous_owner and proconfig is not distinct from previous_config and prosecdef) then raise exception 'flashcard_security_changed'; end if;
 if has_function_privilege('anon','public.content_upsert_flashcard(jsonb)','execute') or has_function_privilege('authenticated','public.content_upsert_flashcard(jsonb)','execute') or not has_function_privilege('service_role','public.content_upsert_flashcard(jsonb)','execute') then raise exception 'flashcard_acl_changed'; end if;
end $alignment$;
-- Transactional regression: use a real catalog node, but roll back the synthetic record.
do $tests$
declare rec jsonb; trial jsonb; fid text; err text; invalid jsonb; bad_refs jsonb[]:=array[
 '[{"source":"Fonte de teste","citation":"Capítulo 1","type":"artigo"}]'::jsonb,
 '[{"source":"Fonte de teste","citation":"Capítulo 1","type":"livro","url":"http://example.invalid"}]'::jsonb,
 '[{"source":"Fonte de teste","citation":"Capítulo 1","type":"livro","url":null}]'::jsonb,
 '[{"source":"x","citation":"Capítulo 1","type":"livro"}]'::jsonb,
 '[{"source":"Fonte de teste","citation":"Capítulo 1","type":"inventado"}]'::jsonb
];
begin
 select v.record into rec from public.flashcard_versions v join public.flashcards f on f.id=v.flashcard_id and f.version=v.version
 where not exists(select 1 from public.flashcards x where x.id='FC-'||f.subject||'-'||left(f.catalog_node_id::text,8)||'-9999') order by f.id limit 1;
 if rec is null then raise exception 'regression_fixture_missing'; end if;
 fid:='FC-'||(rec->>'subject')||'-'||left(rec->>'catalog_node_id',8)||'-9999';
 rec:=rec||jsonb_build_object('id',fid,'version',1,'review_state','rascunho','requires_human_review',true,'published',false,'record_type','flashcard','references','[{"source":"Livro de teste","citation":"Capítulo 1","type":"livro","verified":"nao_verificada"}]'::jsonb);
 begin
  if public.content_upsert_flashcard(rec)<>'inserted' then raise exception 'book_insert_failed'; end if;
  if public.content_upsert_flashcard(rec)<>'unchanged' then raise exception 'idempotence_failed'; end if;
  if not exists(select 1 from public.flashcards where id=fid and not published and requires_human_review and refs=rec->'references') then raise exception 'draft_or_references_not_preserved'; end if;
  foreach invalid in array bad_refs loop
    begin
      perform public.content_upsert_flashcard(rec||jsonb_build_object('version',2,'references',invalid));
      raise exception 'invalid_reference_accepted';
    exception when sqlstate 'PT400' then if SQLERRM<>'invalid_reference' then raise; end if; end;
  end loop;
  begin
   perform public.content_upsert_flashcard(rec||jsonb_build_object('version',2,'published',true));
   raise exception 'published_import_accepted';
  exception when sqlstate 'PT400' then if SQLERRM<>'invalid_flashcard_record' then raise; end if; end;
  raise sqlstate 'P0001' using message='rollback_flashcard_regression_fixture';
 exception when sqlstate 'P0001' then if SQLERRM<>'rollback_flashcard_regression_fixture' then raise; end if;
 end;
 if exists(select 1 from public.flashcards where id=fid) then raise exception 'fixture_leaked'; end if;
end $tests$;
