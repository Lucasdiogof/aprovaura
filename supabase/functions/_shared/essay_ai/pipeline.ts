// Núcleo testável de evaluate-essay: a ORDEM é o contrato de segurança.
//   1) gate de idade/autorização  2) plano de provedores  3) reserva de cota (start)  4) provedor externo.
// Nada de (2)-(4) acontece se (1) recusar; nenhum provedor é chamado se (3) falhar. Dependências injetadas p/ teste.
import type { PlanItem } from './orchestrator.ts';
import type { ProviderName } from './providers.ts';

export type Gate = { code: 'ok' | 'age_required' | 'guardian_required' | 'denied'; adult: boolean };
export type PipelineDeps = {
  gate: () => Promise<Gate | null>; // null = erro ao consultar (falha fechada)
  plan: () => Promise<PlanItem[] | null>;
  start: () => Promise<{ ok: true } | { ok: false; reason: string }>; // reserva a cota
  run: (plan: PlanItem[]) => Promise<{ ok: boolean }>; // chama provedor(es)
  hasCredentials: (p: ProviderName) => boolean;
};
export type PipelineResult = { status: number; body: Record<string, unknown> };

/** Gemini ('google') só para adulto conhecido: sem compatibilidade comprovada para menores. */
export function planForGate(plan: PlanItem[], gate: Gate, has: (p: ProviderName) => boolean): PlanItem[] {
  return plan.filter((p) => has(p.provider) && (gate.adult || p.provider !== 'google'));
}

export async function evaluatePipeline(d: PipelineDeps): Promise<PipelineResult> {
  const gate = await d.gate();
  if (!gate) return { status: 503, body: { error: 'temporarily unavailable', reason: 'provider_unavailable' } };
  if (gate.code !== 'ok') {
    // reason 'not_allowed' mantido p/ apps 1.3.0/1.3.1 já publicados; `code` diz o motivo exato.
    return { status: 403, body: { error: 'not allowed', reason: 'not_allowed', code: gate.code } };
  }
  const full = await d.plan();
  if (!full) return { status: 503, body: { error: 'temporarily unavailable', reason: 'provider_unavailable' } };
  const plan = planForGate(full, gate, d.hasCredentials);
  if (plan.length === 0) return { status: 503, body: { error: 'no provider available', reason: 'provider_unavailable' } };
  const s = await d.start();
  if (!s.ok) return { status: s.reason === 'not_found' ? 404 : s.reason === 'too_frequent' ? 429 : 409, body: { error: 'cannot start evaluation', reason: s.reason } };
  const r = await d.run(plan);
  return r.ok ? { status: 200, body: { status: 'evaluated' } } : { status: 502, body: { status: 'failed', reason: 'provider_unavailable' } };
}
