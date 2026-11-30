// Sign in with Apple — revogação de token na exclusão da conta (App Store 5.1.1(v)).
// Segredos SÓ em variáveis de ambiente das Edge Functions (Supabase Secrets):
//   APPLE_SIGNIN_TEAM_ID, APPLE_SIGNIN_KEY_ID, APPLE_SIGNIN_PRIVATE_KEY (PEM do .p8),
//   APPLE_SIGNIN_NATIVE_CLIENT_ID (bundle id; padrão com.lucasdiogof.aprovaura), APPLE_SIGNIN_SERVICES_ID (Services ID),
//   APPLE_TOKEN_ENC_KEY (32 bytes em base64: cifra o refresh token em repouso).
// Nunca logar nem devolver token, segredo ou chave.
import { importPKCS8, SignJWT } from 'npm:jose@5';

export const APPLE_AUD = 'https://appleid.apple.com';
export type AppleClient = 'native' | 'web';

export const clientIdFor = (c: AppleClient): string =>
  c === 'native'
    ? Deno.env.get('APPLE_SIGNIN_NATIVE_CLIENT_ID') ?? 'com.lucasdiogof.aprovaura'
    : Deno.env.get('APPLE_SIGNIN_SERVICES_ID') ?? '';

/** client_secret da Apple: JWT ES256 curto (a Apple aceita até 6 meses; usamos 5 min porque geramos a cada chamada). */
export async function appleClientSecret(clientId: string): Promise<string> {
  const key = await importPKCS8(Deno.env.get('APPLE_SIGNIN_PRIVATE_KEY')!.replace(/\\n/g, '\n'), 'ES256');
  return await new SignJWT({})
    .setProtectedHeader({ alg: 'ES256', kid: Deno.env.get('APPLE_SIGNIN_KEY_ID')! })
    .setIssuer(Deno.env.get('APPLE_SIGNIN_TEAM_ID')!).setIssuedAt().setExpirationTime('5m')
    .setAudience(APPLE_AUD).setSubject(clientId).sign(key);
}

const form = (o: Record<string, string>) => new URLSearchParams(o).toString();
const post = (path: string, body: Record<string, string>) =>
  fetch(`${APPLE_AUD}/auth/${path}`, {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' }, body: form(body),
  });

/** Troca o authorization_code (válido ~5 min, uso único) por um refresh_token revogável. */
export async function exchangeAuthorizationCode(code: string, client: AppleClient): Promise<string> {
  const clientId = clientIdFor(client);
  const r = await post('token', {
    client_id: clientId, client_secret: await appleClientSecret(clientId), code, grant_type: 'authorization_code',
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || typeof j.refresh_token !== 'string') throw new Error('apple_token_exchange_' + r.status);
  return j.refresh_token;
}

/** Revoga o refresh_token. `invalid_grant` = já revogado/expirado: conta como sucesso (idempotente). */
export async function revokeRefreshToken(refreshToken: string, client: AppleClient): Promise<void> {
  const clientId = clientIdFor(client);
  const r = await post('revoke', {
    client_id: clientId, client_secret: await appleClientSecret(clientId), token: refreshToken, token_type_hint: 'refresh_token',
  });
  if (r.ok) return;
  const j = await r.json().catch(() => ({}));
  if (r.status === 400 && j.error === 'invalid_grant') return;
  throw new Error('apple_revoke_' + r.status);
}

// ---- cifra em repouso (AES-GCM, IV aleatório por registro) ----------------------------------------------------------
const b64 = (u: Uint8Array) => btoa(String.fromCharCode(...u));
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
const aesKey = () => crypto.subtle.importKey('raw', unb64(Deno.env.get('APPLE_TOKEN_ENC_KEY')!), 'AES-GCM', false, ['encrypt', 'decrypt']);

export async function sealToken(plain: string): Promise<string> {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const ct = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, await aesKey(), new TextEncoder().encode(plain)));
  return b64(iv) + '.' + b64(ct);
}

export async function openToken(sealed: string): Promise<string> {
  const [iv, ct] = sealed.split('.');
  return new TextDecoder().decode(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: unb64(iv) }, await aesKey(), unb64(ct)));
}
