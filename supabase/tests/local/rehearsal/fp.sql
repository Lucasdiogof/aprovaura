-- Impressão digital do catálogo (schema public) e dos dados-chave: uma linha por objeto "tipo|nome|md5". Usada para comparar
-- o estado ANTES da migração com o estado DEPOIS do rollback. admin_audit_log e fx.* ficam fora (trilha/ensaio).
\pset tuples_only on
\pset format unaligned
select 'func|' || p.oid::regprocedure::text || '|' || md5(replace(pg_get_functiondef(p.oid), E'\r', '') || coalesce(p.proacl::text, '') || p.prosecdef::text)
  from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.proname not in ('t_ok', 't_err', 'fxtok') order by 1;
select 'table|' || c.relname || '|' || md5(coalesce(c.relacl::text, '') || c.relrowsecurity::text || c.relkind::text || coalesce((
    select string_agg(a.attname || a.atttypid::regtype::text || a.attnotnull::text || coalesce(pg_get_expr(d.adbin, d.adrelid), ''), ',' order by a.attnum)
      from pg_attribute a left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
     where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped), ''))
  from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'p') order by 1;
select 'constraint|' || conrelid::regclass::text || '.' || conname || '|' || md5(pg_get_constraintdef(oid))
  from pg_constraint where connamespace = 'public'::regnamespace order by 1;
select 'index|' || indexrelid::regclass::text || '|' || md5(pg_get_indexdef(indexrelid))
  from pg_index where indrelid in (select oid from pg_class where relnamespace = 'public'::regnamespace) order by 1;
select 'trigger|' || tgrelid::regclass::text || '.' || tgname || '|' || md5(pg_get_triggerdef(oid))
  from pg_trigger where not tgisinternal and tgrelid in (select oid from pg_class where relnamespace = 'public'::regnamespace) order by 1;
select 'policy|' || tablename || '.' || policyname || '|' || md5(coalesce(qual, '') || coalesce(with_check, '') || cmd || roles::text)
  from pg_policies where schemaname = 'public' order by 1;
select 'comment|' || c.relname || '|' || md5(coalesce(obj_description(c.oid, 'pg_class'), ''))
  from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' order by 1;
select 'data|study_sharing_consents|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from study_sharing_consents t;
select 'data|study_sharing_eligibility|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from study_sharing_eligibility t;
select 'data|user_age_declarations|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from user_age_declarations t;
select 'data|partner_links|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from partner_links t;
select 'data|profiles|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from profiles t;
select 'data|trial_grants|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from trial_grants t;
select 'data|entitlements|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from entitlements t;
select 'data|email_verifications|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from email_verifications t;
select 'data|guardian_consent_requests|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from guardian_consent_requests t;
select 'data|commercial_config|' || md5(coalesce(string_agg(t::text, '~' order by t::text), '')) || '|' || count(*) from commercial_config t;
select 'data|auth.users|' || md5(coalesce(string_agg(t.id::text || t.email, '~' order by t.id::text), '')) || '|' || count(*) from auth.users t;
