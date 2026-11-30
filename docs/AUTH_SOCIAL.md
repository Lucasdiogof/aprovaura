# Login Google e Apple — implementação, configuração externa e homologação

Estado: **implementado localmente, NÃO homologado com provedores reais em nenhuma plataforma.**
Nada foi publicado, nenhuma migration foi aplicada e nenhuma configuração externa foi alterada.

## O que foi implementado (código local)

| Plataforma | Google | Apple |
|---|---|---|
| Android | nativo (`google_sign_in` 7.2.0 + `signInWithIdToken`), se `GOOGLE_WEB_CLIENT_ID` estiver no `env.json`; senão OAuth no navegador (PKCE) | OAuth no navegador (PKCE), deep link `com.lucasdiogof.aprovaura://login-callback` |
| iOS | OAuth no navegador (PKCE) | nativo (`sign_in_with_apple` 8.2.0, nonce SHA-256 por tentativa + `signInWithIdToken`) |
| Web | OAuth (PKCE), volta para `https://<origem>/` | OAuth (PKCE) |

- Botões "Continuar com Google/Apple" em Entrar e Criar conta (marca oficial, tema claro/escuro, pt/en/es). Entrar por e-mail/senha, cadastro e recuperação de senha **não mudaram**.
- Cancelar nunca trava: cancelamento nativo → tela liberada; navegador fechado → destrava ao voltar ao app (3 s de folga para o retorno do deep link) e há timeout de 2 min.
- Conta **existente** (mesmo e-mail verificado): o Supabase vincula a identidade ao MESMO `user.id` (histórico, assinatura, professor, admin ficam intactos). Nada de fusão manual.
- Conta **nova** social: passa pelos mesmos portões do app — aceite legal (`AccessGate.legalRequired`, `/aceite-legal`), onboarding (nome/username, marcado por `prepareSocialAccount`), indicação (`referral_code` salvo no metadata e aplicado por `get_my_access`), trial só pelo servidor.
- "Minha conta > Contas conectadas": `linkIdentity` para a conta já logada — caminho para e-mails diferentes, inclusive "Ocultar meu e-mail" da Apple.
- Portal de parceiros: mesma sessão; a rota `next` (portal) é guardada e restaurada no retorno web. Login social **não concede privilégio**: papéis (admin/professor) são por `user.id` em tabelas próprias.
- Exclusão de conta (exigência Apple 5.1.1(v)) já existe (`delete-account`).

## Achados de segurança (leitura da configuração de produção, só leitura)

1. **`mailer_autoconfirm = true`** em produção. Qualquer pessoa cria conta por e-mail/senha para um endereço alheio e ela nasce "confirmada". Com a vinculação automática por e-mail do Supabase, quem entrar depois com Google/Apple nesse endereço seria colado à conta do invasor (pré-sequestro). **Mitigação criada** (migration abaixo): vincular Google/Apple a conta que já tem identidade de e-mail só passa se houver prova real (`email_verifications`). Recomendação forte: ligar a confirmação de e-mail do Supabase quando o envio de códigos estiver estável.
2. Google e Apple estão **desabilitados** no Supabase; sem client IDs; *manual linking* desabilitado; `uri_allow_list` só tem `https://aprovaura.lucksrei.com/`.

## Migration (local, NÃO aplicada)

`supabase/migrations/20261211000100_social_login.sql` (rollback em `supabase/rollbacks/`):
- aceita `google`/`apple`/`apple_relay` em `email_verifications.method`;
- gatilho em `auth.users` (INSERT) que registra a prova de e-mail do provedor (o gatilho atual só dispara em UPDATE) e tenta o trial;
- `maybe_grant_trial` aceita prova `otp`/`google`/`apple` — **não** `apple_relay`. Conta existente nunca ganha novo trial (usuário anterior ao lançamento e `trial_grants` por impressão do e-mail);
- guarda `guard_social_identity_link` (pré-sequestro, acima).

**Decisão sua pendente:** "Ocultar meu e-mail" (relay) tem prova de e-mail mas **sem trial automático** (cada Apple ID geraria um endereço novo = teste ilimitado). Se quiser trial também para relay, é trocar uma linha da função.

Checagem só-leitura sugerida antes de aplicar (rode no SQL Editor; eu não consulto produção):
```sql
select (select count(*) from auth.users) users,
       (select count(*) from email_verifications) com_prova,
       (select count(*) from auth.users u where exists (select 1 from auth.identities i where i.user_id=u.id and i.provider='email')) com_email;
```
Contas sem prova **não** conseguirão vincular Google/Apple (por design); entram por e-mail/senha, confirmam o e-mail e só então conectam.

## O que você precisa configurar (nada foi alterado por mim)

### 1. Google Cloud Console — https://console.cloud.google.com/apis/credentials
Reutilize o projeto Google que já guarda o Play/Firebase do AprovaAura, se existir; senão um único projeto.
1. **Tela de consentimento OAuth** (Google Auth Platform > Branding/Audience): nome "AprovaAura", e-mail de suporte, domínio `lucksrei.com`, links de privacidade/termos; escopos `openid`, `email`, `profile`. Publicar em "Produção".
2. **Credenciais > Criar ID do cliente OAuth > Aplicativo da Web**: *URIs de redirecionamento autorizados* = `https://<ref-do-projeto>.supabase.co/auth/v1/callback`. Guarde Client ID e Client Secret.
3. **ID do cliente OAuth > Android**: pacote `com.lucasdiogof.aprovaura` + SHA-1 da chave de upload **e** da chave de assinatura do Google Play (Play Console > Integridade do app). Um cliente por SHA-1 se necessário.
4. (iOS nativo só se um dia migrarmos o Google no iOS: cliente iOS com o bundle `com.lucasdiogof.aprovaura`.)

### 2. Apple Developer — https://developer.apple.com/account/resources
1. **Identifiers > App ID** `com.lucasdiogof.aprovaura` > marcar **Sign in with Apple**.
2. **Identifiers > Services IDs > +**: ex. `com.lucasdiogof.aprovaura.signin`; marcar Sign in with Apple > Configure: *Domains* `<ref>.supabase.co`; *Return URLs* `https://<ref>.supabase.co/auth/v1/callback`.
3. **Keys > +**: Sign in with Apple, App ID acima. Baixe o `.p8` (uma única vez); anote **Key ID** e **Team ID**. **Não** coloque o `.p8` no Git.
4. O *client secret* da Apple é um JWT gerado do `.p8` e **expira em até 6 meses** — agende renovação (o painel do Supabase tem o passo a passo).

### 3. Supabase (Authentication) — Dashboard do projeto
- **Sign In / Providers > Google**: Enable; *Client IDs* = Client ID **Web** (e o do Android, separado por vírgula); *Client Secret* = o do cliente Web. Deixe **"Skip nonce check" DESLIGADO** (o Google nativo no Android funciona sem ele; no iOS usamos OAuth).
- **Sign In / Providers > Apple**: Enable; *Client IDs* = `com.lucasdiogof.aprovaura,com.lucasdiogof.aprovaura.signin` (bundle para o nativo iOS + Services ID para Android/Web); *Secret Key* = JWT gerado do `.p8`.
- **Sign In / Providers (ou Auth Settings) > "Allow manual linking"**: ligar (necessário para "Conectar" em Minha conta).
- **URL Configuration > Redirect URLs**: adicionar `com.lucasdiogof.aprovaura://login-callback` e `https://aprovaura.lucksrei.com/` (já existe) + a origem de QA/Staging, se houver. *Site URL* continua `https://aprovaura.lucksrei.com`.
- Aplicar a migration `20261211000100_social_login.sql` (com sua autorização).

### 4. App
- `env.json` local/CI: acrescentar `"GOOGLE_WEB_CLIENT_ID": "<client id Web>"` (não é segredo, mas fica fora do Git como o resto). Sem ele o Google no Android usa o navegador.
- **Android**: nada além do manifest (feito). O SHA-1 acima é o requisito.
- **iOS**: o arquivo `Runner.entitlements` (Sign in with Apple) já está no projeto; abra o Xcode > Runner > Signing & Capabilities e confira "Sign in with Apple" com o provisioning profile atualizado (a capacidade precisa estar no App ID, passo 2.1). Rodar `pod install`.
- **Web**: sem passos extras; o domínio de produção precisa estar nas *Redirect URLs*.

## Pendências conhecidas

- **Revogação do token Apple ao excluir a conta** (diretriz 5.1.1(v)): exigiria guardar o `authorizationCode`/refresh token no fluxo nativo e chamá-lo na Edge Function `delete-account`. Não implementado; depende do `.p8` (passo 2.3).
- **"Ocultar meu e-mail" em quem já tem conta**: entra como conta nova se não vincular antes. Quem já usa o app deve conectar a Apple em Minha conta primeiro (ou: lançar o login Apple só depois de avisar a base).
- Pré-preenchimento de nome vindo do provedor está no `user_metadata` (`full_name`); a tela de onboarding atual não o lê (campo em branco). Melhoria opcional.

## Matriz de validação

Legenda: **S** = testado de forma simulada (mocks/unit/widget); **R** = real com o provedor (pendente, depende das configurações acima).

| Caso | Simulado | Real |
|---|---|---|
| Login e-mail/senha existente | S (suíte de auth, 104 testes) | R (regressão manual) |
| Novo cadastro Google | S (cubit: nativo, navegador, retorno) | R Android / iOS / Web pendente |
| Novo cadastro Apple | S (cubit + nonce SHA-256) | R iOS / Android / Web pendente |
| Usuário existente (vínculo) | — (comportamento do Supabase + guarda SQL) | R pendente |
| Cancelamento | S (cancelar, timeout, voltar sem sessão, toque duplo) | R pendente |
| Logout / persistência de sessão | já cobertos pela suíte existente (não mudaram) | R pendente |
| Recuperação de senha | não alterada | R regressão |
| Indicação de professor / Premium / progresso / admin | não alterados; trial/prova por migration (não aplicada) | R pendente |
| Layout (360/430, teclado, claro/escuro) | S (`auth_screens_layout_test`, imagem de revisão) | R pendente |

**Não declaro o login funcional em nenhuma plataforma até os testes reais (R) serem feitos.**
