import { assert, assertEquals, assertRejects } from 'jsr:@std/assert@1';
import { exportPKCS8, jwtVerify, decodeProtectedHeader } from 'npm:jose@5';
import { appleClientSecret, openToken, revokeRefreshToken, sealToken } from './apple_signin.ts';

const kp = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify']);
Deno.env.set('APPLE_SIGNIN_PRIVATE_KEY', await exportPKCS8(kp.privateKey));
Deno.env.set('APPLE_SIGNIN_KEY_ID', 'KEY123');
Deno.env.set('APPLE_SIGNIN_TEAM_ID', 'TEAM123');
Deno.env.set('APPLE_SIGNIN_NATIVE_CLIENT_ID', 'com.example.app');
Deno.env.set('APPLE_TOKEN_ENC_KEY', btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32)))));

function mockFetch(status: number, body: unknown) {
  const calls: { url: string; body: string }[] = [];
  const orig = globalThis.fetch;
  globalThis.fetch = ((u: string, init: RequestInit) => {
    calls.push({ url: String(u), body: String(init.body) });
    return Promise.resolve(new Response(JSON.stringify(body), { status }));
  }) as typeof fetch;
  return { calls, restore: () => (globalThis.fetch = orig) };
}

Deno.test('client_secret é ES256 com iss/sub/aud/kid corretos', async () => {
  const jwt = await appleClientSecret('com.example.app');
  assertEquals(decodeProtectedHeader(jwt).kid, 'KEY123');
  const { payload } = await jwtVerify(jwt, kp.publicKey, { issuer: 'TEAM123', audience: 'https://appleid.apple.com' });
  assertEquals(payload.sub, 'com.example.app');
});

Deno.test('cifra: ida e volta, IV diferente a cada vez, adulteração falha', async () => {
  const a = await sealToken('rt-abc'), b = await sealToken('rt-abc');
  assert(a !== b && !a.includes('rt-abc'));
  assertEquals(await openToken(a), 'rt-abc');
  await assertRejects(() => openToken(a.slice(0, -4) + 'AAAA'));
});

Deno.test('revoke: ok, invalid_grant vira sucesso, outro erro propaga', async () => {
  let m = mockFetch(200, {});
  await revokeRefreshToken('rt', 'native');
  assert(m.calls[0].url.endsWith('/auth/revoke') && m.calls[0].body.includes('token=rt') && m.calls[0].body.includes('client_id=com.example.app'));
  m.restore();
  m = mockFetch(400, { error: 'invalid_grant' });
  await revokeRefreshToken('rt', 'native');
  m.restore();
  m = mockFetch(500, { error: 'server_error' });
  await assertRejects(() => revokeRefreshToken('rt', 'native'));
  m.restore();
});
