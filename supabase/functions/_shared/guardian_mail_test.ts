import { assert, assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { guardianLink, mapRpcError, normLang, requestMail } from './guardian_mail.ts';

Deno.test('token fica no fragmento, nunca na query', () => {
  const l = guardianLink('https://x.test/', 'abc', 'pt');
  assertEquals(l, 'https://x.test/responsavel?lang=pt#t=abc');
  assert(!l.split('#')[0].includes('abc'));
});
Deno.test('idioma desconhecido cai em pt; e-mail contém link e validade', () => {
  assertEquals(normLang('fr'), 'pt');
  const m = requestMail('en', 'https://l', 7);
  assert(m.text.includes('https://l') && m.text.includes('7 days'));
});
Deno.test('erros do RPC viram códigos estáveis', () => {
  assertEquals(mapRpcError('P0076'), ['already_used', 409]);
  assertEquals(mapRpcError('P0073', 'guardian email must differ'), ['same_email', 400]);
  assertEquals(mapRpcError('23505'), ['too_many', 429]); // pedido pendente concorrente (índice único)
  assertEquals(mapRpcError('XX'), ['server_error', 500]);
});
