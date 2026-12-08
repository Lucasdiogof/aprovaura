-- Mensuracao agregada de campanhas (Google Play Install Referrer), sem SDK publicitario.
-- Privacidade por desenho:
--  * so existe registro para instalacoes que chegaram com referrer de campanha registrada; organico nao gera nada;
--  * o identificador da instalacao (token) e aleatorio, nasce no aparelho e NUNCA e gravado junto de user_id/e-mail;
--  * as RPCs nao leem auth.uid() e o app as chama sem sessao, entao a origem nao fica ligada a conta de estudante;
--  * so datas (fuso America/Sao_Paulo), sem horario; eventos sem parametros; nenhum ID de publicidade/clique.
-- Finalidade: medir, de forma agregada, o resultado de campanhas pagas (instalacao, cadastro, uso, retencao e custo). Nao serve para
-- perfilamento nem para reidentificar estudantes. Retencao do token: 180 dias (limpeza oportunista em record_campaign_install).
-- O token e pseudonimo (identifica uma instalacao), nao deve ser tratado como dado anonimo.
-- Limite conhecido: quem controla o banco e o log de rede poderia cruzar por proximidade temporal; ver docs.

create table if not exists campaign_registry (
  campaign   text primary key check (campaign ~ '^[a-z0-9_-]{2,40}$'),
  label      text not null default '',
  active     boolean not null default true,
  daily_cap  integer not null default 3000 check (daily_cap between 1 and 100000),
  created_at date not null default (now() at time zone 'America/Sao_Paulo')::date
);

create table if not exists campaign_installs (
  token       uuid primary key,
  campaign    text not null references campaign_registry(campaign),
  adset       text not null check (adset ~ '^[a-z0-9_-]{0,40}$'),
  creative    text not null check (creative ~ '^[a-z0-9_-]{0,40}$'),
  install_day date not null
);
create index if not exists campaign_installs_campaign_day_idx on campaign_installs (campaign, install_day);

create table if not exists campaign_events (
  token uuid not null references campaign_installs(token) on delete cascade,
  event text not null check (event in ('signup','first_question','ten_questions','first_session','d1','d7','d30')),
  day   date not null,
  primary key (token, event)
);

create index if not exists campaign_installs_day_idx on campaign_installs (install_day);

-- Numeros da Meta (investimento, impressoes, cliques) por campanha/criativo/dia, lancados pelo administrador. Sem dado de pessoa.
create table if not exists campaign_metrics (
  campaign    text not null references campaign_registry(campaign),
  creative    text not null default '' check (creative ~ '^[a-z0-9_-]{0,40}$'),
  day         date not null,
  spend_brl   numeric(12,2) not null default 0 check (spend_brl >= 0),
  impressions integer not null default 0 check (impressions >= 0),
  clicks      integer not null default 0 check (clicks >= 0),
  primary key (campaign, creative, day)
);

alter table campaign_registry enable row level security;
alter table campaign_installs enable row level security;
alter table campaign_events   enable row level security;
alter table campaign_metrics  enable row level security;
revoke all on campaign_registry, campaign_installs, campaign_events, campaign_metrics from public, anon, authenticated;
grant select, insert, update, delete on campaign_registry, campaign_installs, campaign_events, campaign_metrics to service_role;

create or replace function record_campaign_install(p_token uuid, p_campaign text, p_adset text, p_creative text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_day date := (now() at time zone 'America/Sao_Paulo')::date; v_cap integer;
begin
  if p_token is null or p_campaign is null or p_campaign !~ '^[a-z0-9_-]{2,40}$'
     or coalesce(p_adset,'') !~ '^[a-z0-9_-]{0,40}$' or coalesce(p_creative,'') !~ '^[a-z0-9_-]{0,40}$' then
    return;
  end if;
  select daily_cap into v_cap from public.campaign_registry where campaign = p_campaign and active;
  if v_cap is null then return; end if;
  if random() < 0.02 then
    delete from public.campaign_installs where install_day < v_day - 180;
  end if;
  if (select count(*) from public.campaign_installs where campaign = p_campaign and install_day = v_day) >= v_cap then
    return;
  end if;
  insert into public.campaign_installs (token, campaign, adset, creative, install_day)
  values (p_token, p_campaign, coalesce(p_adset,''), coalesce(p_creative,''), v_day)
  on conflict (token) do nothing;
end $$;

create or replace function record_campaign_event(p_token uuid, p_event text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if p_token is null or p_event not in ('signup','first_question','ten_questions','first_session') then return; end if;
  insert into public.campaign_events (token, event, day)
  select p_token, p_event, (now() at time zone 'America/Sao_Paulo')::date
  where exists (select 1 from public.campaign_installs where token = p_token)
  on conflict (token, event) do nothing;
end $$;

-- Retencao: conta D1/D7/D30 somente quando o app e aberto exatamente N dias depois da instalacao.
create or replace function record_campaign_active(p_token uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare v_day date := (now() at time zone 'America/Sao_Paulo')::date; v_inst date; v_n integer;
begin
  if p_token is null then return; end if;
  select install_day into v_inst from public.campaign_installs where token = p_token;
  if v_inst is null then return; end if;
  v_n := v_day - v_inst;
  if v_n in (1, 7, 30) then
    insert into public.campaign_events (token, event, day) values (p_token, 'd' || v_n, v_day)
    on conflict (token, event) do nothing;
  end if;
end $$;

revoke execute on function record_campaign_install(uuid, text, text, text), record_campaign_event(uuid, text), record_campaign_active(uuid) from public;
grant execute on function record_campaign_install(uuid, text, text, text), record_campaign_event(uuid, text), record_campaign_active(uuid) to anon, authenticated, service_role;

-- Relatorio agregado por criativo (somente service_role / administrador via RPC). Estudante ativo = 10 questoes respondidas.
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
    count(*) filter (where e.event = 'd30') d30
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
  coalesce(ev.d1, 0) d1, coalesce(ev.d7, 0) d7, coalesce(ev.d30, 0) d30
from k left join ins using (campaign, creative) left join ev using (campaign, creative) left join m using (campaign, creative);
revoke all on campaign_report from public, anon, authenticated;
grant select on campaign_report to service_role;

create or replace view campaign_costs with (security_invoker = true) as
select campaign, sum(spend_brl) spend_brl, sum(impressions) impressions, sum(clicks) clicks, sum(installs) installs,
  sum(signups) signups, sum(active_students) active_students,
  round(sum(spend_brl) / nullif(sum(installs), 0), 2) cost_per_install,
  round(sum(spend_brl) / nullif(sum(signups), 0), 2) cost_per_signup,
  round(sum(spend_brl) / nullif(sum(active_students), 0), 2) cost_per_active_student
from campaign_report group by campaign;
revoke all on campaign_costs from public, anon, authenticated;
grant select on campaign_costs to service_role;

-- Painel do administrador (portal): so quem passa em require_admin(). Lancamento manual dos numeros da Meta.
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
        'cost_per_install', round(r.spend_brl / nullif(r.installs, 0), 2),
        'cost_per_signup', round(r.spend_brl / nullif(r.signups, 0), 2),
        'cost_per_active_student', round(r.spend_brl / nullif(r.active_students, 0), 2)
      ) order by r.campaign, r.creative) from campaign_report r), '[]'::jsonb));
end $$;

create or replace function admin_save_campaign_metrics(p_campaign text, p_creative text, p_day date, p_spend numeric,
  p_impressions integer, p_clicks integer) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  if not exists (select 1 from campaign_registry where campaign = p_campaign) then
    raise exception 'campaign not registered' using errcode = 'P0013';
  end if;
  insert into campaign_metrics (campaign, creative, day, spend_brl, impressions, clicks)
  values (p_campaign, coalesce(p_creative, ''), p_day, p_spend, p_impressions, p_clicks)
  on conflict (campaign, creative, day) do update
    set spend_brl = excluded.spend_brl, impressions = excluded.impressions, clicks = excluded.clicks;
  perform audit_event('campaign.metrics', 'campaign', p_campaign, null,
    jsonb_build_object('creative', coalesce(p_creative, ''), 'day', p_day, 'spend_brl', p_spend,
      'impressions', p_impressions, 'clicks', p_clicks), null);
end $$;
select app_grant_functions(array['admin_campaign_report', 'admin_save_campaign_metrics'], array['authenticated']);

notify pgrst, 'reload schema';
