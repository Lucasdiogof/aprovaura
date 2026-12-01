// E-mails do responsável (cadastro assistido de menores). Sem dependência externa: HTML com tabelas/CSS inline + texto.
// Sem senhas, sem dados acadêmicos/financeiros: só o link com o token (no fragmento) e texto fixo.
export type Lang = 'pt' | 'en' | 'es';
export const normLang = (l: unknown): Lang => (l === 'en' || l === 'es' ? l : 'pt');

/** O token vai no FRAGMENTO (#t=): não entra em log de servidor nem em Referer. */
export function guardianLink(base: string, token: string, lang: Lang): string {
  return `${base.replace(/\/+$/, '')}/responsavel?lang=${lang}#t=${token}`;
}

/** use = autorizar utilização; academic = utilização + acompanhamento acadêmico; done = decisão registrada;
 *  revoked = revogação; deleted = exclusão de conta. */
export type MailKind = 'use' | 'academic' | 'done' | 'revoked' | 'deleted';
export type Mail = { subject: string; text: string; html: string };

const SITE = 'https://aprovaura.lucksrei.com';
// Privacidade é rota do app; Termos vivem na página do produto (HTTP 200 verificado em docs/release).
const LEGAL = (base: string) => ({ privacy: `${base}/privacidade`, terms: 'https://lucksrei.com/projects/aura/terms/' });

type Copy = { subject: string; title: string; body: string[]; cta?: string; ignore?: string; manage?: string };
type L = { hi: string; legal: [string, string]; foot: string; days: (n: number) => string; k: Record<MailKind, Copy> };

const T: Record<Lang, L> = {
  pt: {
    hi: 'Olá,', legal: ['Privacidade', 'Termos de uso'],
    foot: 'AprovaAura é um produto Lucksrei Systems. E-mail automático, não responda.',
    days: (n) => `Este link vale por ${n} dias e só pode ser usado uma vez para autorizar.`,
    k: {
      use: { subject: 'AprovaAura: autorização de responsável', title: 'Autorize o uso do AprovaAura',
        body: ['Alguém informou este e-mail como responsável por uma pessoa menor de idade que quer usar o AprovaAura, um app de estudos para ENEM, vestibulares e concursos.',
          'Pedimos a sua autorização para que a conta possa usar o app. Sem ela, a conta fica sem acesso ao conteúdo.'],
        cta: 'Ver pedido e decidir', ignore: 'Se você não reconhece este pedido, ignore este e-mail: o endereço é apagado quando o pedido vence.',
        manage: 'Pelo mesmo link você pode revogar a autorização e excluir a conta quando quiser.' },
      academic: { subject: 'AprovaAura: autorização de responsável e acompanhamento', title: 'Autorize o uso e o acompanhamento',
        body: ['Alguém informou este e-mail como responsável por uma pessoa menor de idade que quer usar o AprovaAura, um app de estudos para ENEM, vestibulares e concursos.',
          'Pedimos duas autorizações, que você decide separadamente: (1) o uso do app pela conta; (2) o acompanhamento acadêmico, isto é, compartilhar o desempenho de estudo com o professor vinculado.'],
        cta: 'Ver pedido e decidir', ignore: 'Se você não reconhece este pedido, ignore este e-mail: o endereço é apagado quando o pedido vence.',
        manage: 'Pelo mesmo link você pode revogar cada autorização e excluir a conta quando quiser.' },
      done: { subject: 'AprovaAura: decisão registrada', title: 'Sua decisão foi registrada',
        body: ['Registramos a sua decisão sobre a conta da pessoa menor de idade que você acompanha no AprovaAura.'],
        cta: 'Gerenciar autorizações', ignore: 'Se não foi você, abra o link e revogue a autorização.' },
      revoked: { subject: 'AprovaAura: autorização revogada', title: 'Autorização revogada',
        body: ['Confirmamos que uma autorização foi revogada. A mudança já vale para a conta.'],
        cta: 'Gerenciar autorizações', ignore: 'Se não foi você, abra o link e confira o estado das autorizações.' },
      deleted: { subject: 'AprovaAura: conta excluída', title: 'Conta excluída',
        body: ['Confirmamos que a conta da pessoa menor de idade foi excluída a seu pedido, junto com os dados da conta. Não há mais nada a fazer.'],
        ignore: 'Se você não pediu a exclusão, fale com o suporte em lucksrei.com/projects/aura/support/.' },
    },
  },
  en: {
    hi: 'Hello,', legal: ['Privacy', 'Terms of use'],
    foot: 'AprovaAura is a Lucksrei Systems product. Automated email, please do not reply.',
    days: (n) => `This link is valid for ${n} days and can be used only once to authorize.`,
    k: {
      use: { subject: 'AprovaAura: guardian authorization', title: 'Authorize the use of AprovaAura',
        body: ['Someone gave this email address as the parent or guardian of a minor who wants to use AprovaAura, a study app for ENEM, university entrance and civil-service exams.',
          'We ask for your authorization so the account can use the app. Without it, the account has no access to the content.'],
        cta: 'Review request and decide', ignore: 'If you do not recognize this request, ignore this email: the address is deleted when the request expires.',
        manage: 'With the same link you can revoke the authorization and delete the account at any time.' },
      academic: { subject: 'AprovaAura: guardian authorization and follow-up', title: 'Authorize use and academic follow-up',
        body: ['Someone gave this email address as the parent or guardian of a minor who wants to use AprovaAura, a study app for ENEM, university entrance and civil-service exams.',
          'We ask for two authorizations, which you decide separately: (1) use of the app by the account; (2) academic follow-up, meaning sharing study performance with the linked teacher.'],
        cta: 'Review request and decide', ignore: 'If you do not recognize this request, ignore this email: the address is deleted when the request expires.',
        manage: 'With the same link you can revoke each authorization and delete the account at any time.' },
      done: { subject: 'AprovaAura: decision recorded', title: 'Your decision was recorded',
        body: ['We recorded your decision about the account of the minor you supervise on AprovaAura.'],
        cta: 'Manage authorizations', ignore: 'If this was not you, open the link and revoke the authorization.' },
      revoked: { subject: 'AprovaAura: authorization revoked', title: 'Authorization revoked',
        body: ['We confirm that an authorization was revoked. The change already applies to the account.'],
        cta: 'Manage authorizations', ignore: 'If this was not you, open the link and check the state of the authorizations.' },
      deleted: { subject: 'AprovaAura: account deleted', title: 'Account deleted',
        body: ["We confirm that the minor's account was deleted at your request, along with the account data. There is nothing else to do."],
        ignore: 'If you did not ask for the deletion, contact support at lucksrei.com/projects/aura/support/.' },
    },
  },
  es: {
    hi: 'Hola,', legal: ['Privacidad', 'Términos de uso'],
    foot: 'AprovaAura es un producto de Lucksrei Systems. Correo automático, no respondas.',
    days: (n) => `Este enlace es válido por ${n} días y solo puede usarse una vez para autorizar.`,
    k: {
      use: { subject: 'AprovaAura: autorización de responsable', title: 'Autoriza el uso de AprovaAura',
        body: ['Alguien indicó este correo como responsable de una persona menor de edad que quiere usar AprovaAura, una app de estudio para ENEM, exámenes de ingreso y oposiciones.',
          'Pedimos tu autorización para que la cuenta pueda usar la app. Sin ella, la cuenta no accede al contenido.'],
        cta: 'Ver solicitud y decidir', ignore: 'Si no reconoces esta solicitud, ignora este correo: la dirección se borra cuando la solicitud vence.',
        manage: 'Con el mismo enlace puedes revocar la autorización y eliminar la cuenta cuando quieras.' },
      academic: { subject: 'AprovaAura: autorización de responsable y seguimiento', title: 'Autoriza el uso y el seguimiento',
        body: ['Alguien indicó este correo como responsable de una persona menor de edad que quiere usar AprovaAura, una app de estudio para ENEM, exámenes de ingreso y oposiciones.',
          'Pedimos dos autorizaciones, que decides por separado: (1) el uso de la app por la cuenta; (2) el seguimiento académico, es decir, compartir el rendimiento de estudio con el profesor vinculado.'],
        cta: 'Ver solicitud y decidir', ignore: 'Si no reconoces esta solicitud, ignora este correo: la dirección se borra cuando la solicitud vence.',
        manage: 'Con el mismo enlace puedes revocar cada autorización y eliminar la cuenta cuando quieras.' },
      done: { subject: 'AprovaAura: decisión registrada', title: 'Tu decisión fue registrada',
        body: ['Registramos tu decisión sobre la cuenta de la persona menor de edad que acompañas en AprovaAura.'],
        cta: 'Gestionar autorizaciones', ignore: 'Si no fuiste tú, abre el enlace y revoca la autorización.' },
      revoked: { subject: 'AprovaAura: autorización revocada', title: 'Autorización revocada',
        body: ['Confirmamos que una autorización fue revocada. El cambio ya se aplica a la cuenta.'],
        cta: 'Gestionar autorizaciones', ignore: 'Si no fuiste tú, abre el enlace y revisa el estado de las autorizaciones.' },
      deleted: { subject: 'AprovaAura: cuenta eliminada', title: 'Cuenta eliminada',
        body: ['Confirmamos que la cuenta de la persona menor de edad fue eliminada a tu pedido, junto con los datos de la cuenta. No hay nada más que hacer.'],
        ignore: 'Si no pediste la eliminación, contacta al soporte en lucksrei.com/projects/aura/support/.' },
    },
  },
};

const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const SMALL = 'font-size:13px;line-height:20px;color:#6B7090;';
const para = (s: string, st = 'font-size:15px;line-height:24px;color:#3B4163;') => `<p style="margin:0 0 16px;${st}">${esc(s)}</p>`;

/** `link` é obrigatório exceto em 'deleted'. `base` é só para o logo e os links legais. */
export function guardianMail(kind: MailKind, lang: Lang, link = '', days = 7, base = SITE): Mail {
  const t = T[lang]; const c = t.k[kind]; const lg = LEGAL(base);
  const hasLink = !!c.cta && !!link;
  const valid = kind === 'use' || kind === 'academic' ? t.days(days) : '';
  const after = [valid, c.manage ?? '', c.ignore ?? ''].filter(Boolean);
  const text = [[t.hi, ...c.body].join('\n\n'), ...(hasLink ? [`${c.cta}:\n${link}`] : []), after.join('\n\n'),
    `${t.legal[0]}: ${lg.privacy}\n${t.legal[1]}: ${lg.terms}`, t.foot].filter(Boolean).join('\n\n');
  const btn = hasLink
    ? `<p style="margin:24px 0;text-align:center;"><a href="${esc(link)}" style="display:inline-block;padding:15px 30px;background:#7B6CF2;color:#FFFFFF;font-size:15px;font-weight:700;text-decoration:none;border-radius:12px;">${esc(c.cta!)}</a></p>` : '';
  const html = `<!doctype html><html lang="${lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">` +
    // Cores fixas e claras: o cartão tem fundo próprio, então segue legível mesmo se o cliente inverter o tema.
    `<meta name="color-scheme" content="light"><meta name="supported-color-schemes" content="light"><title>${esc(c.subject)}</title></head>` +
    `<body style="margin:0;padding:0;background:#F8FAFE;" bgcolor="#F8FAFE"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="#F8FAFE" style="background:#F8FAFE;">` +
    `<tr><td align="center" style="padding:32px 16px;font-family:Arial,Helvetica,sans-serif;"><table role="presentation" width="440" cellpadding="0" cellspacing="0" border="0" style="width:100%;max-width:440px;">` +
    `<tr><td align="center" style="padding:0 0 18px;"><img src="${esc(base)}/email/aprovaura-mark.png" width="56" alt="" style="display:block;border:0;height:auto;">` +
    `<div style="margin-top:8px;font-size:20px;font-weight:700;color:#7B6CF2;">AprovaAura</div></td></tr>` +
    `<tr><td bgcolor="#FFFFFF" style="background:#FFFFFF;border:1px solid #E2DAF7;border-radius:20px;padding:30px 26px;">` +
    `<p style="margin:0 0 14px;font-size:20px;font-weight:700;color:#141A45;">${esc(c.title)}</p>` +
    [t.hi, ...c.body].map((s) => para(s)).join('') + btn + after.map((s) => para(s, SMALL)).join('') +
    `</td></tr><tr><td align="center" style="padding:18px 8px 0;font-size:12px;line-height:18px;color:#8A8EA8;">` +
    `<a href="${esc(lg.privacy)}" style="color:#6B5CE0;">${esc(t.legal[0])}</a> &middot; <a href="${esc(lg.terms)}" style="color:#6B5CE0;">${esc(t.legal[1])}</a><br>${esc(t.foot)}` +
    `</td></tr></table></td></tr></table></body></html>`;
  return { subject: c.subject, text, html };
}

export const requestMail = (lang: Lang, link: string, days = 7, kind: 'use' | 'academic' = 'use') => guardianMail(kind, lang, link, days);
export const doneMail = (lang: Lang, link: string) => guardianMail('done', lang, link);
export const revokedMail = (lang: Lang, link: string) => guardianMail('revoked', lang, link);
export const deletedMail = (lang: Lang) => guardianMail('deleted', lang);

/** Resend (já usado pelo Auth do projeto). Sem RESEND_API_KEY/GUARDIAN_MAIL_FROM, ou falha do provedor => false
 *  (nunca finge que enviou; o chamador responde 503 genérico, sem vazar detalhe do provedor). */
export async function sendMail(to: string, m: Mail): Promise<boolean> {
  const key = Deno.env.get('RESEND_API_KEY');
  const from = Deno.env.get('GUARDIAN_MAIL_FROM');
  if (!key || !from) return false;
  try {
    const r = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${key}`, 'content-type': 'application/json' },
      body: JSON.stringify({ from, to: [to], subject: m.subject, text: m.text, html: m.html }),
    });
    return r.ok;
  } catch { return false; }
}

/** Código SQLSTATE do RPC -> erro estável para o app. */
export const RPC_ERRORS: Record<string, [string, number]> = {
  P0072: ['not_applicable', 409], P0053: ['not_applicable', 409], P0073: ['invalid_email', 400],
  P0074: ['too_many', 429], P0075: ['invalid', 404], P0076: ['already_used', 409], P0077: ['expired', 410],
  P0078: ['declaration_required', 400], P0079: ['invalid', 400], 23505: ['too_many', 429],
};
export const mapRpcError = (code?: string, msg?: string): [string, number] =>
  code === 'P0073' && /differ/.test(msg ?? '') ? ['same_email', 400] : RPC_ERRORS[code ?? ''] ?? ['server_error', 500];
