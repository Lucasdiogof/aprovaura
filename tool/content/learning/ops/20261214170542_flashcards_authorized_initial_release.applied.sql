-- One-time, version-bound administrative release. No human review is claimed.
-- Future imports retain the existing review/publication gate.
lock table public.flashcards in share row exclusive mode;

do $preflight$
begin
 if (select count(*) from public.flashcards)<>4884 or
    (select count(*) from public.flashcards where not published and review_state='rascunho' and requires_human_review and reviewed_by is null and reviewed_at is null)<>4884 or
    (select count(*) from public.flashcards where version=2)<>23 or
    exists(select 1 from public.flashcards f where not exists(select 1 from public.flashcard_versions v where v.flashcard_id=f.id and v.version=f.version)) then
  raise exception 'flashcard_release_snapshot_changed';
 end if;
end $preflight$;

create table app_private.flashcard_release_authorizations (
 id text primary key,
 authorized_at timestamptz not null default clock_timestamp(),
 authorization_basis text not null check (authorization_basis='owner_explicit_batch_without_individual_review'),
 authorization_note text not null,
 record_count integer not null check(record_count>0),
 manifest_sha256 text not null check(manifest_sha256 ~ '^[a-f0-9]{64}$')
);
alter table app_private.flashcard_release_authorizations enable row level security;
revoke all on app_private.flashcard_release_authorizations from public,anon,authenticated,service_role;

create table app_private.flashcard_release_manifest (
 authorization_id text not null references app_private.flashcard_release_authorizations(id) on delete restrict,
 flashcard_id text not null,
 authorized_version integer not null,
 primary key(flashcard_id,authorized_version,authorization_id),
 foreign key(flashcard_id,authorized_version) references public.flashcard_versions(flashcard_id,version) on delete restrict
);
alter table app_private.flashcard_release_manifest enable row level security;
revoke all on app_private.flashcard_release_manifest from public,anon,authenticated,service_role;

alter table public.flashcards add column publication_authorization_id text,
 add column publication_authorized_version integer,
 add constraint flashcards_release_authorization_pair_check check ((publication_authorization_id is null)=(publication_authorized_version is null)),
 add constraint flashcards_release_authorization_fk foreign key(id,publication_authorized_version,publication_authorization_id)
 references app_private.flashcard_release_manifest(flashcard_id,authorized_version,authorization_id) on delete restrict;

-- Replace only the publication check; human-reviewed publication remains valid.
alter table public.flashcards drop constraint flashcards_check1,
 add constraint flashcards_publication_basis_check check (
  not published or
  (review_state='aprovada' and not requires_human_review and reviewed_at is not null and reviewed_by is not null) or
  (review_state='rascunho' and requires_human_review and reviewed_at is null and reviewed_by is null and
   publication_authorization_id is not null and publication_authorized_version is not null and publication_authorized_version=version)
 );

insert into app_private.flashcard_release_authorizations(id,authorization_basis,authorization_note,record_count,manifest_sha256)
select 'aprovaura-ptbr-20261214-initial-4884',
 'owner_explicit_batch_without_individual_review',
 'Project owner explicitly authorized the current flashcard collection without individual review in the ChatGPT conversation on 2026-12-14. Operator action via connected Supabase project. This is administrative release, not human or AI editorial certification. No future versions authorized.',
 count(*)::integer,
 encode(sha256(convert_to(string_agg(f.id||':'||f.version::text||':'||encode(sha256(convert_to(v.record::text,'UTF8')),'hex'),E'\n' order by f.id),'UTF8')),'hex')
 from public.flashcards f join public.flashcard_versions v on v.flashcard_id=f.id and v.version=f.version;

insert into app_private.flashcard_release_manifest(authorization_id,flashcard_id,authorized_version)
select 'aprovaura-ptbr-20261214-initial-4884',id,version from public.flashcards;

update public.flashcards set published=true,
 publication_authorization_id='aprovaura-ptbr-20261214-initial-4884',
 publication_authorized_version=version,updated_at=now()
 where not published and review_state='rascunho' and requires_human_review and reviewed_by is null and reviewed_at is null;

-- Verify the exact release and negative tests; subtransactions roll back test writes.
do $verify$
declare cid text; cv integer; r jsonb;
begin
 if (select count(*) from public.flashcards where published and publication_authorization_id='aprovaura-ptbr-20261214-initial-4884' and publication_authorized_version=version and requires_human_review and reviewed_by is null and reviewed_at is null)<>4884 then
  raise exception 'release_count_mismatch';
 end if;
 if (select count(*) from app_private.flashcard_release_manifest where authorization_id='aprovaura-ptbr-20261214-initial-4884')<>4884 then
  raise exception 'manifest_count_mismatch';
 end if;
 select id,version into strict cid,cv from public.flashcards order by id limit 1;
 begin
  update public.flashcards set version=cv+1 where id=cid;
  raise exception 'unreviewed_new_version_accepted';
 exception when check_violation then null;
 end;
 begin
  update public.flashcards set publication_authorization_id=null,publication_authorized_version=null where id=cid;
  raise exception 'unapproved_publication_accepted';
 exception when check_violation then null;
 end;
 begin
  update public.flashcards set publication_authorization_id='nonexistent-authorization' where id=cid;
  raise exception 'unregistered_authorization_accepted';
 exception when foreign_key_violation then null;
 end;
 if has_table_privilege('anon','public.flashcards','select') or has_table_privilege('authenticated','public.flashcards','select') or
    has_table_privilege('anon','app_private.flashcard_release_manifest','select') or
    has_table_privilege('authenticated','app_private.flashcard_release_manifest','select') or
    has_table_privilege('service_role','app_private.flashcard_release_manifest','insert') or
    has_table_privilege('authenticated','public.flashcards','update') or
    has_table_privilege('service_role','public.flashcards','update') then
  raise exception 'unexpected_release_acl';
 end if;
end $verify$;
