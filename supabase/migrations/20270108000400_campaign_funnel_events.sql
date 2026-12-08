-- Marcos comerciais anonimos da mensuracao de campanhas: visualizou o paywall e assinou (compra validada pelo servidor).
-- Mesmo desenho de 20270108000100: so token da instalacao + data, sem user_id/e-mail, sem parametros. Aditiva.
alter table campaign_events drop constraint if exists campaign_events_event_check;
alter table campaign_events add constraint campaign_events_event_check
  check (event in ('signup','first_question','ten_questions','first_session','paywall_view','subscribed','d1','d7','d30'));

create or replace function record_campaign_event(p_token uuid, p_event text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if p_token is null or p_event not in ('signup','first_question','ten_questions','first_session','paywall_view','subscribed') then return; end if;
  insert into public.campaign_events (token, event, day)
  select p_token, p_event, (now() at time zone 'America/Sao_Paulo')::date
  where exists (select 1 from public.campaign_installs where token = p_token)
  on conflict (token, event) do nothing;
end $$;

create or replace view campaign_report with (security_invoker = true) as
with ins as (
  select campaign, creative, count(*) installs from campaign_installs group by 1, 2
), ev as (
  select ci.campaign, ci.creative,
    count(*) filter (where e.event = 'signup') signups,
    count(*) filter (where e.event = 'first_question') first_question,
    count(*) filter (where e.event = 'ten_questions') active_students,
    count(*) filter (where e.event = 'first_session') first_session,
    count(*) filter (where e.event = 'd1') d1,
    count(*) filter (where e.event = 'd7') d7,
    count(*) filter (where e.event = 'd30') d30,
    count(*) filter (where e.event = 'paywall_view') paywall_views,
    count(*) filter (where e.event = 'subscribed') subscribers
  from campaign_installs ci join campaign_events e using (token) group by 1, 2
), m as (
  select campaign, creative, sum(spend_brl) spend_brl, sum(impressions) impressions, sum(clicks) clicks
  from campaign_metrics group by 1, 2
), k as (
  select campaign, creative from ins union select campaign, creative from m
)
select k.campaign, k.creative,
  coalesce(m.spend_brl, 0) spend_brl, coalesce(m.impressions, 0) impressions, coalesce(m.clicks, 0) clicks,
  coalesce(ins.installs, 0) installs, coalesce(ev.signups, 0) signups, coalesce(ev.first_question, 0) first_question,
  coalesce(ev.active_students, 0) active_students, coalesce(ev.first_session, 0) first_session,
  coalesce(ev.d1, 0) d1, coalesce(ev.d7, 0) d7, coalesce(ev.d30, 0) d30,
  coalesce(ev.paywall_views, 0) paywall_views, coalesce(ev.subscribers, 0) subscribers
from k left join ins using (campaign, creative) left join ev using (campaign, creative) left join m using (campaign, creative);
revoke all on campaign_report from public, anon, authenticated;
grant select on campaign_report to service_role;

create or replace view campaign_costs with (security_invoker = true) as
select campaign, sum(spend_brl) spend_brl, sum(impressions) impressions, sum(clicks) clicks, sum(installs) installs,
  sum(signups) signups, sum(active_students) active_students,
  round(sum(spend_brl) / nullif(sum(installs), 0), 2) cost_per_install,
  round(sum(spend_brl) / nullif(sum(signups), 0), 2) cost_per_signup,
  round(sum(spend_brl) / nullif(sum(active_students), 0), 2) cost_per_active_student,
  sum(paywall_views) paywall_views, sum(subscribers) subscribers,
  round(sum(spend_brl) / nullif(sum(subscribers), 0), 2) cost_per_subscriber
from campaign_report group by campaign;
revoke all on campaign_costs from public, anon, authenticated;
grant select on campaign_costs to service_role;

create or replace function admin_campaign_report() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  return jsonb_build_object(
    'campaigns', coalesce((select jsonb_agg(to_jsonb(c) order by c.campaign) from campaign_costs c), '[]'::jsonb),
    'creatives', coalesce((select jsonb_agg(jsonb_build_object(
        'campaign', r.campaign, 'creative', r.creative, 'spend_brl', r.spend_brl, 'impressions', r.impressions,
        'clicks', r.clicks, 'installs', r.installs, 'signups', r.signups, 'first_question', r.first_question,
        'active_students', r.active_students, 'first_session', r.first_session, 'd1', r.d1, 'd7', r.d7, 'd30', r.d30,
        'paywall_views', r.paywall_views, 'subscribers', r.subscribers,
        'cost_per_install', round(r.spend_brl / nullif(r.installs, 0), 2),
        'cost_per_signup', round(r.spend_brl / nullif(r.signups, 0), 2),
        'cost_per_active_student', round(r.spend_brl / nullif(r.active_students, 0), 2),
        'cost_per_subscriber', round(r.spend_brl / nullif(r.subscribers, 0), 2)
      ) order by r.campaign, r.creative) from campaign_report r), '[]'::jsonb));
end $$;
select app_grant_functions(array['admin_campaign_report'], array['authenticated']);
notify pgrst, 'reload schema';
