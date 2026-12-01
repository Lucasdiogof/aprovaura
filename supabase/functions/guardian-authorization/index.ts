// Cadastro assistido (menores). Duas portas:
//  * {action:'request'}  -> exige o JWT do menor (validado no GoTrue). Cria o pedido no banco (o token NUNCA volta ao app)
//    e envia o e-mail ao responsável pelo Resend. Sem e-mail configurado => 503 e o pedido é cancelado.
//  * {action:'status'|'decide'|'set_scope'|'delete', token} -> sem sessão: o token do e-mail é a credencial (256 bits,
//    só o hash fica no banco; autorização de uso único; revogar/excluir pelo mesmo link segue válido).
// verify_jwt = false no config.toml: o chamador é validado AQUI antes de qualquer efeito.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.47.10';
import { publishableKey } from '../_shared/keys.ts';
import { admin, json } from '../_shared/common.ts';
import { openToken, revokeRefreshToken } from '../_shared/apple_signin.ts';
import { deletedMail, doneMail, guardianLink, mapRpcError, normLang, requestMail, revokedMail, sendMail } from '../_shared/guardian_mail.ts';

const BASE = () => Deno.env.get('GUARDIAN_PAGE_BASE') ?? 'https://aprovaura.lucksrei.com';
const err = (code: string, status: number) => json({ error: code }, status);
const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, apikey, content-type, x-client-info',
  'access-control-allow-methods': 'POST, OPTIONS',
};
const cors = (r: Response) => { for (const [k, v] of Object.entries(CORS)) r.headers.set(k, v); return r; };

// Hash do IP com sal do projeto: trilha mínima, não identifica a pessoa sozinho.
async function ipHash(req: Request): Promise<string | null> {
  const ip = (req.headers.get('x-forwarded-for') ?? '').split(',')[0].trim();
  if (!ip) return null;
  const salt = Deno.env.get('GUARDIAN_IP_SALT') ?? 'aura-guardian';
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(`${salt}:${ip}`));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('').slice(0, 32);
}

async function handle(req: Request): Promise<Response> {
  if (req.method !== 'POST') return err('method_not_allowed', 405);
  let b: Record<string, unknown>;
  try { b = await req.json(); } catch { return err('bad_request', 400); }
  const action = String(b.action ?? '');
  const lang = normLang(b.lang);
  const db = admin();

  if (action === 'request') {
    const auth = req.headers.get('Authorization');
    if (!auth) return err('unauthorized', 401);
    const c = createClient(Deno.env.get('SUPABASE_URL')!, publishableKey(),
      { global: { headers: { Authorization: auth } }, auth: { persistSession: false } });
    const { data, error } = await c.auth.getUser();
    if (error || !data?.user) return err('unauthorized', 401);
    const email = String(b.guardian_email ?? '');
    const { data: token, error: e } = await db.rpc('guardian_create_request', {
      p_user: data.user.id, p_email: email, p_want_share: b.want_share === true, p_ip_hash: await ipHash(req) });
    if (e || typeof token !== 'string') { const [code, st] = mapRpcError(e?.code, e?.message); return err(code, st); }
    const sent = await sendMail(email.trim().toLowerCase(), requestMail(lang, guardianLink(BASE(), token, lang), 7, b.want_share === true ? 'academic' : 'use'));
    if (!sent) {
      await db.rpc('guardian_cancel_request', { p_token: token });
      return err('mail_unavailable', 503);
    }
    return json({ ok: true });
  }

  const token = String(b.token ?? '');
  if (!/^[0-9a-f]{64}$/.test(token)) return err('invalid', 404);
  const ip = await ipHash(req);
  const rpc = async (fn: string, args: Record<string, unknown>) => {
    const { data, error } = await db.rpc(fn, args);
    if (error) { const [code, st] = mapRpcError(error.code, error.message); return err(code, st); }
    return json(data ?? { ok: true });
  };
  // E-mail de confirmação ao responsável: melhor esforço, nunca falha a ação.
  const confirm = async (revoked = false) => {
    const { data: to } = await db.rpc('guardian_email_for', { p_token: token });
    const link = guardianLink(BASE(), token, lang);
    if (typeof to === 'string' && to) await sendMail(to, revoked ? revokedMail(lang, link) : doneMail(lang, link));
  };

  switch (action) {
    case 'status': return rpc('guardian_status', { p_token: token });
    case 'decide': {
      const r = await rpc('guardian_decide', { p_token: token, p_use: b.use === true, p_share: b.share === true,
        p_declared: b.declared === true, p_ip_hash: ip });
      if (r.ok) await confirm();
      return r;
    }
    case 'set_scope': {
      const r = await rpc('guardian_set_scope', { p_token: token, p_scope: String(b.scope ?? ''),
        p_granted: b.granted === true, p_ip_hash: ip });
      if (r.ok) await confirm(b.granted !== true);
      return r;
    }
    case 'delete': {
      const { data: to } = await db.rpc('guardian_email_for', { p_token: token }); // antes: a conta some junto
      const { data: uid, error } = await db.rpc('guardian_account_for_delete', { p_token: token });
      if (error || typeof uid !== 'string') { const [code, st] = mapRpcError(error?.code, error?.message); return err(code, st); }
      // Apple (5.1.1(v)): revoga antes de apagar; se a Apple falhar a conta fica intacta e dá para tentar de novo.
      const { data: apple } = await db.from('apple_signin_tokens').select('client, token_enc').eq('user_id', uid).maybeSingle();
      if (apple) {
        try { await revokeRefreshToken(await openToken(apple.token_enc), apple.client); }
        catch { return err('apple_revoke_failed', 502); }
      }
      const { error: de } = await db.auth.admin.deleteUser(uid);
      if (de) return err('server_error', 500);
      if (typeof to === 'string' && to) await sendMail(to, deletedMail(lang));
      return json({ ok: true, deleted: true });
    }
    default: return err('bad_request', 400);
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  return cors(await handle(req));
});
