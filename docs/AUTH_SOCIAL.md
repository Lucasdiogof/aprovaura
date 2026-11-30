# Login Google e Apple — implementação, segurança, configuração externa e homologação

Estado (30/11/2026): **código completo e testado localmente (simulado). NÃO homologado com provedores reais.**
Nada foi publicado; **nenhuma migration foi aplicada em produção ou QA**; nenhuma configuração externa foi alterada.
As migrations só rodaram em Postgres local descartável (Docker, `supabase/tests/local`).

## 1. O que existe

| Plataforma | Google | Apple |
|---|---|---|
| Android | nativo (`google_sign_in` 7.2 + `signInWithIdToken`) se `GOOGLE_WEB_CLIENT_ID` estiver no `env.json`; senão OAuth/PKCE | OAuth/PKCE (Services ID), deep link `com.lucasdiogof.aprovaura://login-callback` |
| iOS | OAuth/PKCE | nativo (`sign_in_with_apple` 8.2, nonce SHA-256 por tentativa + `signInWithIdToken`) |
| Web | OAuth/PKCE → volta a `https://<origem>/` | OAuth/PKCE |

- Botões em Entrar e Criar conta (marca oficial, claro/escuro, pt/en/es). E-mail/senha, cadastro e recuperação **não mudaram**.
- Cancelar nunca trava (cancelamento nativo, navegador fechado → destrava ao voltar, timeout 2 min).
- Conta existente: vínculo ao MESMO `user.id` (Premium, progresso, indicação de professor, admin intactos).
- Conta nova social: mesmos portões (aceite legal, onboarding, indicação, trial só no servidor). O onboarding tem um passo **nome + usuário** pré-preenchido com o nome do provedor (editável; a Apple só entrega o nome na 1ª autorização, por isso é guardado na hora).
- Minha conta > Contas conectadas: `linkIdentity` para conectar Google/Apple a conta existente (e-mails diferentes, "Ocultar meu e-mail").
- Portal de parceiros: mesma sessão; rota `next` restaurada no retorno web. Login social não concede papéis (admin/professor são por `user.id` em tabelas próprias).

## 2. Segurança — decisões e como foram testadas

- **Autorização nunca vem de `user_metadata`** (editável pelo usuário). A prova de e-mail vem de `auth.identities.identity_data.email_verified` (escrito pelo GoTrue após validar o token do provedor) ou de `email_verifications` (OTP real / atestado do dono).
- **`email_confirmed_at` não é prova de posse** enquanto o autoconfirm esteve ligado em produção. A guarda `guard_social_identity_link` (trigger BEFORE INSERT em `auth.identities`) recusa vincular Google/Apple a conta que já tem identidade de e-mail **sem** prova real → impede o pré-sequestro (invasor cria conta com e-mail alheio; a dona entra depois com Google e herdaria a conta do invasor).
- **Prova só da conta certa**: vincular um provedor com e-mail diferente não prova o e-mail da conta.
- **Trial por identidade estável** (decisão 1): "Ocultar meu e-mail" (`privaterelay.appleid.com`, `private.icloud.com`) **recebe prova e trial de 3 dias**. Anti-reuso: hash SHA-256 salgado do identificador estável do provedor (`sub`) em `trial_identity_grants` — sem user_id e sem e-mail, sem FK (sobrevive à exclusão), cobre vincular provedores e excluir/recriar conta. Vincular a conta existente nunca concede trial. Retenção: `purge_trial_identity_grants(interval)` — padrão 24 meses; **agendar** (pg_cron ou rotina sua) e **citar na política de privacidade** (identificador de provedor em forma de hash, finalidade antifraude, prazo). Passado o prazo a pessoa volta a poder ganhar o teste (trade-off de privacidade escolhido).
- **Revogação do token Apple na exclusão** (decisão 3): ver §4.
- Nenhum segredo no app ou no Git. Client secrets ficam no painel do Supabase; chaves Apple/cifra ficam em *Secrets* das Edge Functions.

Testes locais (`python supabase/tests/local/run_migrations.py --test`, Postgres 17 em Docker, auth stub): **41 asserções passando**, com mutação conferida. Cobrem: conta existente com e-mail confirmado de verdade; conta confirmada só por autoconfirm; tentativa indevida de vínculo (recusada); novo Google; novo Apple; Apple e-mail oculto (prova+trial); vínculo com e-mails diferentes; `user.id` preservado; Premium/progresso/indicação preservados; trial duplicado (recriar conta, trocar provedor, vincular) bloqueado.
Limite: o stub de `auth` imita o GoTrue; o comportamento real do GoTrue (qual `identity_data` ele grava, ordem dos triggers) só se confirma em **homologação real** (§7).

## 3. Migrations (ambas LOCAIS, não aplicadas fora do Docker)

| Arquivo | Rollback | Conteúdo |
|---|---|---|
| `20261211000100_social_login.sql` | `supabase/rollbacks/20261211000100_social_login.down.sql` | métodos de prova `google/apple`; `trial_identity_grants`; `maybe_grant_trial` por identidade; guarda de vínculo; trigger de prova do provedor |
| `20261211000200_apple_signin_tokens.sql` | `…000200_apple_signin_tokens.down.sql` | tabela travada com o refresh token Apple **cifrado** (cascade com a conta) |

Checagem só-leitura antes de aplicar (SQL Editor; eu não consulto produção):
```sql
select (select count(*) from auth.users) users,
       (select count(*) from email_verifications) com_prova,
       (select count(*) from auth.users u where exists (select 1 from auth.identities i where i.user_id=u.id and i.provider='email')) com_email;
```
Contas **sem** prova não conseguem *conectar* Google/Apple (por design): entram por e-mail/senha, confirmam e só então conectam. Quem já usa o app e entra com Apple "Ocultar e-mail" sem ter conectado antes vira conta nova — orientar a base a conectar em Minha conta primeiro.

## 4. Revogação de token Apple na exclusão (5.1.1(v))

- `apple-token-store` (Edge Function, JWT do usuário; exige identidade Apple): iOS nativo envia o `authorization_code` (o servidor troca por refresh token — o client secret nunca vai ao app); OAuth envia o refresh token da sessão. Guarda cifrado (AES-GCM).
- `delete-account`: se há token guardado, revoga **antes** de apagar; `invalid_grant` = já revogado (ok); falha na Apple → **502 e a conta permanece** (pode tentar de novo). Sem token guardado (login anterior a este recurso) a exclusão segue sem revogar.
- Secrets das funções (Supabase > Edge Functions > Secrets): `APPLE_SIGNIN_TEAM_ID`, `APPLE_SIGNIN_KEY_ID`, `APPLE_SIGNIN_PRIVATE_KEY` (conteúdo do `.p8`), `APPLE_SIGNIN_SERVICES_ID` (`com.lucasdiogof.aprovaura.signin`), opcional `APPLE_SIGNIN_NATIVE_CLIENT_ID` (padrão = bundle), `APPLE_TOKEN_ENC_KEY` (32 bytes aleatórios em base64: `openssl rand -base64 32`).
- Testes: Deno (`_shared/apple_signin_test.ts`, 3 passando: JWT ES256, cifra, revoke/invalid_grant/erro) + `deno check` das duas funções. **Não testado contra a Apple real.**

## 5. Confirmação de e-mail obrigatória no cadastro tradicional (avaliação)

Hoje `mailer_autoconfirm = true`. Desligar:
- **Usuários existentes**: nenhum efeito — `email_confirmed_at` já preenchido permanece; login segue igual.
- **Novos cadastros**: GoTrue passa a exigir confirmação; o app já tem o fluxo (`verifySignupCode`/`resendSignupCode`/`pendingSignup`, código OTP). O template "Confirm signup" precisa conter `{{ .Token }}`.
- **Riscos**: depende de envio de e-mail confiável (SMTP próprio, limites de taxa) — sem isso novos usuários não entram. Homologar em QA antes.
- **Ganho**: elimina o pré-sequestro na origem e torna `email_confirmed_at` confiável daqui em diante (contas antigas continuam sob a regra de prova da migration).
- **Recomendação**: ligar a confirmação **antes** de publicar o login social, depois de validar SMTP + template em QA. A migration protege mesmo sem isso; é defesa em profundidade, não pré-requisito. Alteração em produção só com sua autorização.

## 6. Configuração externa — passo a passo (nada foi alterado por mim)

Ids do projeto: bundle/pacote `com.lucasdiogof.aprovaura`; web `https://aprovaura.lucksrei.com`; callback do Supabase `https://<ref>.supabase.co/auth/v1/callback`; deep link `com.lucasdiogof.aprovaura://login-callback`.

**Ordem segura**
1. **Apple Developer** (primeiro: mais lento, a chave é baixada uma única vez) — https://developer.apple.com/account/resources
   1. Identifiers > App ID `com.lucasdiogof.aprovaura` > marcar *Sign in with Apple*.
   2. Identifiers > Services IDs > `+`: `com.lucasdiogof.aprovaura.signin`; *Sign in with Apple > Configure*: Domains `<ref>.supabase.co`, Return URL `https://<ref>.supabase.co/auth/v1/callback`.
   3. Keys > `+` > Sign in with Apple (App ID acima). Baixe o `.p8`; anote **Key ID** e **Team ID**. Fora do Git, no cofre.
   4. Gere o client secret (JWT ES256 do `.p8`; iss=Team ID, sub=Services ID, aud=`https://appleid.apple.com`, kid=Key ID, validade ≤ 6 meses). **Renovação: a cada ≤ 6 meses** (agende lembrete em 5 meses); colar o novo JWT em Supabase > Providers > Apple. Esquecer = login Apple do Android/Web para de funcionar (o nativo iOS e a revogação não dependem dele: a função gera o próprio JWT a cada chamada).
2. **Google Cloud Console** — https://console.cloud.google.com/apis/credentials (projeto já existente do app, senão um único)
   1. Google Auth Platform: nome "AprovaAura", suporte, domínio `lucksrei.com`, privacidade/termos; escopos `openid email profile`; publicar em Produção.
   2. Cliente OAuth **Web**: redirecionamento `https://<ref>.supabase.co/auth/v1/callback` → anote Client ID/Secret.
   3. Cliente OAuth **Android**: pacote + **SHA-1 da chave de upload e da chave de assinatura do Play** (Play Console > Integridade do app).
3. **Supabase** — Dashboard > Authentication (use primeiro o projeto de **QA**)
   - Providers > Google: Client IDs = Web (+ Android, vírgula); Secret = o do Web; "Skip nonce check" **desligado**.
   - Providers > Apple: Client IDs = `com.lucasdiogof.aprovaura,com.lucasdiogof.aprovaura.signin`; Secret = JWT do passo 1.4.
   - "Allow manual linking": ligar.
   - URL Configuration: acrescentar `com.lucasdiogof.aprovaura://login-callback` (e a origem de QA).
   - Edge Functions > Secrets: os de §4.
4. **App**: `env.json` → `"GOOGLE_WEB_CLIENT_ID": "<client id Web>"`. iOS: Xcode > Signing & Capabilities > *Sign in with Apple* + profile atualizado; `pod install`. Android: nada além do SHA-1.

**Ordem de aplicação (QA primeiro, produção só após aprovação)**
1. (Opcional, recomendado) ligar confirmação de e-mail em QA e validar (§5).
2. Aplicar `…000100` e `…000200` em **QA** (com sua autorização) → rodar a checagem de §3.
3. Configurar provedores e secrets em **QA** → deploy das funções `apple-token-store` e `delete-account` em QA.
4. Homologar (§7). Só então repetir 2–3 em produção.
5. Agendar `purge_trial_identity_grants` e atualizar a política de privacidade antes do lançamento público.

**Rollback**: (a) desligar Google/Apple nos Providers (corta a entrada nova; contas já criadas continuam por e-mail/recuperação de senha); (b) rodar os `.down.sql` em ordem inversa (`…000200` depois `…000100`); (c) reimplantar `delete-account` anterior. Perde-se a memória antifraude de trial e os tokens Apple guardados.

## 7. Matriz de validação

**S** = simulado (mocks/unit/widget/Postgres local); **R** = real com o provedor (pendente da configuração acima).

| Caso | Simulado | Real |
|---|---|---|
| Login e-mail/senha existente | S (suíte completa: 1223 testes passando) | R regressão |
| Novo Google | S (cubit; SQL) | R Android/iOS/Web |
| Novo Apple / e-mail oculto | S (cubit, nonce; SQL com relay) | R iOS/Android/Web |
| Vínculo a conta existente / recusa indevida | S (SQL 41 asserções) | R |
| Cancelamento / timeout | S | R |
| Premium, progresso, indicação, `user.id` | S (SQL) | R |
| Trial duplicado | S (SQL) | R |
| Revogação Apple na exclusão | S (Deno: JWT/cifra/revoke) | R (exige `.p8`) |
| Layout 360/430, claro/escuro | S (widget) | R |

**Não declaro o login funcional em nenhuma plataforma até os testes reais (R).**

## 8. Client secret JWT da Apple — geração e renovação

Credenciais (sem valores) no cofre global, `apple.aprovaura.production.*`: `siwa-private-key-p8`, `siwa-key-id`, `siwa-team-id`, `siwa-services-id`, `siwa-bundle-id`. O `.p8` nunca entra no repositório.

Gerar/renovar (script fora do Git, em `~\.config\claude-secrets\apple-client-secret.ps1`; lê o cofre, **não imprime o JWT**, copia para a área de transferência):
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.config\claude-secrets\apple-client-secret.ps1" -SelfTest
```
1. Rode o comando (validade padrão 150 dias; máximo da Apple 180).
2. Supabase > Authentication > Providers > Apple > *Secret Key (for OAuth)*: cole o JWT e salve; depois limpe a área de transferência.
3. Anote a data de expiração impressa e crie um lembrete 30 dias antes. Expirado = login Apple (Android/Web) falha; iOS nativo e a revogação na exclusão não dependem dele (a Edge Function assina um JWT próprio por chamada).
4. Rotação da chave `.p8` (se vazar): Apple Developer > Keys > revogar e criar outra; `vault update` com `--stdin`; gerar novo JWT; atualizar os secrets das Edge Functions.

## 9. Google — clientes criados e configuração no Supabase

Projeto Google Cloud "Aura" (`gen-lang-client-0711282501`, nº `288750586812`). Todos os valores sensíveis estão no cofre (`google.aprovaura.production.*`); aqui só identificadores públicos.

| Cliente | Client ID (prefixo) | SHA-1 |
|---|---|---|
| Web "AprovaAura Web" | `288750586812-3o9411b5…` | — (origem `https://aprovaura.lucksrei.com`; callback do Supabase) |
| Android debug | `…-mjqdnhu3…` | `C7:72:6A:25:BD:9B:EB:4F:7C:4D:F2:A3:08:90:D0:34:C2:B3:17:50` |
| Android upload | `…-aek42uo3…` | `D7:E8:E8:66:58:F9:3C:3A:80:28:3F:4C:EB:52:3F:C5:C1:03:D3:36` |
| Android Play (atual) | `…-bfntisim…` | `30:79:53:64:4A:CA:47:9B:2E:BC:57:92:05:13:21:C0:C9:A0:65:5D` |
| Android Play (anterior) | `…-hc29m8826…` | `63:AE:D9:73:E0:BB:21:05:5C:D7:99:D6:25:DF:BC:D6:7C:88:86:1E` |

**Como o fluxo usa isso:** no Android o app chama `GoogleSignIn.initialize(serverClientId: <Client ID Web>)`. O Google escolhe o cliente Android pelo pacote + SHA-1 do APK instalado (por isso um cliente por assinatura), mas o `id_token` volta com `aud` = **Client ID Web**. Logo o Supabase só valida o Web.

**Supabase > Authentication > Providers > Google (QA primeiro):**
- *Client IDs*: **somente o Client ID Web** (audiência autorizada mínima). Os Android não precisam constar; incluí-los só ampliaria a lista de audiências aceitas sem benefício neste fluxo. (Se algum dia o app passar a pedir token sem `serverClientId`, aí o ID Android entra.)
- *Client Secret*: o do cliente Web (cofre: `oauth-web-client-secret`).
- *Skip nonce check*: desligado (o fluxo Android nativo funciona sem nonce; iOS usa OAuth no navegador).
- Web/OAuth no navegador usa o callback `https://<ref>.supabase.co/auth/v1/callback` (já cadastrado no cliente Web).

**Chave pós-quântica do Play (assinatura híbrida):** segundo a [ajuda do Play Console](https://support.google.com/googleplay/android-developer/answer/9842756) e o [blog de segurança do Android](https://blog.google/security/security-for-the-quantum-era-implementing-post-quantum-cryptography-in-android/), a assinatura híbrida (RSA clássica + ML-DSA-65) só vale no Android 17+; versões antigas seguem usando a chave clássica. Ao fazer "Upgrade key", é preciso registrar os fingerprints das duas chaves novas nos provedores de API. Para nós: os dois clientes Play (atual e anterior) já cobrem a rotação clássica; **nenhum cliente novo agora**. Ao executar o upgrade no Play Console, copiar o SHA-1 da nova chave clássica e, se o Console listar, o da PQC, e criar clientes Android adicionais só então. Não verifiquei como o Google Sign-In trata a assinatura híbrida (a documentação consultada não cobre) — validar em dispositivo Android 17 após o upgrade.

**Próximo passo exato:** Supabase (projeto de **QA**) > Authentication > Providers > **Apple** primeiro ou Google, em qualquer ordem, mas com a ordem de §6: gerar o JWT da Apple (`apple-client-secret.ps1`), preencher Apple (Client IDs `com.lucasdiogof.aprovaura,com.lucasdiogof.aprovaura.signin` + JWT) e Google (Client ID Web + secret), ligar *Allow manual linking*, adicionar `com.lucasdiogof.aprovaura://login-callback` às Redirect URLs e cadastrar os secrets das Edge Functions — tudo só com sua autorização para mexer em QA; produção por último.
