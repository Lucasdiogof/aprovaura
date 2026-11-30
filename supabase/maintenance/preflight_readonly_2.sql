-- PREFLIGHT 2 (somente leitura): objetos das migrations 08-10/12 e configuração comercial. Só contagens/flags.
select
  (select array_agg(proname order by proname) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and proname in ('_student_shares','_link_once','request_partner_change','admin_set_student_partner')) as funcoes_08_e_10_presentes,
  to_regclass('public.question_categories') is not null as m09_question_categories,
  (select launch_marker is not null from commercial_config) as lancamento_marcado,
  (select to_jsonb(c) - 'id' from commercial_config c) as commercial_config,
  (select jsonb_agg(jsonb_build_object('source', e.source, 'state', e.state, 'plano', e.plan, 'fim', e.ends_at)) from entitlements e join email_verifications v on v.user_id=e.user_id join auth.users u on u.id=v.user_id where v.method='otp' and u.confirmation_sent_at is null and e.source <> 'trial') as entitlement_nao_trial_das_falsas;
