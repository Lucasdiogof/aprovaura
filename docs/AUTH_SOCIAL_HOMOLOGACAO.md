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

## 9. Preflight de produção (30/11, somente leitura) e plano de confirmação obrigatória

Tudo abaixo veio de GET na API de gestão, SELECTs somente leitura (`supabase/maintenance/preflight_readonly*.sql`, só contagens) e DNS público. Nada foi alterado.

**SMTP.** Resend (`smtp.resend.com:465`, usuário `resend`, senha definida), remetente `AprovaAura <no-reply@lucksrei.com>`, limite do Supabase 15 e-mails/h, intervalo 60 s por usuário. A chave é a `resend.unassigned` do cofre (plano grátis da Resend: 100/dia e 3.000/mês, **compartilhado com a Lucksrei**). DNS: DKIM `resend._domainkey.lucksrei.com` presente; Return-Path `send.lucksrei.com` → `send.forge.rmta.net` com SPF (`v=spf1 ip4:… ~all`) e MX de feedback; SPF da raiz só cobre o Cloudflare Email Routing (normal: o SPF avaliado é o do Return-Path). **Sem registro DMARC** (`_dmarc.lucksrei.com`): recomendável criar `v=DMARC1; p=none; rua=mailto:…`. Não enviei e-mail de teste nem consultei a API da Resend (a chave é `unassigned`; confirmar com você antes de usá-la).
**Templates.** Confirmação e recuperação são personalizados, bilíngues, e **usam `{{ .Token }}`** (código de 6 dígitos; sem link na confirmação). `mailer_otp_length=6`, `mailer_otp_exp=21600` (6 h; o desenho original previa 1 h → recomendo 3600). Assuntos "Aprovaura: código de confirmação / recuperação".
**A prova exige o código?** Sim: depois da correção, a prova `otp` só nasce quando `email_confirmed_at` passa de nulo a preenchido **e** `confirmation_sent_at` não é nulo. O GoTrue só preenche `email_confirmed_at` ao validar o código/token; enviar o e-mail sozinho não gera prova (testado com GoTrue real: antes da confirmação, 0 provas).

**Migrations pendentes.** Aplicadas: até `20261208` e `20261210` (funções presentes). **Não aplicadas:** `20261209_content_classification` (tabelas de categorias ausentes — frente de conteúdo, fora deste lote; decisão sua), `20261211000100` e `20261211000200`.

**Provas falsas (preview).** 12 usuários; todos com `email_confirmed_at` (autoconfirm) e **nenhum** com e-mail de confirmação enviado. 7 provas: 1 `owner_attested` (administrador, preservada) e **6 `otp` falsas = exatamente os 6 usuários criados desde 25/11**. Entre as 6: 0 administradores, 0 com trial, 0 com professor, 1 com Apple anual já `expired` (24/11→25/11).
**Consequências de revogar as 6:** login — nenhuma (o GoTrue não muda; `email_confirmed_at` permanece); Premium/cortesia — nada é tocado (o `entitlements` fica; o Apple expirado já não dá acesso); trial — nenhuma (lançamento não marcado: `launch_marker` nulo, `enforcement_enabled=false`); progresso — nenhuma (nenhuma tabela de estudo é lida); indicação de professor — nenhuma (0 vínculos afetados; `partner_links` não é tocada). Único efeito: essas 6 contas passam a "sem prova", logo conectar Google/Apple a elas exigirá confirmar o e-mail antes. Sem cobrança de verificação: `must_verify_email` só vale para contas criadas **depois** de `email_verification_since` (definida ao ativar) — as 12 existentes não são bloqueadas (`legacy_verification_deadline` nulo; manter assim).

**Backup e rollback.** O projeto não tem backup automático listado e o PITR está desligado; portanto o backup é lógico, feito localmente fora do Git em `~\.config\claude-secrets\backups\`: `aura-auth-config-2026-11-30.json` (193 chaves de Auth, sem segredos) e `aura-email_verifications-2026-11-30.json` (7 linhas). Rollback por etapa: migrations → `.down.sql` (ordem inversa); provas → reinserir do JSON (`insert into email_verifications select * from json_populate_recordset(null::email_verifications, '<json>')`); confirmação obrigatória → `mailer_autoconfirm=true` (painel ou script) e `email_verification_required=false`; provedores → desligar. Perda de dados possível: nenhuma além das 6 provas (restauráveis).

**Ordem de execução (cada passo só com sua autorização)**
1. **SMTP:** (a) confirmar com você o uso da chave `resend.unassigned` e checar o domínio no painel Resend; (b) criar o DMARC; (c) teste real: uma recuperação de senha para um e-mail seu, conferindo chegada, código e remetente. Ajustar `mailer_otp_exp` para 3600 e `rate_limit_email_sent` para o que a cota da Resend suportar (hoje 15/h; a cota diária de 100 e-mails é o verdadeiro teto).
2. Aplicar `20261211000100` e `20261211000200` no SQL Editor (aditivas; guardam a regra da prova).
3. Rodar o preview e depois a revogação das 6 provas falsas (`20261211_revogar_provas_autoconfirm.sql`; esperado: 6 e 0 admins).
4. **Antes de ligar:** confirmar que as versões publicadas nas lojas e a Web já têm a tela `/confirmar-email` (senão, cadastro novo nelas falha). Então `apply_auth_email_config.ps1 -Activate` (autoconfirm off) e `admin_update_commercial_config({"email_verification_required": true})`.
5. Validar: cadastro tradicional (código chega → confirma → onboarding), reenvio, código errado/expirado, "digitei o e-mail errado", login de conta pendente, recuperação de senha; as 12 contas existentes continuam entrando.
6. Criar secrets e implantar `apple-token-store` e `delete-account`.
7. Redirect URL `com.lucasdiogof.aprovaura://login-callback` e *Allow manual linking*.
8. Ativar Google e homologar; 9. Ativar Apple e homologar.

**Private Email Relay da Apple — domínios exatos a registrar** (Developer > Certificates, Identifiers & Profiles > More > *Configure Sign in with Apple for Email Communication*):
- `lucksrei.com` (domínio do remetente `no-reply@lucksrei.com`; DKIM `resend._domainkey` já existe);
- `send.lucksrei.com` (Return-Path / envelope-from da Resend; SPF já existe);
- opcionalmente o endereço `no-reply@lucksrei.com`.
Se a Apple reclamar de SPF em `lucksrei.com`, é porque a raiz só inclui o Cloudflare Email Routing; o SPF que conta é o do Return-Path (`send.lucksrei.com`), e a verificação se resolve cadastrando o subdomínio. Isso só afeta e-mails para quem usa "Ocultar meu e-mail".

## 10. Execução em produção (30/11/2026) — resultado

Feito (com autorização do dono): confirmação de e-mail e *manual linking* ligados no painel (conferidos); SMTP Resend validado com cadastro real (e-mail com código de 6 dígitos recebido; verificação do código abriu sessão; prova gravada só após o código); `mailer_otp_exp` 3600; Redirect URL `com.lucasdiogof.aprovaura://login-callback` adicionada à lista (a Web continua); assuntos de confirmação/recuperação agora em PT por padrão (EN/ES só se o usuário tiver `lang` en/es — testado no GoTrue real) e textos de validade corrigidos para 1 hora; migrations `20261211000100` e `20261211000200` aplicadas (numa transação); 6 provas falsas revogadas com guarda (aborta se n≠6 ou houver admin); secrets `APPLE_SIGNIN_*` e `APPLE_TOKEN_ENC_KEY` criados a partir do cofre (chave de cifra nova guardada em `apple.aprovaura.production.siwa-token-enc-key`); funções `apple-token-store` (v1) e `delete-account` (v22) implantadas (`verify_jwt=false`, validam o chamador no código). Google e Apple continuam DESLIGADOS.
Comprovado no backend real: prova de proteção sem persistir nada (`supabase/maintenance/prova_protecoes_rollback.sql`): conta sem prova + identidade Google → recusada; conta com código → permitida. Integridade (hash antes/depois): assinaturas, vínculos de professor, administradores, perfis, trials e questões idênticos; provas: sobraram só a do administrador (atestada).
Não executado: DMARC (não há acesso ao DNS de `lucksrei.com`: criar `_dmarc` TXT `v=DMARC1; p=none; rua=mailto:<seu e-mail>`); migration `20261209` (fora de escopo).
**Efeito do OTP de 1 h:** o convite de professor (link do portal) também passa a expirar em 1 h; os textos já dizem 1 hora; se expirar, o administrador reenvia o convite.
**Rollback normal de autenticação:** desligar provedores; `.down.sql` em ordem inversa; `mailer_autoconfirm` só se necessário. **Nunca** restaurar as provas falsas (o `aura-email_verifications-2026-11-30.json` serve só de auditoria).

## 11. Google ativado em produção — homologação (30/11/2026)

**Private Email Relay da Apple: CONCLUÍDO** pelo dono — `lucksrei.com` e `send.lucksrei.com` cadastrados, SPF aprovado (a pendência do §6/§9 está encerrada).
**Google ATIVO** no Supabase de produção (Client ID Web e secret do cofre; *skip nonce check* desligado; Apple continua desligada). Efetivo: `GET /auth/v1/settings` → `google: true`; `/auth/v1/authorize?provider=google` → 302 para `accounts.google.com` com o Client ID do projeto Aura, `redirect_uri` = callback do Supabase, escopos `email profile`.
Login tradicional revalidado após a ativação (conta confirmada de teste: login 200, senha errada 400, `get_my_access` 200; conta removida em seguida).
**Redirect URL temporária de homologação:** `http://127.0.0.1:8099/` foi adicionada à lista permitida só para testar a Web local; **remover ao fim da homologação** (lista final: `https://aprovaura.lucksrei.com/` e `com.lucasdiogof.aprovaura://login-callback`).
**Trial:** com `launch_marker` nulo (lançamento não marcado) o trial não é concedido em produção; a regra foi comprovada no GoTrue real local (novo Google ganha trial; recriar não). Não alterei `commercial_config`.

### Como testar (build local de homologação)
- **Web:** `python tool/serve_web_homolog.py` e abrir `http://127.0.0.1:8099/` (build release com o `env.json` real).
- **Android:** `build/app/outputs/flutter-apk/app-debug.apk` (assinatura debug = SHA-1 do cliente "Android debug" já cadastrado no Google; o app usa o Google nativo porque `GOOGLE_WEB_CLIENT_ID` está no build). Instale com `adb install -r`.
- Casos e verificação: ver a mensagem de entrega; depois de cada caso rode `supabase/maintenance/verificar_pos_teste.sql` (trocando `<EMAIL>`) ou peça a verificação.

## 12. Correção do cadastro social (30/11, achado no 1º teste real do Google)

**Defeito:** autenticar pelo Google criava a conta e levava direto ao app. Nome, usuário, faixa etária, aceite dos termos, indicação e onboarding eram ignorados. Causas: (1) o OAuth na Web recarrega a página, então o código que marcava "cadastro pendente" nunca rodava, e esse marcador só existia no navegador; (2) o portão legal só reage a *novas versões* de documento; (3) nada no servidor distinguia "autenticado" de "cadastrado"; (4) a opção Apple aparecia com o provedor desligado.

**Correção (migration `20261211000300_social_signup_completion.sql` + app):**
- Servidor: conta criada só por Google/Apple nasce em `social_signups` (pendente). `get_social_signup()` diz o que falta; `complete_social_signup()` valida tudo e grava em bloco (nome, usuário único, faixa etária, aceite dos documentos vigentes, professor opcional) e só então concede o trial. `app_pre_request` devolve `PT403 signup_incomplete` para qualquer rota fora do cadastro enquanto pendente (inclui admin/portal).
- App: novo portão `AccessGate.signupRequired` → `/completar-cadastro` (`SocialSignupPage`). Vale por URL direta, refresh, fechar o app e novo login. Depois de concluir, o onboarding de estudo roda (marcador local de configuração, como no cadastro por e-mail).
- Quem já tem cadastro completo (e-mail/senha ou social vinculado) não tem linha em `social_signups`: entra normalmente, sem repetir nada. A prova de e-mail do provedor segue valendo (não pede o código de novo).
- Apple oculta enquanto `APPLE_SIGNIN` não for definido no build (`kAppleSignInEnabled`).
- Contas sociais já existentes com nome/usuário vazios são marcadas pendentes pela própria migration (a conta de teste do Google cai aqui).
- Testes: `supabase/tests/local/test_social_signup.sql` (22 asserções) + gate/cubit/sugestão de usuário no Dart.
- Faixa etária: REMOVIDA do social. O cadastro por e-mail não pergunta, então Google/Apple seguem a mesma regra; o compartilhamento com professor exige consentimento + elegibilidade verificada (servidor), para qualquer idade (migration 20261229; menores via autorização do responsável). Nenhuma política de idade mínima nova.

## 13. Simplificação (30/11)
- **Produção:** migration 20261211000300 aplicada (pré-checagem: 1 conta pendente por critério geral, 0 admins, 8 contas e-mail/senha intocadas; snapshot de entitlements/vínculos/admins/perfis/trials/questões idêntico). Portão provado com teste que desfaz tudo: pendente → conteúdo e admin PT403; cadastro liberado; conta completa passa. `caller()` das funções de pagamento recusa conta pendente (payments-apple v20, payments-google v19, mp-checkout v22; apple-token-store v2 aceita pendente de propósito). Backups: `~/.config/claude-secrets/backups/` (funções e auth-config antes).
- **Allow manual linking: DESLIGADO** (autorizado). No GoTrue real (v2.198): linkIdentity recusado; vinculação automática segura por e-mail provado, guarda anti pré-sequestro, criação de senha e recuperação de senha continuam funcionando (22 checagens em `real_gotrue_test.py`).
- **Senha (Minha conta > Segurança):** Criar senha (sem senha) / Alterar senha (com senha). updateUser oficial do Supabase, MESMO user.id; o app pede código de 6 dígitos enviado ao e-mail da conta (reautenticação). Limite do GoTrue, medido: sessão recente (<24h) troca a senha sem o código, e código ERRADO é recusado; a criação da primeira senha em conta Google não exige reautenticação no servidor. "Exigir sempre" = ligar *Secure password change* (security_update_password_require_reauthentication); testado que recuperação continua ok. NÃO ligado (aguarda autorização).
- **Professor (Minha conta):** vincular uma vez (link_partner, source self_late), pesquisa só professores ativos; com vínculo mostra o nome sem trocar/desvincular. Backend já suportava; sem migration. Sem comissão retroativa: `l.linked_at <= p_paid_at` na atribuição de comissão. Hoje há 0 professores ativos em produção, então a tela mostra "ainda não há professores parceiros".


## Homologação 01/12/2026: login com Apple testado pelo dono em dispositivo real, funcionou corretamente (declaração do dono; sem evidência anexada). Login básico não precisa ser repetido.
