"""Gera TODOS os e-mails de autenticação do AprovaAura (PT/EN/ES num único arquivo cada) em supabase/templates/.

Idioma: o app grava user_metadata.lang ('pt'|'en'|'es'); o GoTrue expõe {{ .Data.lang }} em todos os templates e
assuntos. Sem lang (contas antigas, login social) cai em português. O Supabase NÃO traduz sozinho.
Validade: vem de mailer_otp_exp (hoje 3600 s = 1 hora) e vale para código/link de confirmação, recuperação,
reautenticação, troca de e-mail, magic link e convite. Se mudar a configuração, mude VALID abaixo.
Segurança: o código NUNCA vai no assunto.
Uso: python supabase/templates/build_templates.py   (gera os .html e subjects.json)
     python supabase/templates/apply_templates.py   (envia ao Supabase de produção; ver o script)
"""
import json
import os

LANGS = ('pt', 'en', 'es')
VALID = {'pt': 'O código vale por 1 hora.', 'en': 'The code is valid for 1 hour.', 'es': 'El código es válido por 1 hora.'}
VALID_LINK = {'pt': 'O link vale por 1 hora e só pode ser usado uma vez.',
              'en': 'The link is valid for 1 hour and can be used once.',
              'es': 'El enlace es válido por 1 hora y se usa una sola vez.'}
FOOT = {'pt': 'AprovaAura é um produto Lucksrei Systems. Este é um e-mail automático, não responda.',
        'en': 'AprovaAura is a Lucksrei Systems product. This is an automated email, please do not reply.',
        'es': 'AprovaAura es un producto de Lucksrei Systems. Este es un correo automático, no respondas.'}
WARN_SEC = {  # notificações: orientação se a pessoa não fez a alteração
    'pt': 'Se não foi você, proteja sua conta agora: use "Esqueci minha senha" para criar uma nova senha e fale com o suporte do AprovaAura.',
    'en': "If this wasn't you, secure your account now: use \"Forgot password\" to create a new password and contact AprovaAura support.",
    'es': 'Si no fuiste tú, protege tu cuenta ahora: usa "Olvidé mi contraseña" para crear una nueva contraseña y contacta al soporte de AprovaAura.'}

# kind -> {lang: dict(subj, title, intro, ignore, [cta])}; 'mode' diz se tem código, botão ou nenhum.
T = {
 'signup': dict(mode='code', file='signup_code.html', cfg='confirmation', t={
  'pt': dict(subj='AprovaAura: seu código de confirmação', title='Confirme seu e-mail',
    intro='Use o código abaixo no aplicativo para confirmar sua conta e começar a estudar.',
    ignore='Se você não criou uma conta no AprovaAura, pode ignorar este e-mail com segurança.'),
  'en': dict(subj='AprovaAura: your confirmation code', title='Confirm your email',
    intro='Enter the code below in the app to confirm your account and start studying.',
    ignore="If you didn't create an AprovaAura account, you can safely ignore this email."),
  'es': dict(subj='AprovaAura: tu código de confirmación', title='Confirma tu correo',
    intro='Ingresa el código de abajo en la app para confirmar tu cuenta y empezar a estudiar.',
    ignore='Si no creaste una cuenta en AprovaAura, puedes ignorar este correo con tranquilidad.')}),
 'recovery': dict(mode='code', file='recovery_code.html', cfg='recovery', t={
  'pt': dict(subj='AprovaAura: seu código de recuperação de senha', title='Recupere sua senha',
    intro='Use o código abaixo no aplicativo para criar uma nova senha.',
    ignore='Se você não pediu a recuperação, ignore este e-mail: sua senha continua a mesma.'),
  'en': dict(subj='AprovaAura: your password recovery code', title='Reset your password',
    intro='Enter the code below in the app to create a new password.',
    ignore="If you didn't request this, ignore this email: your password stays the same."),
  'es': dict(subj='AprovaAura: tu código de recuperación de contraseña', title='Recupera tu contraseña',
    intro='Ingresa el código de abajo en la app para crear una nueva contraseña.',
    ignore='Si no lo pediste, ignora este correo: tu contraseña sigue igual.')}),
 'reauthentication': dict(mode='code', file='reauthentication.html', cfg='reauthentication', t={
  'pt': dict(subj='AprovaAura: confirme que é você', title='Confirme que é você',
    intro='Use o código abaixo no aplicativo para criar ou alterar a senha da sua conta.',
    ignore='Se você não pediu isso, ignore este e-mail e não compartilhe o código com ninguém. Sua conta continua protegida.'),
  'en': dict(subj='AprovaAura: confirm it is you', title='Confirm it is you',
    intro='Enter the code below in the app to create or change your account password.',
    ignore="If you didn't request this, ignore this email and don't share the code with anyone. Your account stays protected."),
  'es': dict(subj='AprovaAura: confirma que eres tú', title='Confirma que eres tú',
    intro='Ingresa el código de abajo en la app para crear o cambiar la contraseña de tu cuenta.',
    ignore='Si no lo pediste, ignora este correo y no compartas el código con nadie. Tu cuenta sigue protegida.')}),
 'magic_link': dict(mode='both', file='magic_link.html', cfg='magic_link', t={
  'pt': dict(subj='AprovaAura: seu link de acesso', title='Entre no AprovaAura', cta='Entrar',
    intro='Toque no botão para entrar na sua conta. Se preferir, use o código abaixo no aplicativo.',
    ignore='Se você não pediu para entrar, ignore este e-mail: ninguém acessa sua conta sem o link ou o código.'),
  'en': dict(subj='AprovaAura: your sign-in link', title='Sign in to AprovaAura', cta='Sign in',
    intro='Tap the button to sign in to your account. Or use the code below in the app.',
    ignore="If you didn't ask to sign in, ignore this email: nobody can access your account without the link or code."),
  'es': dict(subj='AprovaAura: tu enlace de acceso', title='Entra a AprovaAura', cta='Entrar',
    intro='Toca el botón para entrar a tu cuenta. O usa el código de abajo en la app.',
    ignore='Si no pediste entrar, ignora este correo: nadie accede a tu cuenta sin el enlace o el código.')}),
 'invite': dict(mode='button', file='invite.html', cfg='invite', t={
  'pt': dict(subj='AprovaAura: você recebeu um convite', title='Você foi convidado', cta='Aceitar convite',
    intro='Você foi convidado para criar uma conta no AprovaAura. Toque no botão abaixo para aceitar.',
    ignore='Se você não esperava este convite, pode ignorar este e-mail.'),
  'en': dict(subj='AprovaAura: you have been invited', title="You've been invited", cta='Accept invitation',
    intro='You have been invited to create an AprovaAura account. Tap the button below to accept.',
    ignore="If you weren't expecting this invitation, you can ignore this email."),
  'es': dict(subj='AprovaAura: recibiste una invitación', title='Fuiste invitado', cta='Aceptar invitación',
    intro='Te invitaron a crear una cuenta en AprovaAura. Toca el botón de abajo para aceptar.',
    ignore='Si no esperabas esta invitación, puedes ignorar este correo.')}),
 'email_change': dict(mode='button', file='email_change.html', cfg='email_change', t={
  'pt': dict(subj='AprovaAura: confirme seu novo e-mail', title='Confirme seu novo e-mail', cta='Confirmar novo e-mail',
    intro='Toque no botão para confirmar {{ .NewEmail }} como o novo e-mail da sua conta.',
    ignore='Se você não pediu esta alteração, ignore este e-mail e, por segurança, altere sua senha.'),
  'en': dict(subj='AprovaAura: confirm your new email', title='Confirm your new email', cta='Confirm new email',
    intro='Tap the button to confirm {{ .NewEmail }} as your account\'s new email.',
    ignore="If you didn't request this change, ignore this email and, to be safe, change your password."),
  'es': dict(subj='AprovaAura: confirma tu nuevo correo', title='Confirma tu nuevo correo', cta='Confirmar nuevo correo',
    intro='Toca el botón para confirmar {{ .NewEmail }} como el nuevo correo de tu cuenta.',
    ignore='Si no pediste este cambio, ignora este correo y, por seguridad, cambia tu contraseña.')}),
}
NOTIF = {  # notificações de segurança (sem ação; só informam e orientam)
 'password_changed_notification': ('notif_password_changed.html',
  {'pt': ('Sua senha foi alterada', 'A senha da sua conta AprovaAura foi alterada há pouco.'),
   'en': ('Your password was changed', 'The password for your AprovaAura account was changed a moment ago.'),
   'es': ('Tu contraseña fue cambiada', 'La contraseña de tu cuenta de AprovaAura fue cambiada hace un momento.')}),
 'email_changed_notification': ('notif_email_changed.html',
  {'pt': ('Seu e-mail foi alterado', 'O e-mail da sua conta mudou de {{ .OldEmail }} para {{ .Email }}.'),
   'en': ('Your email was changed', 'Your account email changed from {{ .OldEmail }} to {{ .Email }}.'),
   'es': ('Tu correo fue cambiado', 'El correo de tu cuenta cambió de {{ .OldEmail }} a {{ .Email }}.')}),
 'identity_linked_notification': ('notif_identity_linked.html',
  {'pt': ('Novo método de entrada', 'Sua conta {{ .Provider }} foi vinculada como novo método de entrada para {{ .Email }}.'),
   'en': ('New sign-in method', 'Your {{ .Provider }} account was linked as a new sign-in method for {{ .Email }}.'),
   'es': ('Nuevo método de acceso', 'Tu cuenta de {{ .Provider }} se vinculó como nuevo método de acceso para {{ .Email }}.')}),
 'identity_unlinked_notification': ('notif_identity_unlinked.html',
  {'pt': ('Método de entrada removido', 'Sua conta {{ .Provider }} foi removida como método de entrada para {{ .Email }}.'),
   'en': ('Sign-in method removed', 'Your {{ .Provider }} account was removed as a sign-in method for {{ .Email }}.'),
   'es': ('Método de acceso eliminado', 'Tu cuenta de {{ .Provider }} se eliminó como método de acceso para {{ .Email }}.')}),
 'mfa_factor_enrolled_notification': ('notif_mfa_enrolled.html',
  {'pt': ('Verificação em duas etapas adicionada', 'O método de verificação {{ .FactorType }} foi adicionado à sua conta.'),
   'en': ('Verification method added', 'The verification method {{ .FactorType }} was added to your account.'),
   'es': ('Método de verificación agregado', 'El método de verificación {{ .FactorType }} se agregó a tu cuenta.')}),
 'mfa_factor_unenrolled_notification': ('notif_mfa_unenrolled.html',
  {'pt': ('Verificação em duas etapas removida', 'O método de verificação {{ .FactorType }} foi removido da sua conta.'),
   'en': ('Verification method removed', 'The verification method {{ .FactorType }} was removed from your account.'),
   'es': ('Método de verificación eliminado', 'El método de verificación {{ .FactorType }} se eliminó de tu cuenta.')}),
 'phone_changed_notification': ('notif_phone_changed.html',
  {'pt': ('Seu telefone foi alterado', 'O telefone da sua conta mudou de {{ .OldPhone }} para {{ .Phone }}.'),
   'en': ('Your phone number was changed', 'Your account phone changed from {{ .OldPhone }} to {{ .Phone }}.'),
   'es': ('Tu teléfono fue cambiado', 'El teléfono de tu cuenta cambió de {{ .OldPhone }} a {{ .Phone }}.')}),
}
PARTNER = {  # professor cadastrado pelo administrador: define a senha pelo link (fluxo de recuperação com invite=true)
  'pt': dict(title='Bem-vindo ao Portal do Professor', cta='Criar minha senha', intro='Você foi cadastrado como professor parceiro do AprovaAura. Toque no botão abaixo para criar sua senha: você já entra no portal em seguida.',
    ignore='Se você não esperava este convite, pode ignorar este e-mail. Se o link expirar, peça um novo convite ao administrador.'),
  'en': dict(title='Welcome to the Teacher Portal', cta='Create my password', intro='You have been registered as an AprovaAura partner teacher. Tap the button below to create your password: you will be signed in to the portal right after.',
    ignore="If you weren't expecting this invitation, you can ignore this email. If the link expires, ask the administrator for a new invitation."),
  'es': dict(title='Bienvenido al Portal del Profesor', cta='Crear mi contraseña', intro='Te registraron como profesor asociado de AprovaAura. Toca el botón de abajo para crear tu contraseña: entrarás al portal enseguida.',
    ignore='Si no esperabas esta invitación, puedes ignorar este correo. Si el enlace vence, pide una nueva invitación al administrador.'),
}

CODE = ('<div style="margin:22px 0;padding:18px 0;background:#F6F8FC;border:1px solid #DCDEEA;border-radius:14px;font-size:36px;'
        "line-height:42px;font-weight:700;letter-spacing:10px;text-align:center;color:#141A45;font-family:'Courier New',Courier,monospace;\">"
        '{{ .Token }}</div>')
BTN = ('<p style="margin:26px 0 28px;text-align:center;"><a href="{href}" style="display:inline-block;padding:15px 34px;background:#7B6CF2;'
       'color:#FFFFFF;font-size:15px;font-weight:700;text-decoration:none;border-radius:12px;">{cta}</a></p>')
P_TITLE = '<p style="margin:0 0 14px;font-size:20px;font-weight:700;color:#141A45;">{}</p>'
P_BODY = '<p style="margin:0 0 20px;font-size:15px;line-height:24px;color:#3B4163;">{}</p>'
P_SMALL = '<p style="margin:0 0 12px;font-size:13px;line-height:20px;color:#6B7090;">{}</p>'
P_LAST = '<p style="margin:0;font-size:13px;line-height:19px;color:#6B7090;">{}</p>'


def lang_switch(parts):
    return ('{{ if eq .Data.lang "en" }}' + parts['en'] + '{{ else if eq .Data.lang "es" }}' + parts['es']
            + '{{ else }}' + parts['pt'] + '{{ end }}')


def body(kind, lang):
    d = T[kind]['t'][lang]
    mode = T[kind]['mode']
    out = P_TITLE.format(d['title']) + '\n' + P_BODY.format(d['intro']) + '\n'
    if mode in ('button', 'both'):
        out += BTN.format(href='{{ .ConfirmationURL }}', cta=d['cta']) + '\n'
    if mode in ('code', 'both'):
        out += CODE + '\n'
    out += P_SMALL.format(VALID[lang] if mode == 'code' else VALID_LINK[lang]) + '\n' + P_LAST.format(d['ignore'])
    return out


def partner_body(lang):
    pd = PARTNER[lang]
    link = BTN.format(href='{{ .SiteURL }}/convite?th={{ .TokenHash }}', cta=pd['cta'])
    return (P_TITLE.format(pd['title']) + '\n' + P_BODY.format(pd['intro']) + '\n' + link + '\n'
            + P_SMALL.format(VALID_LINK[lang]) + '\n' + P_LAST.format(pd['ignore']))


def notif_body(kind, lang):
    title, text = NOTIF[kind][1][lang]
    return (P_TITLE.format(title) + '\n' + P_BODY.format(text) + '\n'
            + '<p style="margin:0;font-size:13px;line-height:20px;color:#6B7090;">' + WARN_SEC[lang] + '</p>')


def page(inner):
    foot = lang_switch(FOOT)
    return f'''<div style="margin:0;padding:32px 16px;background:#F8FAFE;font-family:Arial,Helvetica,sans-serif;">
  <div style="max-width:440px;margin:0 auto;">
    <div style="text-align:center;padding:0 0 18px;">
      <img src="{{{{ .SiteURL }}}}/email/aprovaura-mark.png" width="56" alt="AprovaAura" style="display:inline-block;border:0;height:auto;font-size:20px;font-weight:700;color:#7B6CF2;">
      <div style="margin-top:8px;font-size:20px;font-weight:700;color:#7B6CF2;letter-spacing:.3px;">AprovaAura</div>
    </div>
    <div style="background:#FFFFFF;border:1px solid #E2DAF7;border-radius:20px;padding:30px 26px;">
{inner}
    </div>
    <p style="margin:18px 8px 0;text-align:center;font-size:12px;line-height:18px;color:#8A8EA8;">{foot}</p>
  </div>
</div>
'''


here = os.path.dirname(os.path.abspath(__file__))
subjects = {}
files = {}  # chave do Management API -> arquivo

for kind, spec in T.items():
    inner = lang_switch({lg: body(kind, lg) for lg in LANGS})
    if kind == 'recovery':  # convite de professor reaproveita a recuperação (invite=true no metadata)
        inner = ('{{ if .Data.invite }}' + lang_switch({lg: partner_body(lg) for lg in LANGS}) + '{{ else }}' + inner + '{{ end }}')
    open(os.path.join(here, spec['file']), 'w', encoding='utf-8', newline='\n').write(page(inner))
    subjects[spec['cfg']] = lang_switch({lg: spec['t'][lg]['subj'] for lg in LANGS})
    files[spec['cfg']] = spec['file']
for cfg, (fname, texts) in NOTIF.items():
    inner = lang_switch({lg: notif_body(cfg, lg) for lg in LANGS})
    open(os.path.join(here, fname), 'w', encoding='utf-8', newline='\n').write(page(inner))
    subjects[cfg] = lang_switch({lg: 'AprovaAura: ' + texts[lg][0].lower() if False else 'AprovaAura: ' + texts[lg][0] for lg in LANGS})
    files[cfg] = fname

json.dump({'subjects': subjects, 'files': files}, open(os.path.join(here, 'subjects.json'), 'w', encoding='utf-8', newline='\n'),
          ensure_ascii=False, indent=1)
print('ok', len(files), 'templates')
