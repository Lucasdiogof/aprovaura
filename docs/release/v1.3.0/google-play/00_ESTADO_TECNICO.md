# 1.3.0 (versionCode 12) - estado tecnico Google Play / Android / Web

Data: 2026-12-01. Decisao do dono: a 1.3.0 e COMERCIAL e definitiva (a estrategia "versao gratuita" do PLANO_ATIVACAO_COMERCIAL §0 esta abandonada). Nada foi ligado em producao; flags do servidor seguem desligadas; nenhuma cobranca, deploy ou publicacao de Edge Function foi feita nesta revisao.

## 1. Pronto, com evidencia (local)
| Item | Evidencia |
|---|---|
| Trial 72 h | `commercial_config.trial_hours default 72` (migration 20261124000100); trial iniciado na confirmacao de e-mail/login social (`v_ver + trial_hours`); `test_flags_commercial.sql` afirma `trial_hours = 72` no padrao |
| Limite 3 correcoes/dia | `essay_daily_limit default 3` + `essay_daily_evaluation_limit()` (20261124000500); testado em `test_flags_commercial.sql` (padrao 3; mudar para 5 remoto vale sem novo app) e na funcao `evaluate-essay` (409 `daily_limit_reached`, cota devolvida em falha) |
| Ids de produto | Google: `aprovaura_premium` com base plans `monthly`/`annual`; Apple: `aprovaura_premium_monthly`/`_annual`; vem de `payment_catalog` (servidor) e o app casa `productId`+`basePlanId` (`payments_repository_impl.dart`). Preco da loja e o exibido; R$ 19,90/190,00 e so referencia |
| Play Billing Library | `in_app_purchase_android 0.5.5` -> `billingclient:billing:9.1.0` (atual); minSdk do Flutter 24 (>= 23 exigido pela v9). Permissao `com.android.vending.BILLING` entra por merge do plugin; manifest so declara INTERNET (correto) |
| Testes | `flutter analyze`: 0 erros/0 warnings (41 infos de estilo); `flutter test`: 1238 passaram; SQL local (pgtest): 11/11 arquivos PASSOU; `deno task test:functions`: 69 passaram |
| Homologacao anterior | Apple Sandbox e Mercado Pago sandbox documentados em docs/qa; Google NUNCA validado ponta a ponta (sem service account/RTDN) |

## 2. Corrigido nesta revisao
- Consentimento da IA: o aviso do app (PT/EN/ES, `essay_strings.dart`) dizia que a correcao e do "Google (Gemini)" e que o Google pode usar o texto. Falso e conflitante com a Politica vigente (`docs/legal`): provedores reais sao Groq e Cloudflare Workers AI, Gemini desligado. Texto ajustado + teste. Commit d45bbb1.

## 3. Bloqueios REAIS para ativar (dependem do dono / console / secrets)
1. Google Play Console: criar assinatura `aprovaura_premium` + base plans `monthly`/`annual`, perfil de pagamentos, testers de licenca; marcar `payment_catalog.verified` apos conferir.
2. Google Cloud: service account (Android Publisher API + pedidos) -> secret `GOOGLE_SA_JSON` (ja existe copia no cofre: googleplay.aprovaura.production.service-account-json; confirmar permissao no Play Console e que esta carregada nos secrets); Pub/Sub topico + push OIDC para `payments-google`; `GOOGLE_PUBSUB_SA_EMAIL`/audience; RTDN informado no Play Console. Sem isso, renovacao/cancelamento/reembolso nao chegam.
3. Secrets Supabase (conferir NOMES com `supabase secrets list`; nao consultado aqui por exigir PAT remoto): `GOOGLE_PACKAGE_NAME`, `GOOGLE_SA_JSON`, `GOOGLE_PUBSUB_SA_EMAIL`, `CRON_SECRET` (+ agendar `payments-reconcile` a cada 6-12 h; agendador NAO criado), `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET`, `MP_ENV`, `MP_NOTIFICATION_URL`, `PORTAL_BACK_URL` (MP producao: credenciais de producao; hoje so sandbox no cofre).
4. IA de redacao: provedor primario Groq (`GROQ_API_KEY`), fallback Cloudflare (`CLOUDFLARE_AI_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`), Gemini desligado (`GEMINI_API_KEY` opcional). Chaves existem no cofre; ativar exige `ESSAY_AI_PROVIDER=multi`, deploy de `evaluate-essay` e ligar provedores em `essay_ai_providers` (todos `enabled=false`). Planos gratuitos: franquia Groq 1.000 req/dia e CF 10.000 neurons/dia limitam escala (um unico aluno ja usa ate 3/dia).
5. Privacidade/consentimento IA (decisao juridica do dono): `docs/legal/EXIGENCIAS_E_DECISOES.md` item 2 - envio de redacoes de menores a Groq/Cloudflare, transferencia internacional (LGPD art. 33) e DPAs; Politica diz que sera revisada ANTES de abrir IA ao publico. Declarar no formulario Data safety do Play (texto de redacao enviado a terceiros) e Politica publica atualizada.
6. Ligar flags (enforcement_enabled, providers de pagamento, email_verification_required) e `min_version`: ato do coordenador/dono, na ordem do docs/release/FLAGS_E_COMPATIBILIDADE.md, DEPOIS de o build 12 estar publicado e homologado no Play.
7. Docs com a estrategia antiga (nao-codigo, atualizar): `PLANO_ATIVACAO_COMERCIAL.md §0`, `docs/ESTADO_CONSOLIDADO.md` linha 6, `aprovaura_privacy_policy.md` na raiz (legado, ainda cita Gemini; a canonica e docs/legal).

## 4. Posteriores (nao bloqueiam o envio do build)
- Apple/StoreKit (primeira assinatura exige versao com o grupo; foco atual e so Google/Web).
- Relatorios financeiros oficiais (importacao nao implementada), imposto estimado.
- Login Apple (provedor desligado no Supabase; Google primeiro).
- Tolerancia de timestamp do webhook MP (replay ja barrado por idempotencia).
- Agendamento de conciliacao pode ser criado logo apos o deploy, antes da ativacao.

## 5. Nao verificado
Secrets remotos (sem PAT na sessao), console do Play, build/AAB, dispositivo real, compra real em licenca de teste.
