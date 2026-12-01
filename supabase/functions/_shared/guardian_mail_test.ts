import { assert, assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import {
  deletedMail, doneMail, guardianLink, guardianMail, mapRpcError, normLang, requestMail, revokedMail, sendMail,
  type Lang, type MailKind,
} from './guardian_mail.ts';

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

const LANGS: Lang[] = ['pt', 'en', 'es'];
const KINDS: MailKind[] = ['use', 'academic', 'done', 'revoked', 'deleted'];
const LINK = `https://aprovaura.lucksrei.com/responsavel?lang=pt#t=${'a'.repeat(64)}`;

Deno.test('15 combinações: assunto curto, links, validade, legais, sem segredo', () => {
  for (const kind of KINDS) for (const lang of LANGS) {
    const m = guardianMail(kind, lang, kind === 'deleted' ? '' : LINK);
    assert(m.subject.startsWith('AprovaAura') && m.subject.length <= 60, `${kind}/${lang} assunto`);
    assert(m.html.includes(`lang="${lang}"`) && m.html.includes('/privacidade') && m.text.includes('/terms/'));
    assert(m.text.includes('lucksrei') && m.html.includes('<table'));
    if (kind === 'deleted') assert(!m.text.includes('/responsavel'));
    else assert(m.text.includes(LINK) && m.html.includes(`href="${LINK}"`));
    if (kind === 'use' || kind === 'academic') assert(/7 (dias|días|days)/.test(m.text), `${kind}/${lang} validade`);
    assert(!/password|contraseña|service_role|re_[A-Za-z0-9]{10}/i.test(m.text), `${kind}/${lang} sem sensível`);
  }
});
Deno.test('assuntos são distintos por tipo e idioma', () => {
  const s = new Set<string>();
  for (const k of KINDS) for (const l of LANGS) s.add(guardianMail(k, l, LINK).subject);
  assertEquals(s.size, 15);
});
Deno.test('acompanhamento acadêmico menciona as duas autorizações; uso não', () => {
  assert(requestMail('en', LINK, 7, 'academic').text.includes('two authorizations'));
  assert(!requestMail('en', LINK).text.includes('two authorizations'));
  assert(revokedMail('es', LINK).text.includes('revocada') && deletedMail('pt').text.includes('excluída'));
  assert(doneMail('pt', LINK).subject.includes('registrada'));
});
Deno.test('HTML escapa o link (sem injeção)', () => {
  assert(!guardianMail('use', 'pt', 'https://x.test/"><script>alert(1)</script>').html.includes('<script>'));
});

Deno.test('sendMail: sem chave, erro HTTP ou exceção do provedor => false, sem vazar segredo', async () => {
  const f = globalThis.fetch;
  const m = requestMail('pt', LINK);
  try {
    Deno.env.delete('RESEND_API_KEY'); Deno.env.delete('GUARDIAN_MAIL_FROM');
    assertEquals(await sendMail('t@example.com', m), false);
    Deno.env.set('RESEND_API_KEY', 're_testkey_0000000000'); Deno.env.set('GUARDIAN_MAIL_FROM', 'AprovaAura <no-reply@example.com>');
    let body = '';
    globalThis.fetch = (_u, init) => { body = String(init?.body); return Promise.resolve(new Response('{"message":"boom"}', { status: 422 })); };
    assertEquals(await sendMail('t@example.com', m), false);
    assert(JSON.parse(body).html.includes('<table') && JSON.parse(body).text && !body.includes('re_testkey'));
    globalThis.fetch = () => Promise.reject(new Error('network'));
    assertEquals(await sendMail('t@example.com', m), false);
    globalThis.fetch = () => Promise.resolve(new Response('{"id":"x"}', { status: 200 }));
    assertEquals(await sendMail('t@example.com', m), true);
  } finally { globalThis.fetch = f; Deno.env.delete('RESEND_API_KEY'); Deno.env.delete('GUARDIAN_MAIL_FROM'); }
});
