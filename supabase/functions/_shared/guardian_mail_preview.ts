// Gera as prévias HTML (5 tipos x 3 idiomas) para screenshots. Uso:
//   deno run --allow-write=../../docs/release/email_previews _shared/guardian_mail_preview.ts   (a partir de supabase/functions)
import { guardianMail, type Lang, type MailKind } from './guardian_mail.ts';

const out = new URL('../../../docs/release/email_previews/', import.meta.url);
await Deno.mkdir(out, { recursive: true });
const link = 'https://aprovaura.lucksrei.com/responsavel?lang=pt#t=' + '0'.repeat(64); // token de exemplo, inválido
for (const k of ['use', 'academic', 'done', 'revoked', 'deleted'] as MailKind[]) {
  for (const l of ['pt', 'en', 'es'] as Lang[]) {
    await Deno.writeTextFile(new URL(`${k}_${l}.html`, out), guardianMail(k, l, k === 'deleted' ? '' : link).html);
  }
}
