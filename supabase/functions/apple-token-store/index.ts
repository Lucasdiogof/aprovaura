// Guarda (cifrado) o refresh token da Apple do usuário logado, para revogá-lo ao excluir a conta.
// O usuário vem SEMPRE do JWT (auth.getUser), nunca do corpo. Só aceita quem de fato tem identidade Apple.
// Corpo: { client: 'native' | 'web', authorization_code?: string, refresh_token?: string }
//  - native (iOS): authorization_code do SignInWithApple; trocamos por refresh_token aqui (client_secret só no servidor).
//  - web (OAuth/Supabase): refresh_token que o Supabase devolve na sessão logo após o login.
import { admin, caller, json } from '../_shared/common.ts';
import { AppleClient, exchangeAuthorizationCode, sealToken } from '../_shared/apple_signin.ts';

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method not allowed' }, 405);
  const c = await caller(req, { allowPending: true });
  if (!c) return json({ error: 'invalid session' }, 401);

  const body = await req.json().catch(() => null) as { client?: string; authorization_code?: string; refresh_token?: string } | null;
  const client = body?.client as AppleClient;
  if (client !== 'native' && client !== 'web') return json({ error: 'bad client' }, 400);

  const db = admin();
  const { data: u, error: ue } = await db.auth.admin.getUserById(c.user.id);
  if (ue || !u?.user?.identities?.some((i: { provider: string }) => i.provider === 'apple')) {
    return json({ error: 'no apple identity' }, 403);
  }

  let refresh: string;
  try {
    refresh = body?.refresh_token && client === 'web'
      ? body.refresh_token
      : await exchangeAuthorizationCode(body?.authorization_code ?? '', client);
  } catch { return json({ error: 'apple exchange failed' }, 502); }

  const { error } = await db.from('apple_signin_tokens').upsert({
    user_id: c.user.id, client, token_enc: await sealToken(refresh), updated_at: new Date().toISOString(),
  });
  if (error) return json({ error: 'store failed' }, 500);
  return json({ success: true });
});
