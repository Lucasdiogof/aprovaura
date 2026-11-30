-- Verificação SOMENTE LEITURA depois de um teste real de login social. Troque <EMAIL> pelo e-mail da conta testada.
-- Mostra: mesmo user.id, provedores ligados, prova de e-mail, vínculo de professor, direitos (trial/premium), perfil e progresso.
with u as (select id, created_at, email_confirmed_at, confirmation_sent_at from auth.users where lower(email) = lower('<EMAIL>'))
select u.id as user_id, u.created_at,
  (select array_agg(i.provider order by i.created_at) from auth.identities i where i.user_id = u.id) as provedores,
  (select method from email_verifications v where v.user_id = u.id) as prova_email,
  (select count(*) from partner_links p where p.student_id = u.id) as vinculo_professor,
  (select jsonb_agg(jsonb_build_object('source', e.source, 'state', e.state, 'fim', e.ends_at)) from entitlements e where e.user_id = u.id) as direitos,
  (select count(*) from trial_grants t where t.user_id = u.id) as trial_concedido,
  (select count(*) from profiles p where p.id = u.id) as perfil,
  (select count(*) from user_question_progress q where q.user_id = u.id) as questoes_respondidas
from u;
