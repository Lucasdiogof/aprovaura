-- 1.3.1: uma unica categoria de usuario. Neutraliza (sem apagar dados nem tabelas) os controles por faixa etaria
-- criados em 20270101000100/0200/20270102000100. Idempotente. Nenhuma assinatura de funcao muda.
-- Gate Premium/trial (PT402) em app_pre_request permanece intacto: o gate de idade ja era inerte quando
-- _age_blocked devolve null.
create or replace function _age_blocked(p_user uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$ select null::text $$;

create or replace function _share_eligible(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$ select true $$;

-- IA de correcao: mesma regra para todos (assinatura/trial e cota de 3 por dia seguem nos demais controles).
-- 'adult' = false mantem o Gemini fora do circuito (idade nao e coletada).
create or replace function essay_ai_gate(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('code', 'ok', 'adult', false)
$$;
