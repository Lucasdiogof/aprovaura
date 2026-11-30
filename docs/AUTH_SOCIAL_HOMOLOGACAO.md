# Login social — verificação com GoTrue real, ambientes e plano de ativação (30/11/2026)

Complementa `docs/AUTH_SOCIAL.md`. Nada aqui foi aplicado remotamente.

## 1. Verificação com o GoTrue REAL (local, sem custo)

`python supabase/tests/local/real_gotrue_test.py` — imagem oficial do GoTrue v2.198 (produção: v2.199), Postgres Supabase, Mailpit; tudo em Docker local. **12 verificações passando.**
Limites: o Google é simulado por um servidor falso usando o provedor genérico `keycloak` do GoTrue (o endpoint do Google não é redirecionável nesta versão) e a migration é regravada tratando `keycloak` como `google`. **Apple não é simulável** (exige token assinado pela Apple): continua só no teste SQL (43 asserções).

**Achado crítico (os testes com stub não viam):** com autoconfirm ligado, o GoTrue real cria o usuário e ~6 ms depois ATUALIZA `email_confirmed_at`; o gatilho antigo `on_auth_email_confirmed` tratava isso como código digitado e gravava prova `otp`. Resultado: o Google da vítima foi colado à conta do invasor e um token de sessão dessa conta foi emitido — a defesa anti pré-sequestro era contornável.
**Corrigido** na migration `20261211000100` (seção 0): só é prova se `confirmation_sent_at` não é nulo (o GoTrue enviou o e-mail). Revalidado com o GoTrue real: pré-sequestro bloqueado; conta com prova real vincula ao MESMO `user.id`; novo Google ganha prova e trial; excluir e recriar não ganha trial; `linkIdentity` com e-mail diferente mantém o `user.id`; com autoconfirm desligado o e-mail real gera a prova `otp`.

**Pendência derivada:** provas `otp` falsas já gravadas em produção desde 25/11 continuam valendo. Preview e correção manual em `supabase/maintenance/20261211_revogar_provas_autoconfirm.sql` (não executa sozinho).
Efeito colateral da correção: enquanto o autoconfirm estiver ligado, cadastros novos deixam de receber prova e trial (antes recebiam por engano). Ligar a confirmação de e-mail (AUTH_SOCIAL §5) resolve.

## 2. Ambientes

O PAT enxerga **um único projeto Supabase**: `aura` (`cesuqfgrtcitatxvokez`, sa-east-1). O `env.json` aponta para ele; o cofre não tem projeto de QA. **QA = produção:** qualquer migration, secret, deploy ou ativação de provedor é mudança em produção. Os "QA" existentes são pilhas Supabase locais no Docker (`aura-qa`, GoTrue 2.198, autoconfirm desligado), sem Google/Apple reais. Branches do Supabase são pagos: não usar.
Homologação sem custo: (1) local com GoTrue real (feito); (2) ativação gradual em produção com você como único testador. Apple real só funciona contra o projeto de produção (a Services ID exige HTTPS no domínio do Supabase).

## 3. Migrations pendentes

Por registro do repositório: `20261211000100_social_login.sql` e `20261211000200_apple_signin_tokens.sql`. O rastreador `schema_migrations` de produção está vazio (tudo foi aplicado pelo SQL Editor), então só um SELECT confirma (SQL Editor, somente leitura):
```sql
select to_regclass('public.trial_identity_grants') as social_aplicada, to_regclass('public.apple_signin_tokens') as tokens_aplicada,
       (select count(*) from email_verifications) as provas,
       (select count(*) from email_verifications v join auth.users u on u.id=v.user_id where v.method='otp' and u.confirmation_sent_at is null) as provas_otp_falsas;
```

## 4. Secrets das Edge Functions

Supabase > Edge Functions > Secrets (valores no cofre `apple.aprovaura.production.*`): `APPLE_SIGNIN_TEAM_ID`, `APPLE_SIGNIN_KEY_ID`, `APPLE_SIGNIN_PRIVATE_KEY` (PEM do `.p8`), `APPLE_SIGNIN_SERVICES_ID`, `APPLE_TOKEN_ENC_KEY` (novo: `openssl rand -base64 32`; guardar no cofre como `apple.aprovaura.production.token-enc-key`; perdê-lo inutiliza os tokens guardados). `APPLE_SIGNIN_NATIVE_CLIENT_ID` é opcional (o padrão já é o bundle). Funções: **criar** `apple-token-store` (não existe em produção) e **reimplantar** `delete-account`. Os 27 secrets atuais não mudam.

## 5. Ordem segura (produção, rollback a cada passo)

1. Rodar a conferência do §3.
2. Aplicar `…000100` e `…000200` (aditivas; só afetam identidades Google/Apple e a regra da prova).
3. Rodar o PREVIEW de manutenção; executar a revogação se `admins_afetados = 0`.
4. Criar os secrets e implantar as duas funções.
5. Authentication > URL Configuration: acrescentar `com.lucasdiogof.aprovaura://login-callback`; ligar *Allow manual linking*.
6. Ativar **Google** (Client ID Web + secret); testar só você: conta nova, conta existente com e-mail confirmado, Android nativo.
7. Gerar o JWT (`apple-client-secret.ps1`), ativar **Apple**; testar iOS nativo, Android/Web, e-mail oculto, excluir conta e conferir a revogação.
8. Só depois divulgar.
Rollback: desligar o provedor (efeito imediato), depois os `.down.sql` em ordem inversa.

## 6. Apple Private Email Relay (falta configurar)

E-mails para `@privaterelay.appleid.com` são descartados se o remetente não estiver registrado. Developer > Certificates, Identifiers & Profiles > More > *Configure Sign in with Apple for Email Communication*: cadastrar o domínio de envio `lucksrei.com` (remetente `no-reply@lucksrei.com`, via Resend) e o domínio de Return-Path do Resend (conferir no painel do Resend; costuma ser um subdomínio como `send.lucksrei.com`). SPF e DKIM do Resend precisam estar válidos. Sem isso o código de confirmação/recuperação não chega a quem usa "Ocultar meu e-mail" (o login em si funciona).

## 7. Google — Branding e público-alvo

Google Auth Platform > Branding: nome "AprovaAura", e-mail de suporte, página inicial `https://aprovaura.lucksrei.com`, links de privacidade e termos, *Authorized domains* `lucksrei.com` e `supabase.co`; sem logo por ora (logo dispara verificação de marca). Público-alvo: **Externo**, status **"Em produção"** (em "Teste": 100 usuários de teste e sessão expira em 7 dias). Escopos: só `openid`, `userinfo.email`, `userinfo.profile` (não sensíveis, sem revisão). Os clientes OAuth já criados bastam.

## 8. Chave pós-quântica do Play

Os clientes Android atual/anterior cobrem a chave clássica. Se o Play Console listar um SHA-1 adicional da chave PQC/híbrida, criar mais um cliente Android só então; validar em Android 17.
