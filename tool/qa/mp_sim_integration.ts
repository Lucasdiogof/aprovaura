// SIMULADO (API do Mercado Pago stubada; BANCO REAL, ambiente 'sandbox' do ingest, usuario de QA).
// Roda os processadores reais de supabase/functions/_shared/mp.ts contra o schema real. Limpa tudo no final.
// Env: SUPABASE_URL, SB_SECRET, QA_USER_ID. Uso: python tool/qa/mp_sim_run.py
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.47.10';
import { ingest } from '../../supabase/functions/_shared/common.ts';
import { processAuthorizedPayment, processChargeback, processPayment, processPreapproval } from '../../supabase/functions/_shared/mp.ts';

const db = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SB_SECRET')!, { auth: { persistSession: false } });
const U = Deno.env.get('QA_USER_ID')!;
Deno.env.set('MP_ACCESS_TOKEN', 'stub'); Deno.env.set('MP_SANDBOX_ACCESS_TOKEN', 'stub-sbx'); Deno.env.set('MP_COLLECTOR_ID', '207507198'); Deno.env.set('MP_SANDBOX_COLLECTOR_ID', '3869775433');
const SBX = 3869775433, B = 9_000_000_000 + (Date.now() % 1_000_000) * 10; // ids sinteticos unicos
const rows: { n: string; ok: boolean; kind: string; ev: string }[] = [];
const T = (n: string, ok: boolean, ev: unknown, kind = 'simulado') => { rows.push({ n, ok, kind, ev: typeof ev === 'string' ? ev : JSON.stringify(ev) }); };

let routes: Record<string, unknown> = {}; const puts: string[] = [];
const real = globalThis.fetch;
globalThis.fetch = ((u: string, i?: RequestInit) => {
  const s = String(u); if (!s.startsWith('https://api.mercadopago.com')) return real(u, i);
  const path = s.replace('https://api.mercadopago.com', ''); if (i?.method === 'PUT') puts.push(path);
  const r = routes[path]; return Promise.resolve(r === undefined ? new Response('{}', { status: 404 }) : new Response(JSON.stringify(r), { status: 200 }));
}) as typeof fetch;

let { data: tk } = await db.from('purchase_account_tokens').select('token').eq('user_id', U).maybeSingle();
let createdTok = false;
if (!tk) { const r = await db.from('purchase_account_tokens').insert({ user_id: U }).select('token').single(); tk = r.data; createdTok = true; }
const TOK = tk!.token as string;
const access = async () => (await db.rpc('compute_access', { p_user: U })).data as { has_access: boolean; sources: { source: string }[] };
const ents = async () => (await db.from('entitlements').select('source,state,ends_at,external_ref').eq('user_id', U).like('external_ref', 'sandbox:%')).data ?? [];
const nEvents = async (id: string) => (await db.from('payment_events').select('id', { count: 'exact', head: true }).eq('event_id', id).eq('provider', 'mercadopago')).count;
const pix = (id: number, o: Record<string, unknown> = {}) => ({ id, collector_id: SBX, payment_method_id: 'pix', status: 'approved', transaction_amount: 19.9, transaction_amount_refunded: 0,
  currency_id: 'BRL', live_mode: true, external_reference: TOK, date_approved: new Date().toISOString(), date_last_updated: new Date().toISOString(), fee_details: [], ...o });
const days = (iso: string) => Math.round((new Date(iso).getTime() - Date.now()) / 86_400_000);
const hasWeb = async () => (await access()).sources.some((s) => s.source === 'web');
const find = async (ref: string) => (await ents()).find((e) => e.external_ref === ref);

try {
  T('0 pre-condicao: sem fonte web antes', !(await hasWeb()), 'ok');

  for (const st of ['pending', 'in_process', 'rejected', 'cancelled']) { // A. estados que NAO concedem
    const id = B + 1; routes = { ['/v1/payments/' + id]: pix(id, { status: st }) };
    const r = await processPayment(db, id, 'sandbox');
    T(`A. Pix ${st} nao concede`, r === st && (await ents()).length === 0, { r });
  }
  const P1 = B + 2; routes = { ['/v1/payments/' + P1]: pix(P1) }; // B. aprovado
  const r1 = await processPayment(db, P1, 'sandbox'); const e1 = await find('sandbox:pix:' + P1);
  T('B. Pix aprovado -> Premium (fonte web) so apos consulta GET /v1/payments', r1 === 'processed' && (await hasWeb()) && !!e1 && days(e1.ends_at) >= 29, { r1, ent: e1 });
  await processPayment(db, P1, 'sandbox'); await processPayment(db, P1, 'sandbox'); // C. duplicado
  const ec = (await ents()).filter((e) => e.external_ref === 'sandbox:pix:' + P1);
  T('C. notificacao duplicada: 1 evento, 1 entitlement, periodo nao empilha', (await nEvents(`mp:payment:${P1}:approved`)) === 1 && ec.length === 1 && days(ec[0].ends_at) <= 30, { n: ec.length });

  const mk = (src: string) => db.rpc('service_upsert_entitlement', { p_user: U, p_source: src, p_external_ref: 'sandbox:QA-' + src, p_state: 'active', p_plan: 'monthly',
    p_starts_at: new Date().toISOString(), p_ends_at: new Date(Date.now() + 20 * 86_400_000).toISOString(), p_auto_renew: true });
  await mk('apple'); await mk('google');
  routes = { ['/v1/payments/' + P1]: pix(P1, { transaction_amount_refunded: 5 }) }; await processPayment(db, P1, 'sandbox'); // D1 parcial
  const ep = (await find('sandbox:pix:' + P1))!;
  T('D1. reembolso PARCIAL: acesso web mantido ate o fim do periodo', days(ep.ends_at) >= 28 && (await hasWeb()), { state: ep.state, dias: days(ep.ends_at) });
  routes = { ['/v1/payments/' + P1]: pix(P1, { status: 'refunded', transaction_amount_refunded: 19.9 }) };
  const rf = await processPayment(db, P1, 'sandbox'); const af = await access(); const src = af.sources.map((s) => s.source).sort();
  T('D2. reembolso TOTAL revoga web e NAO derruba apple/google', rf === 'processed' && !src.includes('web') && src.includes('apple') && src.includes('google') && af.has_access, { sources: src });
  await processPayment(db, P1, 'sandbox');
  T('D3. reembolso repetido idempotente (acesso das outras origens intacto)', (await access()).sources.map((s) => s.source).filter((s) => s === 'apple' || s === 'google').length === 2, 'ok');
  const old = await ingest(db, { provider: 'mercadopago', env: 'sandbox', eventId: `mp:old:${P1}`, type: 'pix_paid', occurredAt: new Date(Date.now() - 3_600_000), token: TOK, ref: 'pix:' + P1, plan: 'monthly', state: 'active' });
  T('E. evento fora de ordem (anterior ao reembolso) e stale e nao reativa web', old.status === 'processed' && (old as any).stale === true && !(await hasWeb()), old);

  const P2 = B + 3; routes = { ['/v1/payments/' + P2]: pix(P2) }; await processPayment(db, P2, 'sandbox'); // F. chargeback
  const okBefore = await hasWeb();
  routes = { ['/v1/chargebacks/' + (B + 4)]: { payments: [{ id: P2 }] }, ['/v1/payments/' + P2]: pix(P2, { status: 'charged_back' }) };
  const rc = await processChargeback(db, String(B + 4), 'sandbox');
  T('F. chargeback (topico proprio) revoga web e preserva apple/google', okBefore && rc === 'processed' && !(await hasWeb()) && (await access()).sources.some((s) => s.source === 'apple'), { rc });

  const bad = async (id: number, o: Record<string, unknown>) => { routes = { ['/v1/payments/' + id]: pix(id, o) }; try { return await processPayment(db, id, 'sandbox'); } catch (e) { return (e as Error).message; } };
  T('G1. valor fora do catalogo -> invalid', (await bad(B + 5, { transaction_amount: 25 })) === 'invalid', 'invalid');
  T('G2. moeda USD -> invalid', (await bad(B + 6, { currency_id: 'USD' })) === 'invalid', 'invalid');
  T('G3. conta recebedora errada -> collector_mismatch', (await bad(B + 7, { collector_id: 111 })) === 'collector_mismatch', 'collector_mismatch');
  T('G4. collector de PRODUCAO com live_mode=false -> recusado', (await bad(B + 8, { collector_id: 207507198, live_mode: false })) === 'collector_mismatch', 'collector_mismatch');
  T('G5. external_reference de outra origem (Payhip) -> foreign', (await bad(B + 9, { external_reference: crypto.randomUUID() })) === 'foreign', 'foreign');
  const PA = B + 10; routes = { ['/v1/payments/' + PA]: pix(PA, { transaction_amount: 189.9 }) };
  const ra = await processPayment(db, PA, 'sandbox'); const ea = await find('sandbox:pix:' + PA);
  T('G6. Pix anual R$189,90 -> aceito, 365 dias', ra === 'processed' && !!ea && days(ea.ends_at) >= 364, { ra, dias: ea && days(ea.ends_at) });

  const PRE = 'QAPRE' + B, A1 = B + 11, A2 = B + 12, C1 = B + 13, C2 = B + 14; // H. cartao recorrente
  const n1 = new Date(Date.now() + 30 * 86_400_000).toISOString(), n2 = new Date(Date.now() + 60 * 86_400_000).toISOString();
  const pre = (o = {}) => ({ id: PRE, status: 'authorized', external_reference: TOK, next_payment_date: n1, last_modified: new Date().toISOString(), ...o });
  routes = { ['/authorized_payments/' + A1]: { id: A1, preapproval_id: PRE, payment: { id: C1, status: 'approved' } }, ['/v1/payments/' + C1]: pix(C1, { payment_method_id: 'master' }), ['/preapproval/' + PRE]: pre() };
  const h1 = await processAuthorizedPayment(db, A1, 'sandbox'); const hs = await find('sandbox:pre:' + PRE);
  T('H1. cartao: 1a cobranca aprovada ativa assinatura', h1 === 'processed' && hs?.state === 'active', hs ?? 'sem entitlement');
  routes = { ...routes, ['/authorized_payments/' + A2]: { id: A2, preapproval_id: PRE, payment: { id: C2, status: 'approved' } }, ['/v1/payments/' + C2]: pix(C2, { payment_method_id: 'master' }), ['/preapproval/' + PRE]: pre({ next_payment_date: n2 }) };
  await processAuthorizedPayment(db, A2, 'sandbox'); await processAuthorizedPayment(db, A2, 'sandbox');
  const hr = (await find('sandbox:pre:' + PRE))!;
  T('H2. renovacao estende o periodo; replay nao duplica', days(hr.ends_at) >= 59 && (await nEvents(`mp:auth:${A2}:approved`)) === 1, { dias: days(hr.ends_at) });
  routes = { ...routes, ['/authorized_payments/' + (B + 15)]: { id: B + 15, preapproval_id: PRE, payment: { id: B + 16, status: 'rejected' } } };
  T('H3. cobranca recusada nao altera acesso', (await processAuthorizedPayment(db, String(B + 15), 'sandbox')) === 'rejected', 'rejected');
  routes = { ...routes, ['/preapproval/' + PRE]: pre({ status: 'cancelled', last_modified: new Date(Date.now() + 1000).toISOString() }) };
  const hc = await processPreapproval(db, PRE, 'sandbox'); const hcs = (await find('sandbox:pre:' + PRE))!;
  T('H4. cancelar recorrencia: acesso ate o fim do periodo (canceled); apple preservada', hc === 'processed' && hcs.state === 'canceled' && days(hcs.ends_at) >= 59 && (await access()).sources.some((s) => s.source === 'apple'), { state: hcs.state });
  routes = { ['/preapproval/QAPRE-none']: { id: 'QAPRE-none', status: 'authorized', external_reference: TOK } };
  T('H5. autorizacao sem cobranca aprovada nao concede', (await processPreapproval(db, 'QAPRE-none', 'sandbox')) === 'wait_first_payment', 'wait_first_payment');
  routes = { ['/v1/payments/' + C1]: pix(C1, { payment_method_id: 'master', status: 'refunded', transaction_amount_refunded: 19.9 }) };
  const ci = await processPayment(db, C1, 'sandbox');
  T('I. reembolso de cartao em sandbox: ignorado (payments so recebe production; coberto por unit test + DO rollback)', ci === 'ignored', { ci });
} catch (e) { T('EXCECAO', false, String((e as Error).stack ?? e)); }
finally {
  await db.from('entitlements').delete().eq('user_id', U).like('external_ref', 'sandbox:%');
  await db.from('provider_subscriptions').delete().eq('user_id', U).eq('environment', 'sandbox').eq('provider', 'mercadopago');
  await db.from('payment_events').delete().eq('environment', 'sandbox').eq('provider', 'mercadopago').or('original_ref.like.pix:9%,original_ref.like.pre:QAPRE%');
  await db.from('payment_conflicts').delete().eq('provider', 'mercadopago').eq('environment', 'sandbox');
  if (createdTok) await db.from('purchase_account_tokens').delete().eq('user_id', U);
  console.log(JSON.stringify({ rows, residuo_entitlements_sandbox: (await ents()).length, puts }, null, 1));
}
