// E-mails do responsável (cadastro assistido de menores). Sem dependência externa: só texto e o link.
export type Lang = 'pt' | 'en' | 'es';
export const normLang = (l: unknown): Lang => (l === 'en' || l === 'es' ? l : 'pt');

/** O token vai no FRAGMENTO (#t=): não entra em log de servidor nem em Referer. */
export function guardianLink(base: string, token: string, lang: Lang): string {
  return `${base.replace(/\/+$/, '')}/responsavel?lang=${lang}#t=${token}`;
}

const T = {
  pt: {
    reqSubject: 'Autorização de responsável — Aprovaura',
    req: (link: string, days: number) =>
      `Alguém informou este e-mail como responsável por uma pessoa menor de idade que quer usar o Aprovaura (app de estudos para ENEM, vestibulares e concursos).\n\n` +
      `Para autorizar, recusar ou saber mais, abra o link (vale por ${days} dias; só pode ser usado uma vez para autorizar):\n${link}\n\n` +
      `Sem a sua autorização a conta fica sem acesso ao conteúdo. Se você não reconhece este pedido, ignore este e-mail: o endereço será apagado quando o pedido vencer.\n` +
      `Pelo mesmo link você pode revogar a autorização e excluir a conta a qualquer momento.`,
    doneSubject: 'Autorização registrada — Aprovaura',
    done: (link: string) =>
      `Registramos a sua decisão. Você pode alterar cada autorização (usar o app; compartilhar desempenho com o professor) ou excluir a conta pelo mesmo link:\n${link}\n\nSe não foi você, abra o link e revogue.`,
  },
  en: {
    reqSubject: 'Parent or guardian authorization — Aprovaura',
    req: (link: string, days: number) =>
      `Someone gave this e-mail address as the parent or guardian of a minor who wants to use Aprovaura (a study app for ENEM, university entrance and civil-service exams).\n\n` +
      `To authorize, decline or learn more, open the link (valid for ${days} days; it can be used only once to authorize):\n${link}\n\n` +
      `Without your authorization the account has no access to the content. If you do not recognize this request, ignore this e-mail: the address is deleted when the request expires.\n` +
      `With the same link you can revoke the authorization and delete the account at any time.`,
    doneSubject: 'Authorization recorded — Aprovaura',
    done: (link: string) =>
      `Your decision was recorded. You can change each authorization (use the app; share performance with the teacher) or delete the account with the same link:\n${link}\n\nIf this was not you, open the link and revoke.`,
  },
  es: {
    reqSubject: 'Autorización de padre, madre o tutor — Aprovaura',
    req: (link: string, days: number) =>
      `Alguien indicó este correo como responsable de una persona menor de edad que quiere usar Aprovaura (app de estudio para ENEM, exámenes de ingreso y oposiciones).\n\n` +
      `Para autorizar, rechazar o saber más, abre el enlace (válido por ${days} días; solo puede usarse una vez para autorizar):\n${link}\n\n` +
      `Sin tu autorización la cuenta no accede al contenido. Si no reconoces esta solicitud, ignora este correo: la dirección se borra cuando la solicitud vence.\n` +
      `Con el mismo enlace puedes revocar la autorización y eliminar la cuenta en cualquier momento.`,
    doneSubject: 'Autorización registrada — Aprovaura',
    done: (link: string) =>
      `Registramos tu decisión. Puedes cambiar cada autorización (usar la app; compartir el rendimiento con el profesor) o eliminar la cuenta con el mismo enlace:\n${link}\n\nSi no fuiste tú, abre el enlace y revoca.`,
  },
} as const;

export const requestMail = (lang: Lang, link: string, days = 7) => ({ subject: T[lang].reqSubject, text: T[lang].req(link, days) });
export const doneMail = (lang: Lang, link: string) => ({ subject: T[lang].doneSubject, text: T[lang].done(link) });

/** Resend (já usado pelo Auth do projeto). Sem RESEND_API_KEY/GUARDIAN_MAIL_FROM => false (nunca finge que enviou). */
export async function sendMail(to: string, m: { subject: string; text: string }): Promise<boolean> {
  const key = Deno.env.get('RESEND_API_KEY');
  const from = Deno.env.get('GUARDIAN_MAIL_FROM');
  if (!key || !from) return false;
  try {
    const r = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${key}`, 'content-type': 'application/json' },
      body: JSON.stringify({ from, to: [to], subject: m.subject, text: m.text }),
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
