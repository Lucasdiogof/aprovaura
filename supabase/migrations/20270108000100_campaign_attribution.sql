-- Mensuracao agregada de campanhas (Google Play Install Referrer), sem SDK publicitario.
-- Privacidade por desenho:
--  * so existe registro para instalacoes que chegaram com referrer de campanha registrada; organico nao gera nada;
--  * o identificador da instalacao (token) e aleatorio, nasce no aparelho e NUNCA e gravado junto de user_id/e-mail;
--  * as RPCs nao leem auth.uid() e o app as chama sem sessao, entao a origem nao fica ligada a conta de estudante;
--  * so datas (fuso America/Sao_Paulo), sem horario; eventos sem parametros; nenhum ID de publicidade/clique.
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

create table if not exists campaign_spend (
  campaign   text not null references campaign_registry(campaign),
  day        date not null,
  amount_brl numeric(12,2) not null check (amount_brl >= 0),
  primary key (campaign, day)
);

alter table campaign_registry enable row level security;
alter table campaign_installs enable row level security;
alter table campaign_events   enable row level security;
alter table campaign_spend    enable row level security;
revoke all on campaign_registry, campaign_installs, campaign_events, campaign_spend from public, anon, authenticated;
grant select, insert, update, delete on campaign_registry, campaign_installs, campaign_events, campaign_spend to service_role;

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

-- Relatorio agregado (somente service_role / SQL do dono). Custos por instalacao, cadastro e estudante ativo (= 10 questoes).
create or replace view campaign_report with (security_invoker = true) as
with i as (
  select campaign, adset, creative, count(*) installs from campaign_installs group by 1,2,3
), e as (
  select ci.campaign, ci.adset, ci.creative,
    count(*) filter (where ev.event = 'signup') signups,
    count(*) filter (where ev.event = 'first_question') first_question,
    count(*) filter (where ev.event = 'ten_questions') active_students,
    count(*) filter (where ev.event = 'first_session') first_session,
    count(*) filter (where ev.event = 'd1') d1,
    count(*) filter (where ev.event = 'd7') d7,
    count(*) filter (where ev.event = 'd30') d30
  from campaign_installs ci join campaign_events ev using (token) group by 1,2,3
), s as (
  select campaign, sum(amount_brl) spend_brl from campaign_spend group by 1
)
select i.campaign, i.adset, i.creative, i.installs,
  coalesce(e.signups,0) signups, coalesce(e.first_question,0) first_question,
  coalesce(e.active_students,0) active_students, coalesce(e.first_session,0) first_session,
  coalesce(e.d1,0) d1, coalesce(e.d7,0) d7, coalesce(e.d30,0) d30,
  s.spend_brl as campaign_spend_brl
from i left join e using (campaign, adset, creative) left join s using (campaign);
revoke all on campaign_report from public, anon, authenticated;
grant select on campaign_report to service_role;

create or replace view campaign_costs with (security_invoker = true) as
select campaign, sum(installs) installs, sum(signups) signups, sum(active_students) active_students,
  max(campaign_spend_brl) spend_brl,
  round(max(campaign_spend_brl) / nullif(sum(installs), 0), 2) cost_per_install,
  round(max(campaign_spend_brl) / nullif(sum(signups), 0), 2) cost_per_signup,
  round(max(campaign_spend_brl) / nullif(sum(active_students), 0), 2) cost_per_active_student
from campaign_report group by campaign;
revoke all on campaign_costs from public, anon, authenticated;
grant select on campaign_costs to service_role;

notify pgrst, 'reload schema';
