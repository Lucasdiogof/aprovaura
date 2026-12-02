import { assertEquals } from 'jsr:@std/assert@1';
import { evaluatePipeline, type Gate, type PipelineDeps } from './pipeline.ts';
import type { PlanItem } from './orchestrator.ts';

const plan: PlanItem[] = [
  { provider: 'google', model: 'g', timeout_ms: 1000 },
  { provider: 'groq', model: 'q', timeout_ms: 1000 },
];

function harness(gate: Gate | null, over: Partial<PipelineDeps> = {}) {
  const calls: string[] = [];
  let ran: string[] = [];
  const deps: PipelineDeps = {
    hasCredentials: () => true,
    gate: () => { calls.push('gate'); return Promise.resolve(gate); },
    plan: () => { calls.push('plan'); return Promise.resolve(plan); },
    start: () => { calls.push('start(quota)'); return Promise.resolve({ ok: true }); },
    run: (p) => { calls.push('provider'); ran = p.map((x) => x.provider); return Promise.resolve({ ok: true }); },
    ...over,
  };
  return { deps, calls, ran: () => ran };
}

for (const code of ['age_required', 'guardian_required', 'denied'] as const) {
  Deno.test(`gate ${code}: 403 com código, sem plano, sem cota, sem provedor`, async () => {
    const h = harness({ code, adult: false });
    const r = await evaluatePipeline(h.deps);
    assertEquals(r.status, 403);
    assertEquals(r.body.code, code);
    assertEquals(r.body.reason, 'not_allowed'); // compatível com apps já publicados
    assertEquals(h.calls, ['gate']);
  });
}

Deno.test('menor de 16-17 sem autorização (guardian_required): bloqueado e cota intacta', async () => {
  const h = harness({ code: 'guardian_required', adult: false });
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 403);
  assertEquals(h.calls.includes('start(quota)'), false);
  assertEquals(h.calls.includes('provider'), false);
});

Deno.test('erro ao consultar o gate: falha fechada (503), nada mais roda', async () => {
  const h = harness(null);
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 503);
  assertEquals(h.calls, ['gate']);
});

Deno.test('adulto: ordem gate -> plano -> cota -> provedor; Gemini permitido', async () => {
  const h = harness({ code: 'ok', adult: true });
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 200);
  assertEquals(h.calls, ['gate', 'plan', 'start(quota)', 'provider']);
  assertEquals(h.ran(), ['google', 'groq']);
});

Deno.test('menor autorizado: passa, mas Gemini NUNCA entra no plano', async () => {
  const h = harness({ code: 'ok', adult: false });
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 200);
  assertEquals(h.ran(), ['groq']);
});

Deno.test('menor autorizado com só Gemini configurado: sem provedor, cota intacta', async () => {
  const h = harness({ code: 'ok', adult: false }, { plan: () => Promise.resolve([plan[0]]) });
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 503);
  assertEquals(h.calls.includes('start(quota)'), false);
  assertEquals(h.calls.includes('provider'), false);
});

Deno.test('intervalo mínimo recusado: 429 too_frequent, nenhum provedor é chamado', async () => {
  const h = harness({ code: 'ok', adult: true }, { start: () => Promise.resolve({ ok: false, reason: 'too_frequent' }) });
  const r = await evaluatePipeline(h.deps);
  assertEquals(r.status, 429);
  assertEquals(r.body.reason, 'too_frequent');
  assertEquals(h.calls.includes('provider'), false);
});
