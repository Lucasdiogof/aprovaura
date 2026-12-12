-- Flashcards/SRS v1. Aditiva; nenhuma migration anterior alterada.
-- Nao aplicar em producao antes de QA, coordenacao e autorizacao.
create table public.flashcards (
  id text primary key,
  catalog_node_id uuid not null references public.catalog_nodes(id) on delete restrict,
  subject text not null,
  kind text not null check (kind in ('conceito','pergunta_resposta','formula','vocabulario','data','comparacao','regra','erro_frequente')),
  level text not null check (level in ('fundamental','intermediario','avancado')),
  front_md text not null check (length(front_md) between 1 and 600 and btrim(front_md)<>''),
  back_md text not null check (length(back_md) between 1 and 2000 and btrim(back_md)<>''),
  hint_md text check (length(hint_md)<=600),
  refs jsonb not null default '[]' check (jsonb_typeof(refs)='array'),
  tags jsonb not null default '[]' check (jsonb_typeof(tags)='array'),
  source_sheet_id text, -- source_id externo, pode chegar antes da ficha
  version integer not null check (version>=1),
  review_state text not null default 'rascunho' check (review_state in ('rascunho','revisada_ia','revisao_humana_pendente','aprovada','em_revisao','aposentada')),
  requires_human_review boolean not null default true,
  published boolean not null default false,
  reviewed_by uuid, -- immutable editorial audit identity; account deletion must not invalidate published cards
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (id ~ '^FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}$'),
  check (id like 'FC-'||subject||'-'||left(catalog_node_id::text,8)||'-%' and subject ~ '^[a-z0-9_]+$'),
  check (not published or (review_state='aprovada' and not requires_human_review and reviewed_at is not null and reviewed_by is not null))
);
create index flashcards_node_published_idx on public.flashcards(catalog_node_id,id) where published;
create index flashcards_subject_published_idx on public.flashcards(subject,id) where published;
create index flashcards_published_id_idx on public.flashcards(id) where published;
create table public.flashcard_categories (
  flashcard_id text not null references public.flashcards(id) on delete cascade,
  category text not null references public.content_categories(code),
  primary key(flashcard_id,category)
);
create index flashcard_categories_lookup_idx on public.flashcard_categories(category,flashcard_id);
create table public.flashcard_translations (
  flashcard_id text not null references public.flashcards(id) on delete cascade,
  locale text not null check (locale in ('en','es')),
  source_version integer not null check(source_version>=1),
  front_md text not null check (length(front_md) between 1 and 600 and btrim(front_md)<>''),
  back_md text not null check (length(back_md) between 1 and 2000 and btrim(back_md)<>''),
  hint_md text check(length(hint_md)<=600),
  revision integer not null default 1 check(revision>=1),
  approved boolean not null default false,
  reviewed_by uuid,
  reviewed_at timestamptz,
  check(not approved or (reviewed_by is not null and reviewed_at is not null)),
  primary key(flashcard_id,locale)
);
create table public.flashcard_translation_versions (
 flashcard_id text not null references public.flashcards(id) on delete restrict,
 locale text not null check(locale in ('en','es')),
 revision integer not null check(revision>=1),
 source_version integer not null check(source_version>=1),
 record jsonb not null,
 imported_at timestamptz not null default now(),
 primary key(flashcard_id,locale,revision)
);
create table public.flashcard_versions (
  flashcard_id text not null references public.flashcards(id) on delete restrict,
  version integer not null check(version>=1),
  record jsonb not null,
  imported_at timestamptz not null default now(),
  primary key(flashcard_id,version)
);
create table public.flashcard_import_batches (
 batch_id text primary key check(length(batch_id) between 1 and 160),
 digest text not null check(digest ~ '^[0-9a-f]{64}
  user_id uuid not null references auth.users(id) on delete cascade,
  flashcard_id text not null references public.flashcards(id) on delete restrict,
  state text not null check(state in ('learning','review','relearning')),
  due_at timestamptz not null,
  interval_days integer not null default 0 check(interval_days between 0 and 36500),
  ease numeric(4,2) not null default 2.50 check(ease between 1.30 and 3.50),
  reps integer not null default 0 check(reps>=0),
  lapses integer not null default 0 check(lapses>=0),
  first_reviewed_at timestamptz,
  last_reviewed_at timestamptz,
  last_review_id uuid,
  suspended boolean not null default false,
  primary key(user_id,flashcard_id)
);
create index user_flashcard_due_idx on public.user_flashcard_state(user_id,due_at,flashcard_id) where not suspended;
create index user_flashcard_new_today_idx on public.user_flashcard_state(user_id,first_reviewed_at) where first_reviewed_at is not null;
create index user_flashcard_state_card_idx on public.user_flashcard_state(flashcard_id);
create table public.user_flashcard_reviews (
  user_id uuid not null references auth.users(id) on delete cascade,
  id uuid not null,
  flashcard_id text not null references public.flashcards(id) on delete restrict,
  grade smallint not null check(grade between 1 and 4),
  content_version integer not null default 1 check(content_version>=1),
  reviewed_at timestamptz not null,
  duration_ms integer check(duration_ms between 0 and 86400000),
  algo text not null default 'sm2' check(algo='sm2'),
  algo_version integer not null default 1 check(algo_version=1),
  received_at timestamptz not null default now(),
  primary key(user_id,id)
);
create index user_flashcard_review_replay_idx on public.user_flashcard_reviews(user_id,flashcard_id,reviewed_at,id);
create index user_flashcard_review_history_idx on public.user_flashcard_reviews(user_id,reviewed_at desc,id desc);
create index user_flashcard_reviews_card_idx on public.user_flashcard_reviews(flashcard_id);
-- No client-side table access, even for authenticated users. All reads/writes via gated RPCs.
do $$
declare t text;
begin
 foreach t in array array['flashcards','flashcard_categories','flashcard_translations','flashcard_versions','flashcard_translation_versions','flashcard_import_batches','user_flashcard_state','user_flashcard_reviews'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('revoke all on public.%I from public, anon, authenticated, service_role',t);
 end loop;
 -- service role may inspect content but writes only through import/editorial RPCs.
 grant select on public.flashcards, public.flashcard_categories, public.flashcard_translations, public.flashcard_versions, public.flashcard_translation_versions,public.flashcard_import_batches to service_role;
end $$;

create function app_private.flashcard_require_access() returns uuid
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=auth.uid();
begin
 if u is null then raise sqlstate 'PT401' using message='authentication_required'; end if;
 if not coalesce(public.content_access_ok(),false) then raise sqlstate 'PT402' using message='premium_required'; end if;
 return u;
end $$;

-- Pure scheduler; ease in hundredths for exact Dart/SQL parity.
-- Reps=learning step while learning/relearning, review repetition count otherwise.
create function app_private.flashcard_sm2(
 p_id text,p_state text,p_days integer,p_ease integer,p_reps integer,p_lapses integer,p_grade integer,p_at timestamptz
) returns jsonb language plpgsql immutable strict set search_path=pg_catalog,pg_temp as $$
declare
 s text:=p_state; d integer:=p_days; e integer:=p_ease; r integer:=p_reps; l integer:=p_lapses;
 seconds bigint; base_days bigint; fuzz integer; i integer; h integer:=0;
begin
 if p_grade not between 1 and 4 or p_state not in ('learning','review','relearning') or p_days not between 0 and 36500
    or p_ease not between 130 and 350 or p_reps<0 or p_lapses<0 then
   raise exception 'invalid_scheduler_input' using errcode='22023';
 end if;
 if p_grade=1 then
   if s='review' then s:='relearning'; l:=l+1; end if;
   d:=0; r:=0; e:=greatest(130,e-20); seconds:=60;
 elsif p_grade=2 and s<>'review' then
   e:=greatest(130,e-15); seconds:=600; d:=0;
 elsif p_grade=3 and s<>'review' and r=0 then
   r:=1; d:=0; seconds:=600;
 else
   if s<>'review' then
     d:=case when p_grade=4 then 4 else 1 end; r:=1; s:='review';
     if p_grade=4 then e:=least(350,e+15); end if;
   else
     r:=r+1;
     if p_grade=2 then e:=greatest(130,e-15); base_days:=(d::bigint*120+50)/100;
     elsif p_grade=3 then base_days:=case when p_reps=1 then 6 else (d::bigint*e+50)/100 end;
     else e:=least(350,e+15); base_days:=(d::bigint*e*130+5000)/10000;
     end if;
     -- ASCII ID + reps -> deterministic -5..+5 percent, only for intervals >= 7 days.
     for i in 1..length(p_id) loop h:=(h+ascii(substr(p_id,i,1)))%11; end loop;
     fuzz:=(h+(r%11))%11-5;
     if base_days>=7 then base_days:=(base_days*(100+fuzz)+50)/100; end if;
     d:=least(36500::bigint,greatest(d::bigint+1,base_days))::integer;
   end if;
   seconds:=d::bigint*86400;
 end if;
 return jsonb_build_object('state',s,'interval_days',d,'ease_hundredths',e,'reps',r,'lapses',l,'due_at',p_at+make_interval(secs=>seconds::double precision));
end $$;

-- Full ordered replay for late events; caller holds per-user transaction lock.
create function app_private.flashcard_replay(p_user uuid,p_card text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare v jsonb:='{"state":"learning","interval_days":0,"ease_hundredths":250,"reps":0,"lapses":0}'::jsonb; ev record; first_at timestamptz; last_at timestamptz; last_id uuid;
begin
 for ev in select * from public.user_flashcard_reviews
   where user_id=p_user and flashcard_id=p_card order by reviewed_at,id loop
   v:=app_private.flashcard_sm2(p_card,v->>'state',(v->>'interval_days')::int,(v->>'ease_hundredths')::int,(v->>'reps')::int,(v->>'lapses')::int,ev.grade,ev.reviewed_at);
   first_at:=coalesce(first_at,ev.reviewed_at);
   last_at:=ev.reviewed_at; last_id:=ev.id;
 end loop;
 if last_at is null then return null; end if;
 insert into public.user_flashcard_state(user_id,flashcard_id,state,due_at,interval_days,ease,reps,lapses,first_reviewed_at,last_reviewed_at,last_review_id)
 values(p_user,p_card,v->>'state',(v->>'due_at')::timestamptz,(v->>'interval_days')::int,(v->>'ease_hundredths')::numeric/100,(v->>'reps')::int,(v->>'lapses')::int,first_at,last_at,last_id)
 on conflict(user_id,flashcard_id) do update set state=excluded.state,due_at=excluded.due_at,interval_days=excluded.interval_days,ease=excluded.ease,reps=excluded.reps,lapses=excluded.lapses,first_reviewed_at=excluded.first_reviewed_at,last_reviewed_at=excluded.last_reviewed_at,last_review_id=excluded.last_review_id;
 return v||jsonb_build_object('flashcard_id',p_card);
end $$;

-- Caller holds the same per-user lock as replay and suspension.
-- A batch is inserted first; fold only the suffix if no accepted event
-- precedes the stored watermark (timestamp + UUID, not receive order).
create function app_private.flashcard_advance(p_user uuid,p_card text,p_ids uuid[]) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
declare st public.user_flashcard_state%rowtype; ev record;
 v jsonb; first_at timestamptz; last_at timestamptz; last_id uuid;
begin
 select * into st from public.user_flashcard_state where user_id=p_user and flashcard_id=p_card;
 if st.last_reviewed_at is null or st.last_review_id is null or exists(
   select 1 from public.user_flashcard_reviews r where r.user_id=p_user and r.flashcard_id=p_card
   and r.id=any(p_ids) and (r.reviewed_at,r.id)<=(st.last_reviewed_at,st.last_review_id)
 ) then return app_private.flashcard_replay(p_user,p_card); end if;
 v:=jsonb_build_object('state',st.state,'interval_days',st.interval_days,'ease_hundredths',(st.ease*100)::int,'reps',st.reps,'lapses',st.lapses);
 first_at:=st.first_reviewed_at;
 for ev in select * from public.user_flashcard_reviews
   where user_id=p_user and flashcard_id=p_card and (reviewed_at,id)>(st.last_reviewed_at,st.last_review_id)
   order by reviewed_at,id loop
   v:=app_private.flashcard_sm2(p_card,v->>'state',(v->>'interval_days')::int,(v->>'ease_hundredths')::int,(v->>'reps')::int,(v->>'lapses')::int,ev.grade,ev.reviewed_at);
   last_at:=ev.reviewed_at; last_id:=ev.id;
 end loop;
 if last_id is null then return null; end if;
 update public.user_flashcard_state set state=v->>'state',due_at=(v->>'due_at')::timestamptz,
 interval_days=(v->>'interval_days')::int,ease=(v->>'ease_hundredths')::numeric/100,
 reps=(v->>'reps')::int,lapses=(v->>'lapses')::int,first_reviewed_at=first_at,
 last_reviewed_at=last_at,last_review_id=last_id where user_id=p_user and flashcard_id=p_card;
 return v||jsonb_build_object('flashcard_id',p_card);
end $;

create function public.submit_flashcard_reviews(p_reviews jsonb) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); item jsonb; eid uuid; card text; g integer; t timestamptz; ms integer; ver integer; actual_version integer;
 existing public.user_flashcard_reviews%rowtype; affected text[]:='{}'; accepted_ids uuid[]:='{}'; accepted jsonb:='[]'; duplicates jsonb:='[]'; rejected jsonb:='[]'; due jsonb:='[]'; n timestamptz:=clock_timestamp(); result jsonb;
begin
 if jsonb_typeof(p_reviews) is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_review_batch'; end if;
 if jsonb_array_length(p_reviews)>200 then raise sqlstate 'PT400' using message='invalid_review_batch'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcards:'||u::text,0));
 for item in select value from jsonb_array_elements(p_reviews) loop
  begin
   eid:=(item->>'id')::uuid; card:=item->>'flashcard_id'; g:=(item->>'grade')::int;
   t:=(item->>'reviewed_at')::timestamptz; ms:=(item->>'duration_ms')::int; ver:=(item->>'content_version')::int;
   if item ? 'owner_id' and (item->>'owner_id') is distinct from u::text then raise exception 'wrong_account' using errcode='22023'; end if;
   if eid is null or card is null or g is null or g not between 1 and 4 or t is null or not isfinite(t)
      or coalesce(item->>'reviewed_at','') !~ '(Z|[+-][0-9]{2}:[0-9]{2})$'
      or (ms is not null and ms not between 0 and 86400000) then
     raise exception 'invalid_review' using errcode='22023';
   end if;
   select * into existing from public.user_flashcard_reviews where user_id=u and id=eid;
   if found then
     if existing.flashcard_id=card and existing.grade=g and existing.reviewed_at=t and existing.duration_ms is not distinct from ms and (ver is null or existing.content_version=ver) then
       duplicates:=duplicates||jsonb_build_array(eid); continue;
     end if;
     raise exception 'event_id_conflict' using errcode='22023';
   end if;
   if t>n+interval '5 minutes' or t<n-interval '90 days' then raise exception 'invalid_review_time' using errcode='22023'; end if;
   select version into actual_version from public.flashcards where id=card and published for share;
   if not found then raise exception 'flashcard_unavailable' using errcode='22023'; end if;
   if ver is not null and ver<>actual_version then raise exception 'flashcard_version_changed' using errcode='22023'; end if;
   insert into public.user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at,duration_ms,content_version) values(u,eid,card,g,t,ms,actual_version);
   accepted:=accepted||jsonb_build_array(eid); accepted_ids:=array_append(accepted_ids,eid);
   if not card=any(affected) then affected:=array_append(affected,card); end if;
  exception when data_exception or check_violation then
    rejected:=rejected||jsonb_build_array(jsonb_build_object('id',item->>'id','reason',case when sqlstate='22023' then sqlerrm else 'invalid_review' end));
  end;
 end loop;
 foreach card in array affected loop
   result:=app_private.flashcard_advance(u,card,accepted_ids);
   due:=due||jsonb_build_array(result);
 end loop;
 return jsonb_build_object('accepted',accepted,'duplicates',duplicates,'rejected',rejected,'next_due',due);
end $$;

-- Service-only, single record atomic import. Same version and same payload = no-op.
-- Changes require a higher version, and return the card to human review.
-- Independent translation import: no base mutation; exact replay is a no-op.
-- Older source versions are refused; a changed translation needs its own approval.
create function public.content_upsert_flashcard_translation(p_record jsonb) returns text
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
declare fid text:=p_record->>'target_id'; loc text:=p_record->>'locale'; ver int:=(p_record->>'source_version')::int; current_ver int; rev int; payload jsonb;
begin
 if jsonb_typeof(p_record) is distinct from 'object' or fid is null or loc is null or loc not in ('en','es') or ver is null or ver<1
 or coalesce(p_record->>'target_type','')<>'flashcard' or coalesce(p_record->>'record_type','traducao')<>'traducao'
 or coalesce(p_record->>'review_state','rascunho') not in ('rascunho','revisada_ia')
 or coalesce(p_record->'published','false')<>'false'::jsonb or coalesce(p_record->'reviewed_by_human','false')<>'false'::jsonb
 or coalesce(p_record->'human_reviewed_at','null')<>'null'::jsonb
 or jsonb_typeof(p_record->'front_md') is distinct from 'string' or jsonb_typeof(p_record->'back_md') is distinct from 'string'
 then raise sqlstate 'PT400' using message='invalid_translation'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||fid,0));
 select version into current_ver from public.flashcards where id=fid for update;
 if not found then raise sqlstate 'PT409' using message='flashcard_unavailable'; end if;
 payload:=jsonb_build_object('front_md',p_record->>'front_md','back_md',p_record->>'back_md','hint_md',p_record->>'hint_md');
 if exists(select 1 from public.flashcard_translation_versions where flashcard_id=fid and locale=loc and source_version=ver and record=payload)
 then return 'unchanged'; end if;
 if ver<>current_ver then raise sqlstate 'PT409' using message='translation_source_version_conflict'; end if;
 select coalesce(max(revision),0)+1 into rev from public.flashcard_translation_versions where flashcard_id=fid and locale=loc;
 insert into public.flashcard_translations(flashcard_id,locale,source_version,front_md,back_md,hint_md,revision)
 values(fid,loc,ver,p_record->>'front_md',p_record->>'back_md',p_record->>'hint_md',rev)
 on conflict(flashcard_id,locale) do update set source_version=excluded.source_version,front_md=excluded.front_md,back_md=excluded.back_md,hint_md=excluded.hint_md,revision=excluded.revision,approved=false,reviewed_by=null,reviewed_at=null;
 insert into public.flashcard_translation_versions values(fid,loc,rev,ver,payload,now());
 return case when rev=1 then 'inserted' else 'updated' end;
end $;

create function public.content_review_flashcard_translation(p_id text,p_locale text,p_source_version int,p_revision int,p_reviewer uuid,p_approve boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
begin
 if p_reviewer is null or p_approve is null or not exists(select 1 from auth.users where id=p_reviewer) or not exists(select 1 from public.app_admins where user_id=p_reviewer)
 then raise sqlstate 'PT400' using message='reviewer_required'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||p_id,0));
 update public.flashcard_translations t set approved=p_approve,reviewed_by=p_reviewer,reviewed_at=now()
 where t.flashcard_id=p_id and t.locale=p_locale and t.source_version=p_source_version and t.revision=p_revision
 and exists(select 1 from public.flashcards f where f.id=p_id and f.version=p_source_version);
 if not found then raise sqlstate 'PT409' using message='translation_version_conflict'; end if;
end $;

create function public.content_upsert_flashcard(p_record jsonb) returns text
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare fid text:=p_record->>'id'; node uuid:=(p_record->>'catalog_node_id')::uuid; sub text:=p_record->>'subject';
 ver integer:=(p_record->>'version')::integer; oldver integer; oldrecord jsonb; tr record; normalized jsonb;
begin
 if jsonb_typeof(p_record) is distinct from 'object' or fid is null or node is null or sub is null or ver is null or ver<1
   or fid !~ '^FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}$'
   or left(fid,length('FC-'||sub||'-'||left(node::text,8)||'-')) <> 'FC-'||sub||'-'||left(node::text,8)||'-'
   or coalesce(p_record->>'record_type','flashcard')<>'flashcard'
   or coalesce(p_record->>'review_state','') not in ('rascunho','revisada_ia')
   or jsonb_typeof(p_record->'requires_human_review') is distinct from 'boolean'
   or coalesce(p_record->'published','false') <> 'false'::jsonb
   or coalesce(p_record->'reviewed_by_human','false') <> 'false'::jsonb
   or coalesce(p_record->'human_reviewed_at','null') <> 'null'::jsonb then
   raise sqlstate 'PT400' using message='invalid_flashcard_record';
 end if;
 if not exists(select 1 from public.catalog_nodes where id=node and subject=sub) then raise sqlstate 'PT400' using message='invalid_catalog_node'; end if;
 if jsonb_typeof(p_record->'categories') is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_categories'; end if;
 if jsonb_array_length(p_record->'categories')=0 or exists(select 1 from jsonb_array_elements_text(p_record->'categories') c(v) where v not in ('enem','vestibular','concurso') or v is null)
   or (select count(distinct v) from jsonb_array_elements_text(p_record->'categories') c(v))<>jsonb_array_length(p_record->'categories') then
   raise sqlstate 'PT400' using message='invalid_categories';
 end if;
 if jsonb_typeof(coalesce(p_record->'references','[]'))<>'array' or jsonb_typeof(coalesce(p_record->'translations','{}'))<>'object' then raise sqlstate 'PT400' using message='invalid_flashcard_metadata'; end if;
 if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then
   raise sqlstate 'PT400' using message='invalid_reference';
 end if;
 normalized:=p_record-'record_type'-'published'-'reviewed_by_human'-'human_reviewed_at'-'translations';
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||fid,0));
 select version into oldver from public.flashcards where id=fid for update;
 if found then
   select record into oldrecord from public.flashcard_versions where flashcard_id=fid and version=ver;
   if oldrecord=normalized then
     if ver=oldver then
       for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
         perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
       end loop;
     end if;
     return 'unchanged';
   end if;
   if ver<=oldver then raise sqlstate 'PT409' using message='flashcard_version_conflict'; end if;
   if exists(select 1 from public.flashcards where id=fid and (catalog_node_id<>node or subject<>sub)) then raise sqlstate 'PT409' using message='flashcard_identity_conflict'; end if;
 end if;
 insert into public.flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,hint_md,refs,tags,source_sheet_id,version,review_state,requires_human_review)
 values(fid,node,sub,p_record->>'kind',p_record->>'level',p_record->>'front_md',p_record->>'back_md',p_record->>'hint_md',coalesce(p_record->'references','[]'),coalesce(p_record->'tags','[]'),p_record->>'source_sheet_id',ver,p_record->>'review_state',true)
 on conflict(id) do update set kind=excluded.kind,level=excluded.level,front_md=excluded.front_md,back_md=excluded.back_md,hint_md=excluded.hint_md,refs=excluded.refs,tags=excluded.tags,source_sheet_id=excluded.source_sheet_id,version=excluded.version,review_state=excluded.review_state,requires_human_review=true,published=false,reviewed_by=null,reviewed_at=null,updated_at=now();
 insert into public.flashcard_versions(flashcard_id,version,record) values(fid,ver,normalized);
 delete from public.flashcard_categories where flashcard_id=fid;
 insert into public.flashcard_categories select fid,value from jsonb_array_elements_text(p_record->'categories');
 for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
   perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
 end loop;
 return case when oldver is null then 'inserted' else 'updated' end;
end $$;

-- Explicit editorial action. Not granted to application clients. Operator identity
-- supplied by trusted back office; require an actual auth user and exact version.
create function public.content_review_flashcard(p_id text,p_version integer,p_reviewer uuid,p_publish boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
begin
 if p_reviewer is null or p_publish is null or not exists(select 1 from auth.users where id=p_reviewer) or not exists(select 1 from public.app_admins where user_id=p_reviewer) then raise sqlstate 'PT400' using message='reviewer_required'; end if;
 update public.flashcards set review_state=case when p_publish then 'aprovada' else 'em_revisao' end,
 requires_human_review=not p_publish,published=p_publish,reviewed_by=p_reviewer,reviewed_at=now(),updated_at=now()
 where id=p_id and version=p_version;
 if not found then raise sqlstate 'PT409' using message='flashcard_version_conflict'; end if;
end $$;

-- Home: scans only this user's due index, never the entire catalog.
create function public.get_due_summary(p_category text default null) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 select jsonb_build_object('due_now',count(*) filter(where s.due_at<=now()),'due_today',count(*)) into result
 from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
 where s.user_id=u and not s.suspended and s.due_at<(((now() at time zone 'America/Sao_Paulo')::date+1)::timestamp at time zone 'America/Sao_Paulo')
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category));
 return result;
end $$;

-- Compact overview, no Markdown; counts per exact curriculum node.
create function public.get_flashcard_overview(p_category text default null,p_locale text default 'pt-BR') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 -- Aggregate published totals independently of sparse user progress; no
 -- lookup of a user's state for every published card. Both sides join at node granularity.
 with totals as (
   select f.subject,f.catalog_node_id,count(*) as total
   from public.flashcards f where f.published and
   (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
   group by f.subject,f.catalog_node_id
 ), personal as (
   select f.catalog_node_id,count(*) as interacted,
   count(*) filter(where s.first_reviewed_at is not null) as studied,
   count(*) filter(where not s.suspended and s.due_at<=now()) as due,
   count(*) filter(where s.state='review' and not s.suspended) as learned
   from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
   where s.user_id=u and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
   group by f.catalog_node_id
 )
 select coalesce(jsonb_agg(jsonb_build_object('subject',a.subject,'catalog_node_id',a.catalog_node_id,
 'node_title',coalesce(tr.title,n.title),'total',a.total,'due',coalesce(p.due,0),
 'new_available',a.total-coalesce(p.interacted,0),'studied',coalesce(p.studied,0),'learned',coalesce(p.learned,0))
 order by a.subject,coalesce(tr.title,n.title),a.catalog_node_id),'[]') into result
 from totals a join public.catalog_nodes n on n.id=a.catalog_node_id
 left join public.catalog_node_translations tr on tr.catalog_node_id=n.id and tr.locale=p_locale
 left join personal p on p.catalog_node_id=a.catalog_node_id;
 return result;
end $$;

-- Due first; fill remaining slots with stable ordered new cards. Daily new
-- budget is a soft queue-selection budget (not a write rejection for offline).
create function public.get_flashcard_session(p_node_id uuid default null,p_subject text default null,p_category text default null,p_locale text default 'pt-BR',p_limit integer default 20,p_new_limit integer default 10,p_mode text default 'mixed') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb; lim integer:=least(100,greatest(1,coalesce(p_limit,20))); fresh integer;
begin
 if p_mode is null or p_mode not in ('mixed','due','new') then raise sqlstate 'PT400' using message='invalid_session_mode'; end if;
 select greatest(0,greatest(0,coalesce(p_new_limit,10))-count(*)::integer) into fresh
 from public.user_flashcard_state s where s.user_id=u and
 s.first_reviewed_at >= (date_trunc('day',now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo');
 with due as materialized (
 select f.id,s.due_at,0 as priority
 from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id
 where p_mode<>'new' and s.user_id=u and not s.suspended and s.due_at<=now() and f.published
 and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 order by s.due_at,f.id limit lim
 ), fresh_cards as (
 select f.id,null::timestamptz as due_at,1 as priority from public.flashcards f
 where p_mode<>'due' and f.published and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 and not exists(select 1 from public.user_flashcard_state s where s.user_id=u and s.flashcard_id=f.id)
 order by f.id limit (select least(fresh,lim-count(*)::integer) from due)
 ), chosen as (select * from due union all select * from fresh_cards)
 select coalesce(jsonb_agg(jsonb_build_object(
 'id',f.id,'catalog_node_id',f.catalog_node_id,'subject',f.subject,'kind',f.kind,'level',f.level,'version',f.version,
 'front_md',coalesce(t.front_md,f.front_md),'back_md',coalesce(t.back_md,f.back_md),
 'hint_md',case when t.locale is null then f.hint_md else t.hint_md end,
 'requested_locale_served',coalesce(p_locale,'pt-BR')='pt-BR' or t.locale is not null,'translation_revision',coalesce(t.revision,0),
 'state',s.state,'due_at',s.due_at,'interval_days',coalesce(s.interval_days,0),'ease',coalesce(s.ease,2.50),'reps',coalesce(s.reps,0),'lapses',coalesce(s.lapses,0))
 order by ch.priority,ch.due_at,ch.id),'[]') into result
 from chosen ch join public.flashcards f on f.id=ch.id
 left join public.flashcard_translations t on t.flashcard_id=f.id and t.locale=p_locale and t.source_version=f.version and t.approved
 left join public.user_flashcard_state s on s.user_id=u and s.flashcard_id=f.id;
 return result;
end $$;

create function public.set_flashcard_suspended(p_flashcard_id text,p_value boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access();
begin
 if p_value is null then raise sqlstate 'PT400' using message='invalid_suspension'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcards:'||u::text,0));
 perform 1 from public.flashcards where id=p_flashcard_id and published for share;
 if not found then raise sqlstate 'PT409' using message='flashcard_unavailable'; end if;
 insert into public.user_flashcard_state(user_id,flashcard_id,state,due_at,suspended)
 values(u,p_flashcard_id,'learning',now(),p_value)
 on conflict(user_id,flashcard_id) do update set suspended=excluded.suspended;
end $$;

create function public.get_flashcard_history(p_before timestamptz default null,p_before_id uuid default null,p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 if (p_before is null)<>(p_before_id is null) then raise sqlstate 'PT400' using message='invalid_cursor'; end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.reviewed_at desc,q.id desc),'[]') into result from (
 select r.id,r.flashcard_id,r.grade,r.reviewed_at,r.duration_ms,r.content_version,r.algo,r.algo_version from public.user_flashcard_reviews r
 join public.flashcards f on f.id=r.flashcard_id and f.published
 where r.user_id=u and (p_before is null or (r.reviewed_at,r.id)<(p_before,p_before_id))
 order by r.reviewed_at desc,r.id desc limit least(100,greatest(1,coalesce(p_limit,50)))) q;
 return result;
end $$;

revoke all on function app_private.flashcard_require_access(), app_private.flashcard_sm2(text,text,integer,integer,integer,integer,integer,timestamptz), app_private.flashcard_replay(uuid,text), app_private.flashcard_advance(uuid,text,uuid[]) from public,anon,authenticated,service_role;
revoke all on function public.content_upsert_flashcard_translation(jsonb), public.content_review_flashcard_translation(text,text,int,int,uuid,boolean), public.content_upsert_flashcard(jsonb), public.content_review_flashcard(text,integer,uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.content_upsert_flashcard_translation(jsonb), public.content_review_flashcard_translation(text,text,int,int,uuid,boolean), public.content_upsert_flashcard(jsonb), public.content_review_flashcard(text,integer,uuid,boolean) to service_role;
revoke all on function public.submit_flashcard_reviews(jsonb), public.get_due_summary(text), public.get_flashcard_overview(text,text), public.get_flashcard_session(uuid,text,text,text,integer,integer,text), public.set_flashcard_suspended(text,boolean), public.get_flashcard_history(timestamptz,uuid,integer) from public,anon,authenticated,service_role;
grant execute on function public.submit_flashcard_reviews(jsonb), public.get_due_summary(text), public.get_flashcard_overview(text,text), public.get_flashcard_session(uuid,text,text,text,integer,integer,text), public.set_flashcard_suspended(text,boolean), public.get_flashcard_history(timestamptz,uuid,integer) to authenticated;

-- Validate exact cached content on reconnect; no text or unapproved metadata.
-- Missing/unpublished/version-mismatched entries are omitted/false.
create function public.validate_flashcard_session(p_cards jsonb,p_locale text default 'pt-BR') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 if jsonb_typeof(p_cards) is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_session'; end if;
 if jsonb_array_length(p_cards)>100 then raise sqlstate 'PT400' using message='invalid_session'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',f.id,'version',f.version,'translation_revision',coalesce(t.revision,0))),'[]') into result
 from public.flashcards f left join public.flashcard_translations t on t.flashcard_id=f.id and t.locale=p_locale and t.approved and t.source_version=f.version
 where f.published and f.id in (select value->>'id' from jsonb_array_elements(p_cards));
 return result;
end $;

-- Personal stats only: no full catalog scan, no invented retention rate.
create function public.get_flashcard_stats(p_category text default null) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $
declare u uuid:=app_private.flashcard_require_access(); result jsonb; day_start timestamptz:=(date_trunc('day',now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo'); day_end timestamptz:=(((now() at time zone 'America/Sao_Paulo')::date+1)::timestamp at time zone 'America/Sao_Paulo');
begin
 with personal as (
 select s.* from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
 where s.user_id=u and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 ), today as (
 select r.grade,count(*) n from public.user_flashcard_reviews r join public.flashcards f on f.id=r.flashcard_id and f.published
 where r.user_id=u and r.reviewed_at>=day_start and r.reviewed_at<day_end
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category)) group by r.grade
 )
 select jsonb_build_object('studied',count(*) filter(where first_reviewed_at is not null),
 'learned',count(*) filter(where state='review' and not suspended),
 'due',count(*) filter(where due_at<=now() and not suspended),
 'overdue',count(*) filter(where due_at<day_start and not suspended),
 'reviews_today',(select coalesce(sum(n),0) from today),
 'grades_today',(select coalesce(jsonb_object_agg(grade,n),'{}') from today)) into result from personal;
 return result;
end $;
revoke all on function public.validate_flashcard_session(jsonb,text),public.get_flashcard_stats(text) from public,anon,authenticated,service_role;
grant execute on function public.validate_flashcard_session(jsonb,text),public.get_flashcard_stats(text) to authenticated;


-- One ledger row for the whole transactional import, no personal data or body.
create function public.content_register_flashcard_batch(p_batch_id text,p_digest text,p_summary jsonb) returns text
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
declare previous text;
begin
 perform pg_advisory_xact_lock(hashtextextended('flashcard_batch:'||p_batch_id,0));
 select digest into previous from public.flashcard_import_batches where batch_id=p_batch_id;
 if found then
   if previous<>p_digest then raise sqlstate 'PT409' using message='flashcard_batch_conflict'; end if;
   return 'unchanged';
 end if;
 insert into public.flashcard_import_batches(batch_id,digest,summary) values(p_batch_id,p_digest,p_summary);
 return 'inserted';
end $;
revoke all on function public.content_register_flashcard_batch(text,text,jsonb) from public,anon,authenticated,service_role;
grant execute on function public.content_register_flashcard_batch(text,text,jsonb) to service_role;

notify pgrst,'reload schema';
),
 summary jsonb not null check(jsonb_typeof(summary)='object'),
 imported_at timestamptz not null default now()
);
create table public.user_flashcard_state (
  user_id uuid not null references auth.users(id) on delete cascade,
  flashcard_id text not null references public.flashcards(id) on delete restrict,
  state text not null check(state in ('learning','review','relearning')),
  due_at timestamptz not null,
  interval_days integer not null default 0 check(interval_days between 0 and 36500),
  ease numeric(4,2) not null default 2.50 check(ease between 1.30 and 3.50),
  reps integer not null default 0 check(reps>=0),
  lapses integer not null default 0 check(lapses>=0),
  first_reviewed_at timestamptz,
  last_reviewed_at timestamptz,
  last_review_id uuid,
  suspended boolean not null default false,
  primary key(user_id,flashcard_id)
);
create index user_flashcard_due_idx on public.user_flashcard_state(user_id,due_at,flashcard_id) where not suspended;
create index user_flashcard_new_today_idx on public.user_flashcard_state(user_id,first_reviewed_at) where first_reviewed_at is not null;
create index user_flashcard_state_card_idx on public.user_flashcard_state(flashcard_id);
create table public.user_flashcard_reviews (
  user_id uuid not null references auth.users(id) on delete cascade,
  id uuid not null,
  flashcard_id text not null references public.flashcards(id) on delete restrict,
  grade smallint not null check(grade between 1 and 4),
  content_version integer not null default 1 check(content_version>=1),
  reviewed_at timestamptz not null,
  duration_ms integer check(duration_ms between 0 and 86400000),
  algo text not null default 'sm2' check(algo='sm2'),
  algo_version integer not null default 1 check(algo_version=1),
  received_at timestamptz not null default now(),
  primary key(user_id,id)
);
create index user_flashcard_review_replay_idx on public.user_flashcard_reviews(user_id,flashcard_id,reviewed_at,id);
create index user_flashcard_review_history_idx on public.user_flashcard_reviews(user_id,reviewed_at desc,id desc);
create index user_flashcard_reviews_card_idx on public.user_flashcard_reviews(flashcard_id);
-- No client-side table access, even for authenticated users. All reads/writes via gated RPCs.
do $$
declare t text;
begin
 foreach t in array array['flashcards','flashcard_categories','flashcard_translations','flashcard_versions','flashcard_translation_versions','user_flashcard_state','user_flashcard_reviews'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('revoke all on public.%I from public, anon, authenticated, service_role',t);
 end loop;
 -- service role may inspect content but writes only through import/editorial RPCs.
 grant select on public.flashcards, public.flashcard_categories, public.flashcard_translations, public.flashcard_versions, public.flashcard_translation_versions to service_role;
end $$;

create function app_private.flashcard_require_access() returns uuid
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=auth.uid();
begin
 if u is null then raise sqlstate 'PT401' using message='authentication_required'; end if;
 if not coalesce(public.content_access_ok(),false) then raise sqlstate 'PT402' using message='premium_required'; end if;
 return u;
end $$;

-- Pure scheduler; ease in hundredths for exact Dart/SQL parity.
-- Reps=learning step while learning/relearning, review repetition count otherwise.
create function app_private.flashcard_sm2(
 p_id text,p_state text,p_days integer,p_ease integer,p_reps integer,p_lapses integer,p_grade integer,p_at timestamptz
) returns jsonb language plpgsql immutable strict set search_path=pg_catalog,pg_temp as $$
declare
 s text:=p_state; d integer:=p_days; e integer:=p_ease; r integer:=p_reps; l integer:=p_lapses;
 seconds bigint; base_days bigint; fuzz integer; i integer; h integer:=0;
begin
 if p_grade not between 1 and 4 or p_state not in ('learning','review','relearning') or p_days not between 0 and 36500
    or p_ease not between 130 and 350 or p_reps<0 or p_lapses<0 then
   raise exception 'invalid_scheduler_input' using errcode='22023';
 end if;
 if p_grade=1 then
   if s='review' then s:='relearning'; l:=l+1; end if;
   d:=0; r:=0; e:=greatest(130,e-20); seconds:=60;
 elsif p_grade=2 and s<>'review' then
   e:=greatest(130,e-15); seconds:=600; d:=0;
 elsif p_grade=3 and s<>'review' and r=0 then
   r:=1; d:=0; seconds:=600;
 else
   if s<>'review' then
     d:=case when p_grade=4 then 4 else 1 end; r:=1; s:='review';
     if p_grade=4 then e:=least(350,e+15); end if;
   else
     r:=r+1;
     if p_grade=2 then e:=greatest(130,e-15); base_days:=(d::bigint*120+50)/100;
     elsif p_grade=3 then base_days:=case when p_reps=1 then 6 else (d::bigint*e+50)/100 end;
     else e:=least(350,e+15); base_days:=(d::bigint*e*130+5000)/10000;
     end if;
     -- ASCII ID + reps -> deterministic -5..+5 percent, only for intervals >= 7 days.
     for i in 1..length(p_id) loop h:=(h+ascii(substr(p_id,i,1)))%11; end loop;
     fuzz:=(h+(r%11))%11-5;
     if base_days>=7 then base_days:=(base_days*(100+fuzz)+50)/100; end if;
     d:=least(36500::bigint,greatest(d::bigint+1,base_days))::integer;
   end if;
   seconds:=d::bigint*86400;
 end if;
 return jsonb_build_object('state',s,'interval_days',d,'ease_hundredths',e,'reps',r,'lapses',l,'due_at',p_at+make_interval(secs=>seconds::double precision));
end $$;

-- Full ordered replay for late events; caller holds per-user transaction lock.
create function app_private.flashcard_replay(p_user uuid,p_card text) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare v jsonb:='{"state":"learning","interval_days":0,"ease_hundredths":250,"reps":0,"lapses":0}'::jsonb; ev record; first_at timestamptz; last_at timestamptz; last_id uuid;
begin
 for ev in select * from public.user_flashcard_reviews
   where user_id=p_user and flashcard_id=p_card order by reviewed_at,id loop
   v:=app_private.flashcard_sm2(p_card,v->>'state',(v->>'interval_days')::int,(v->>'ease_hundredths')::int,(v->>'reps')::int,(v->>'lapses')::int,ev.grade,ev.reviewed_at);
   first_at:=coalesce(first_at,ev.reviewed_at);
   last_at:=ev.reviewed_at; last_id:=ev.id;
 end loop;
 if last_at is null then return null; end if;
 insert into public.user_flashcard_state(user_id,flashcard_id,state,due_at,interval_days,ease,reps,lapses,first_reviewed_at,last_reviewed_at,last_review_id)
 values(p_user,p_card,v->>'state',(v->>'due_at')::timestamptz,(v->>'interval_days')::int,(v->>'ease_hundredths')::numeric/100,(v->>'reps')::int,(v->>'lapses')::int,first_at,last_at,last_id)
 on conflict(user_id,flashcard_id) do update set state=excluded.state,due_at=excluded.due_at,interval_days=excluded.interval_days,ease=excluded.ease,reps=excluded.reps,lapses=excluded.lapses,first_reviewed_at=excluded.first_reviewed_at,last_reviewed_at=excluded.last_reviewed_at,last_review_id=excluded.last_review_id;
 return v||jsonb_build_object('flashcard_id',p_card);
end $$;

-- Caller holds the same per-user lock as replay and suspension.
-- A batch is inserted first; fold only the suffix if no accepted event
-- precedes the stored watermark (timestamp + UUID, not receive order).
create function app_private.flashcard_advance(p_user uuid,p_card text,p_ids uuid[]) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
declare st public.user_flashcard_state%rowtype; ev record;
 v jsonb; first_at timestamptz; last_at timestamptz; last_id uuid;
begin
 select * into st from public.user_flashcard_state where user_id=p_user and flashcard_id=p_card;
 if st.last_reviewed_at is null or st.last_review_id is null or exists(
   select 1 from public.user_flashcard_reviews r where r.user_id=p_user and r.flashcard_id=p_card
   and r.id=any(p_ids) and (r.reviewed_at,r.id)<=(st.last_reviewed_at,st.last_review_id)
 ) then return app_private.flashcard_replay(p_user,p_card); end if;
 v:=jsonb_build_object('state',st.state,'interval_days',st.interval_days,'ease_hundredths',(st.ease*100)::int,'reps',st.reps,'lapses',st.lapses);
 first_at:=st.first_reviewed_at;
 for ev in select * from public.user_flashcard_reviews
   where user_id=p_user and flashcard_id=p_card and (reviewed_at,id)>(st.last_reviewed_at,st.last_review_id)
   order by reviewed_at,id loop
   v:=app_private.flashcard_sm2(p_card,v->>'state',(v->>'interval_days')::int,(v->>'ease_hundredths')::int,(v->>'reps')::int,(v->>'lapses')::int,ev.grade,ev.reviewed_at);
   last_at:=ev.reviewed_at; last_id:=ev.id;
 end loop;
 if last_id is null then return null; end if;
 update public.user_flashcard_state set state=v->>'state',due_at=(v->>'due_at')::timestamptz,
 interval_days=(v->>'interval_days')::int,ease=(v->>'ease_hundredths')::numeric/100,
 reps=(v->>'reps')::int,lapses=(v->>'lapses')::int,first_reviewed_at=first_at,
 last_reviewed_at=last_at,last_review_id=last_id where user_id=p_user and flashcard_id=p_card;
 return v||jsonb_build_object('flashcard_id',p_card);
end $;

create function public.submit_flashcard_reviews(p_reviews jsonb) returns jsonb
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); item jsonb; eid uuid; card text; g integer; t timestamptz; ms integer; ver integer; actual_version integer;
 existing public.user_flashcard_reviews%rowtype; affected text[]:='{}'; accepted_ids uuid[]:='{}'; accepted jsonb:='[]'; duplicates jsonb:='[]'; rejected jsonb:='[]'; due jsonb:='[]'; n timestamptz:=clock_timestamp(); result jsonb;
begin
 if jsonb_typeof(p_reviews) is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_review_batch'; end if;
 if jsonb_array_length(p_reviews)>200 then raise sqlstate 'PT400' using message='invalid_review_batch'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcards:'||u::text,0));
 for item in select value from jsonb_array_elements(p_reviews) loop
  begin
   eid:=(item->>'id')::uuid; card:=item->>'flashcard_id'; g:=(item->>'grade')::int;
   t:=(item->>'reviewed_at')::timestamptz; ms:=(item->>'duration_ms')::int; ver:=(item->>'content_version')::int;
   if item ? 'owner_id' and (item->>'owner_id') is distinct from u::text then raise exception 'wrong_account' using errcode='22023'; end if;
   if eid is null or card is null or g is null or g not between 1 and 4 or t is null or not isfinite(t)
      or coalesce(item->>'reviewed_at','') !~ '(Z|[+-][0-9]{2}:[0-9]{2})$'
      or (ms is not null and ms not between 0 and 86400000) then
     raise exception 'invalid_review' using errcode='22023';
   end if;
   select * into existing from public.user_flashcard_reviews where user_id=u and id=eid;
   if found then
     if existing.flashcard_id=card and existing.grade=g and existing.reviewed_at=t and existing.duration_ms is not distinct from ms and (ver is null or existing.content_version=ver) then
       duplicates:=duplicates||jsonb_build_array(eid); continue;
     end if;
     raise exception 'event_id_conflict' using errcode='22023';
   end if;
   if t>n+interval '5 minutes' or t<n-interval '90 days' then raise exception 'invalid_review_time' using errcode='22023'; end if;
   select version into actual_version from public.flashcards where id=card and published for share;
   if not found then raise exception 'flashcard_unavailable' using errcode='22023'; end if;
   if ver is not null and ver<>actual_version then raise exception 'flashcard_version_changed' using errcode='22023'; end if;
   insert into public.user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at,duration_ms,content_version) values(u,eid,card,g,t,ms,actual_version);
   accepted:=accepted||jsonb_build_array(eid); accepted_ids:=array_append(accepted_ids,eid);
   if not card=any(affected) then affected:=array_append(affected,card); end if;
  exception when data_exception or check_violation then
    rejected:=rejected||jsonb_build_array(jsonb_build_object('id',item->>'id','reason',case when sqlstate='22023' then sqlerrm else 'invalid_review' end));
  end;
 end loop;
 foreach card in array affected loop
   result:=app_private.flashcard_advance(u,card,accepted_ids);
   due:=due||jsonb_build_array(result);
 end loop;
 return jsonb_build_object('accepted',accepted,'duplicates',duplicates,'rejected',rejected,'next_due',due);
end $$;

-- Service-only, single record atomic import. Same version and same payload = no-op.
-- Changes require a higher version, and return the card to human review.
-- Independent translation import: no base mutation; exact replay is a no-op.
-- Older source versions are refused; a changed translation needs its own approval.
create function public.content_upsert_flashcard_translation(p_record jsonb) returns text
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
declare fid text:=p_record->>'target_id'; loc text:=p_record->>'locale'; ver int:=(p_record->>'source_version')::int; current_ver int; rev int; payload jsonb;
begin
 if jsonb_typeof(p_record) is distinct from 'object' or fid is null or loc is null or loc not in ('en','es') or ver is null or ver<1
 or coalesce(p_record->>'target_type','')<>'flashcard' or coalesce(p_record->>'record_type','traducao')<>'traducao'
 or coalesce(p_record->>'review_state','rascunho') not in ('rascunho','revisada_ia')
 or coalesce(p_record->'published','false')<>'false'::jsonb or coalesce(p_record->'reviewed_by_human','false')<>'false'::jsonb
 or coalesce(p_record->'human_reviewed_at','null')<>'null'::jsonb
 or jsonb_typeof(p_record->'front_md') is distinct from 'string' or jsonb_typeof(p_record->'back_md') is distinct from 'string'
 then raise sqlstate 'PT400' using message='invalid_translation'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||fid,0));
 select version into current_ver from public.flashcards where id=fid for update;
 if not found then raise sqlstate 'PT409' using message='flashcard_unavailable'; end if;
 payload:=jsonb_build_object('front_md',p_record->>'front_md','back_md',p_record->>'back_md','hint_md',p_record->>'hint_md');
 if exists(select 1 from public.flashcard_translation_versions where flashcard_id=fid and locale=loc and source_version=ver and record=payload)
 then return 'unchanged'; end if;
 if ver<>current_ver then raise sqlstate 'PT409' using message='translation_source_version_conflict'; end if;
 select coalesce(max(revision),0)+1 into rev from public.flashcard_translation_versions where flashcard_id=fid and locale=loc;
 insert into public.flashcard_translations(flashcard_id,locale,source_version,front_md,back_md,hint_md,revision)
 values(fid,loc,ver,p_record->>'front_md',p_record->>'back_md',p_record->>'hint_md',rev)
 on conflict(flashcard_id,locale) do update set source_version=excluded.source_version,front_md=excluded.front_md,back_md=excluded.back_md,hint_md=excluded.hint_md,revision=excluded.revision,approved=false,reviewed_by=null,reviewed_at=null;
 insert into public.flashcard_translation_versions values(fid,loc,rev,ver,payload,now());
 return case when rev=1 then 'inserted' else 'updated' end;
end $;

create function public.content_review_flashcard_translation(p_id text,p_locale text,p_source_version int,p_revision int,p_reviewer uuid,p_approve boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $
begin
 if p_reviewer is null or p_approve is null or not exists(select 1 from auth.users where id=p_reviewer) or not exists(select 1 from public.app_admins where user_id=p_reviewer)
 then raise sqlstate 'PT400' using message='reviewer_required'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||p_id,0));
 update public.flashcard_translations t set approved=p_approve,reviewed_by=p_reviewer,reviewed_at=now()
 where t.flashcard_id=p_id and t.locale=p_locale and t.source_version=p_source_version and t.revision=p_revision
 and exists(select 1 from public.flashcards f where f.id=p_id and f.version=p_source_version);
 if not found then raise sqlstate 'PT409' using message='translation_version_conflict'; end if;
end $;

create function public.content_upsert_flashcard(p_record jsonb) returns text
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare fid text:=p_record->>'id'; node uuid:=(p_record->>'catalog_node_id')::uuid; sub text:=p_record->>'subject';
 ver integer:=(p_record->>'version')::integer; oldver integer; oldrecord jsonb; tr record; normalized jsonb;
begin
 if jsonb_typeof(p_record) is distinct from 'object' or fid is null or node is null or sub is null or ver is null or ver<1
   or fid !~ '^FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}$'
   or left(fid,length('FC-'||sub||'-'||left(node::text,8)||'-')) <> 'FC-'||sub||'-'||left(node::text,8)||'-'
   or coalesce(p_record->>'record_type','flashcard')<>'flashcard'
   or coalesce(p_record->>'review_state','') not in ('rascunho','revisada_ia')
   or jsonb_typeof(p_record->'requires_human_review') is distinct from 'boolean'
   or coalesce(p_record->'published','false') <> 'false'::jsonb
   or coalesce(p_record->'reviewed_by_human','false') <> 'false'::jsonb
   or coalesce(p_record->'human_reviewed_at','null') <> 'null'::jsonb then
   raise sqlstate 'PT400' using message='invalid_flashcard_record';
 end if;
 if not exists(select 1 from public.catalog_nodes where id=node and subject=sub) then raise sqlstate 'PT400' using message='invalid_catalog_node'; end if;
 if jsonb_typeof(p_record->'categories') is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_categories'; end if;
 if jsonb_array_length(p_record->'categories')=0 or exists(select 1 from jsonb_array_elements_text(p_record->'categories') c(v) where v not in ('enem','vestibular','concurso') or v is null)
   or (select count(distinct v) from jsonb_array_elements_text(p_record->'categories') c(v))<>jsonb_array_length(p_record->'categories') then
   raise sqlstate 'PT400' using message='invalid_categories';
 end if;
 if jsonb_typeof(coalesce(p_record->'references','[]'))<>'array' or jsonb_typeof(coalesce(p_record->'translations','{}'))<>'object' then raise sqlstate 'PT400' using message='invalid_flashcard_metadata'; end if;
 if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where jsonb_typeof(v)<>'object' or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$') then
   raise sqlstate 'PT400' using message='invalid_reference';
 end if;
 normalized:=p_record-'record_type'-'published'-'reviewed_by_human'-'human_reviewed_at'-'translations';
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||fid,0));
 select version into oldver from public.flashcards where id=fid for update;
 if found then
   select record into oldrecord from public.flashcard_versions where flashcard_id=fid and version=ver;
   if oldrecord=normalized then
     if ver=oldver then
       for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
         perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
       end loop;
     end if;
     return 'unchanged';
   end if;
   if ver<=oldver then raise sqlstate 'PT409' using message='flashcard_version_conflict'; end if;
   if exists(select 1 from public.flashcards where id=fid and (catalog_node_id<>node or subject<>sub)) then raise sqlstate 'PT409' using message='flashcard_identity_conflict'; end if;
 end if;
 insert into public.flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,hint_md,refs,tags,source_sheet_id,version,review_state,requires_human_review)
 values(fid,node,sub,p_record->>'kind',p_record->>'level',p_record->>'front_md',p_record->>'back_md',p_record->>'hint_md',coalesce(p_record->'references','[]'),coalesce(p_record->'tags','[]'),p_record->>'source_sheet_id',ver,p_record->>'review_state',true)
 on conflict(id) do update set kind=excluded.kind,level=excluded.level,front_md=excluded.front_md,back_md=excluded.back_md,hint_md=excluded.hint_md,refs=excluded.refs,tags=excluded.tags,source_sheet_id=excluded.source_sheet_id,version=excluded.version,review_state=excluded.review_state,requires_human_review=true,published=false,reviewed_by=null,reviewed_at=null,updated_at=now();
 insert into public.flashcard_versions(flashcard_id,version,record) values(fid,ver,normalized);
 delete from public.flashcard_categories where flashcard_id=fid;
 insert into public.flashcard_categories select fid,value from jsonb_array_elements_text(p_record->'categories');
 for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
   perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
 end loop;
 return case when oldver is null then 'inserted' else 'updated' end;
end $$;

-- Explicit editorial action. Not granted to application clients. Operator identity
-- supplied by trusted back office; require an actual auth user and exact version.
create function public.content_review_flashcard(p_id text,p_version integer,p_reviewer uuid,p_publish boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
begin
 if p_reviewer is null or p_publish is null or not exists(select 1 from auth.users where id=p_reviewer) or not exists(select 1 from public.app_admins where user_id=p_reviewer) then raise sqlstate 'PT400' using message='reviewer_required'; end if;
 update public.flashcards set review_state=case when p_publish then 'aprovada' else 'em_revisao' end,
 requires_human_review=not p_publish,published=p_publish,reviewed_by=p_reviewer,reviewed_at=now(),updated_at=now()
 where id=p_id and version=p_version;
 if not found then raise sqlstate 'PT409' using message='flashcard_version_conflict'; end if;
end $$;

-- Home: scans only this user's due index, never the entire catalog.
create function public.get_due_summary(p_category text default null) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 select jsonb_build_object('due_now',count(*) filter(where s.due_at<=now()),'due_today',count(*)) into result
 from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
 where s.user_id=u and not s.suspended and s.due_at<(((now() at time zone 'America/Sao_Paulo')::date+1)::timestamp at time zone 'America/Sao_Paulo')
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category));
 return result;
end $$;

-- Compact overview, no Markdown; counts per exact curriculum node.
create function public.get_flashcard_overview(p_category text default null,p_locale text default 'pt-BR') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 -- Aggregate published totals independently of sparse user progress; no
 -- lookup of a user's state for every published card. Both sides join at node granularity.
 with totals as (
   select f.subject,f.catalog_node_id,count(*) as total
   from public.flashcards f where f.published and
   (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
   group by f.subject,f.catalog_node_id
 ), personal as (
   select f.catalog_node_id,count(*) as interacted,
   count(*) filter(where s.first_reviewed_at is not null) as studied,
   count(*) filter(where not s.suspended and s.due_at<=now()) as due,
   count(*) filter(where s.state='review' and not s.suspended) as learned
   from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
   where s.user_id=u and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
   group by f.catalog_node_id
 )
 select coalesce(jsonb_agg(jsonb_build_object('subject',a.subject,'catalog_node_id',a.catalog_node_id,
 'node_title',coalesce(tr.title,n.title),'total',a.total,'due',coalesce(p.due,0),
 'new_available',a.total-coalesce(p.interacted,0),'studied',coalesce(p.studied,0),'learned',coalesce(p.learned,0))
 order by a.subject,coalesce(tr.title,n.title),a.catalog_node_id),'[]') into result
 from totals a join public.catalog_nodes n on n.id=a.catalog_node_id
 left join public.catalog_node_translations tr on tr.catalog_node_id=n.id and tr.locale=p_locale
 left join personal p on p.catalog_node_id=a.catalog_node_id;
 return result;
end $$;

-- Due first; fill remaining slots with stable ordered new cards. Daily new
-- budget is a soft queue-selection budget (not a write rejection for offline).
create function public.get_flashcard_session(p_node_id uuid default null,p_subject text default null,p_category text default null,p_locale text default 'pt-BR',p_limit integer default 20,p_new_limit integer default 10,p_mode text default 'mixed') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb; lim integer:=least(100,greatest(1,coalesce(p_limit,20))); fresh integer;
begin
 if p_mode is null or p_mode not in ('mixed','due','new') then raise sqlstate 'PT400' using message='invalid_session_mode'; end if;
 select greatest(0,greatest(0,coalesce(p_new_limit,10))-count(*)::integer) into fresh
 from public.user_flashcard_state s where s.user_id=u and
 s.first_reviewed_at >= (date_trunc('day',now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo');
 with due as materialized (
 select f.id,s.due_at,0 as priority
 from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id
 where p_mode<>'new' and s.user_id=u and not s.suspended and s.due_at<=now() and f.published
 and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 order by s.due_at,f.id limit lim
 ), fresh_cards as (
 select f.id,null::timestamptz as due_at,1 as priority from public.flashcards f
 where p_mode<>'due' and f.published and (p_node_id is null or f.catalog_node_id=p_node_id) and (p_subject is null or f.subject=p_subject)
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 and not exists(select 1 from public.user_flashcard_state s where s.user_id=u and s.flashcard_id=f.id)
 order by f.id limit (select least(fresh,lim-count(*)::integer) from due)
 ), chosen as (select * from due union all select * from fresh_cards)
 select coalesce(jsonb_agg(jsonb_build_object(
 'id',f.id,'catalog_node_id',f.catalog_node_id,'subject',f.subject,'kind',f.kind,'level',f.level,'version',f.version,
 'front_md',coalesce(t.front_md,f.front_md),'back_md',coalesce(t.back_md,f.back_md),
 'hint_md',case when t.locale is null then f.hint_md else t.hint_md end,
 'requested_locale_served',coalesce(p_locale,'pt-BR')='pt-BR' or t.locale is not null,'translation_revision',coalesce(t.revision,0),
 'state',s.state,'due_at',s.due_at,'interval_days',coalesce(s.interval_days,0),'ease',coalesce(s.ease,2.50),'reps',coalesce(s.reps,0),'lapses',coalesce(s.lapses,0))
 order by ch.priority,ch.due_at,ch.id),'[]') into result
 from chosen ch join public.flashcards f on f.id=ch.id
 left join public.flashcard_translations t on t.flashcard_id=f.id and t.locale=p_locale and t.source_version=f.version and t.approved
 left join public.user_flashcard_state s on s.user_id=u and s.flashcard_id=f.id;
 return result;
end $$;

create function public.set_flashcard_suspended(p_flashcard_id text,p_value boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access();
begin
 if p_value is null then raise sqlstate 'PT400' using message='invalid_suspension'; end if;
 perform pg_advisory_xact_lock(hashtextextended('flashcards:'||u::text,0));
 perform 1 from public.flashcards where id=p_flashcard_id and published for share;
 if not found then raise sqlstate 'PT409' using message='flashcard_unavailable'; end if;
 insert into public.user_flashcard_state(user_id,flashcard_id,state,due_at,suspended)
 values(u,p_flashcard_id,'learning',now(),p_value)
 on conflict(user_id,flashcard_id) do update set suspended=excluded.suspended;
end $$;

create function public.get_flashcard_history(p_before timestamptz default null,p_before_id uuid default null,p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $$
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 if (p_before is null)<>(p_before_id is null) then raise sqlstate 'PT400' using message='invalid_cursor'; end if;
 select coalesce(jsonb_agg(to_jsonb(q) order by q.reviewed_at desc,q.id desc),'[]') into result from (
 select r.id,r.flashcard_id,r.grade,r.reviewed_at,r.duration_ms,r.content_version,r.algo,r.algo_version from public.user_flashcard_reviews r
 join public.flashcards f on f.id=r.flashcard_id and f.published
 where r.user_id=u and (p_before is null or (r.reviewed_at,r.id)<(p_before,p_before_id))
 order by r.reviewed_at desc,r.id desc limit least(100,greatest(1,coalesce(p_limit,50)))) q;
 return result;
end $$;

revoke all on function app_private.flashcard_require_access(), app_private.flashcard_sm2(text,text,integer,integer,integer,integer,integer,timestamptz), app_private.flashcard_replay(uuid,text), app_private.flashcard_advance(uuid,text,uuid[]) from public,anon,authenticated,service_role;
revoke all on function public.content_upsert_flashcard_translation(jsonb), public.content_review_flashcard_translation(text,text,int,int,uuid,boolean), public.content_upsert_flashcard(jsonb), public.content_review_flashcard(text,integer,uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.content_upsert_flashcard_translation(jsonb), public.content_review_flashcard_translation(text,text,int,int,uuid,boolean), public.content_upsert_flashcard(jsonb), public.content_review_flashcard(text,integer,uuid,boolean) to service_role;
revoke all on function public.submit_flashcard_reviews(jsonb), public.get_due_summary(text), public.get_flashcard_overview(text,text), public.get_flashcard_session(uuid,text,text,text,integer,integer,text), public.set_flashcard_suspended(text,boolean), public.get_flashcard_history(timestamptz,uuid,integer) from public,anon,authenticated,service_role;
grant execute on function public.submit_flashcard_reviews(jsonb), public.get_due_summary(text), public.get_flashcard_overview(text,text), public.get_flashcard_session(uuid,text,text,text,integer,integer,text), public.set_flashcard_suspended(text,boolean), public.get_flashcard_history(timestamptz,uuid,integer) to authenticated;

-- Validate exact cached content on reconnect; no text or unapproved metadata.
-- Missing/unpublished/version-mismatched entries are omitted/false.
create function public.validate_flashcard_session(p_cards jsonb,p_locale text default 'pt-BR') returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $
declare u uuid:=app_private.flashcard_require_access(); result jsonb;
begin
 if jsonb_typeof(p_cards) is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_session'; end if;
 if jsonb_array_length(p_cards)>100 then raise sqlstate 'PT400' using message='invalid_session'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',f.id,'version',f.version,'translation_revision',coalesce(t.revision,0))),'[]') into result
 from public.flashcards f left join public.flashcard_translations t on t.flashcard_id=f.id and t.locale=p_locale and t.approved and t.source_version=f.version
 where f.published and f.id in (select value->>'id' from jsonb_array_elements(p_cards));
 return result;
end $;

-- Personal stats only: no full catalog scan, no invented retention rate.
create function public.get_flashcard_stats(p_category text default null) returns jsonb
language plpgsql stable security definer set search_path=pg_catalog,public,pg_temp as $
declare u uuid:=app_private.flashcard_require_access(); result jsonb; day_start timestamptz:=(date_trunc('day',now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo'); day_end timestamptz:=(((now() at time zone 'America/Sao_Paulo')::date+1)::timestamp at time zone 'America/Sao_Paulo');
begin
 with personal as (
 select s.* from public.user_flashcard_state s join public.flashcards f on f.id=s.flashcard_id and f.published
 where s.user_id=u and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category))
 ), today as (
 select r.grade,count(*) n from public.user_flashcard_reviews r join public.flashcards f on f.id=r.flashcard_id and f.published
 where r.user_id=u and r.reviewed_at>=day_start and r.reviewed_at<day_end
 and (p_category is null or exists(select 1 from public.flashcard_categories c where c.flashcard_id=f.id and c.category=p_category)) group by r.grade
 )
 select jsonb_build_object('studied',count(*) filter(where first_reviewed_at is not null),
 'learned',count(*) filter(where state='review' and not suspended),
 'due',count(*) filter(where due_at<=now() and not suspended),
 'overdue',count(*) filter(where due_at<day_start and not suspended),
 'reviews_today',(select coalesce(sum(n),0) from today),
 'grades_today',(select coalesce(jsonb_object_agg(grade,n),'{}') from today)) into result from personal;
 return result;
end $;
revoke all on function public.validate_flashcard_session(jsonb,text),public.get_flashcard_stats(text) from public,anon,authenticated,service_role;
grant execute on function public.validate_flashcard_session(jsonb,text),public.get_flashcard_stats(text) to authenticated;

notify pgrst,'reload schema';
