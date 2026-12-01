// Pede a autorização do RESPONSÁVEL para o acompanhamento acadêmico de um aluno menor.
// 1) a identidade do aluno vem do JWT (auth.getUser; verify_jwt = false como as demais, pois as chaves modernas não são JWT); nunca de parâmetro;
// 2) service_create_guardian_request (só service_role) registra a faixa, gera o token (só o hash fica no banco) e o
//    devolve AQUI, jamais ao navegador do menor;
// 3) o link /responsavel?t=TOKEN vai por e-mail ao responsável. Envio: Resend (mesmo provedor do SMTP do Auth; plano gratuito)
//    com RESEND_API_KEY + GUARDIAN_MAIL_FROM. Só no QA local, MAIL_SINK_URL (Mailpit /api/v1/send) substitui o Resend.
// Deploy: supabase functions deploy guardian-consent-request (verify_jwt = false no config.toml) e definir os secrets acima.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.47.10';
import { publishableKey, secretKey } from '../_shared/keys.ts';

const APP = Deno.env.get('APP_ORIGIN') ?? 'https://aprovaura.lucksrei.com';
const ORIGINS = [APP, ...(Deno.env.get('QA_ORIGIN') ? [Deno.env.get('QA_ORIGIN')!] : [])];
const cors = (req: Request) => ({
  'Access-Control-Allow-Origin': ORIGINS.includes(req.headers.get('Origin') ?? '') ? req.headers.get('Origin')! : ORIGINS[0],
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Vary': 'Origin',
});
const json = (req: Request, status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors(req), 'Content-Type': 'application/json' } });

const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
const TXT: Record<string, { subject: string; body: (name: string, link: string) => string; btn: string }> = {
  pt: {
    subject: 'Autorização do responsável — AprovaAura',
    btn: 'Revisar e decidir',
    body: (n, l) => `${n} usa o AprovaAura (app de estudos para vestibular e ENEM) e indicou este e-mail como o do responsável. ` +
      `Se você autorizar, o professor parceiro vinculado a ${n} poderá ver o desempenho de estudo dele(a) (nome, estatísticas de estudo). ` +
      `Nenhum dado de pagamento ou e-mail é compartilhado. Você pode recusar agora ou revogar depois, pelo mesmo link. O link vale por 7 dias. ` +
      `Se você não reconhece este pedido, ignore este e-mail: nada será compartilhado.\n${l}`,
  },
  en: {
    subject: 'Guardian authorization — AprovaAura',
    btn: 'Review and decide',
    body: (n, l) => `${n} uses AprovaAura (a study app for entrance exams) and listed this e-mail as their guardian's. ` +
      `If you authorize, the partner teacher linked to ${n} can see their study performance (name, study statistics). ` +
      `No payment data or e-mail is shared. You can decline now or revoke later with the same link. The link is valid for 7 days. ` +
      `If you do not recognize this request, ignore this e-mail: nothing will be shared.\n${l}`,
  },
  es: {
    subject: 'Autorización del responsable — AprovaAura',
    btn: 'Revisar y decidir',
    body: (n, l) => `${n} usa AprovaAura (app de estudio para exámenes de ingreso) y indicó este correo como el de su responsable. ` +
      `Si autorizas, el profesor socio vinculado a ${n} podrá ver su desempeño de estudio (nombre, estadísticas de estudio). ` +
      `No se comparten datos de pago ni correo. Puedes rechazar ahora o revocar después con el mismo enlace. El enlace vale 7 días. ` +
      `Si no reconoces esta solicitud, ignora este correo: no se compartirá nada.\n${l}`,
  },
};

async function sendMail(to: string, subject: string, text: string, html: string): Promise<boolean> {
  const sink = Deno.env.get('MAIL_SINK_URL'); // só QA local (Mailpit)
  if (sink) {
    const r = await fetch(sink, { method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ From: { Email: 'responsavel@aprovaura.local', Name: 'AprovaAura' }, To: [{ Email: to }], Subject: subject, Text: text, HTML: html }) });
    return r.ok;
  }
  const key = Deno.env.get('RESEND_API_KEY'), from = Deno.env.get('GUARDIAN_MAIL_FROM');
  if (!key || !from) return false;
  const r = await fetch('https://api.resend.com/emails', { method: 'POST',
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ from, to: [to], subject, text, html }) });
  return r.ok;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors(req) });
  if (req.method !== 'POST') return json(req, 405, { error: 'method_not_allowed' });
  const auth = req.headers.get('Authorization');
  if (!auth) return json(req, 401, { error: 'unauthorized' });
  const url = Deno.env.get('SUPABASE_URL')!;
  const caller = createClient(url, publishableKey(), { global: { headers: { Authorization: auth } } });
  const { data: u, error: uErr } = await caller.auth.getUser();
  if (uErr || !u.user) return json(req, 401, { error: 'unauthorized' });

  let b: Record<string, unknown>;
  try { b = await req.json(); } catch { return json(req, 400, { error: 'invalid_json' }); }
  const band = String(b.age_band ?? ''), email = String(b.guardian_email ?? '').trim().toLowerCase();
  const lang = ['pt', 'en', 'es'].includes(String(b.lang)) ? String(b.lang) : 'pt';

  const svc = createClient(url, secretKey());
  const r = await svc.rpc('service_create_guardian_request', { p_student: u.user.id, p_band: band, p_email: email });
  if (r.error) {
    const map: Record<string, [number, string]> = { P0053: [400, 'invalid_age_band'], P0058: [400, 'invalid_guardian_email'], P0059: [429, 'too_many_requests'] };
    const [st, code] = map[r.error.code ?? ''] ?? [500, 'failed'];
    return json(req, st, { error: code });
  }
  const meta = u.user.user_metadata ?? {};
  const name = String(meta.name ?? meta.username ?? 'O aluno').split(' ')[0].slice(0, 40);
  const t = TXT[lang];
  const link = `${APP}/responsavel?t=${r.data}`;
  const text = t.body(name, link);
  const html = `<p>${esc(t.body(name, '')).replace(/\n/g, '<br>')}</p><p><a href="${link}" style="background:#6C4DFF;color:#fff;padding:12px 20px;border-radius:10px;text-decoration:none">${t.btn}</a></p><p style="color:#666;font-size:12px">${link}</p>`;
  const sent = await sendMail(email, t.subject, text, html);
  if (!sent) return json(req, 503, { error: 'mail_unavailable' });
  return json(req, 200, { sent: true });
});
