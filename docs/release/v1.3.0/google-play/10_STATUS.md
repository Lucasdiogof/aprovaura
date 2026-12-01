# 10 — Status (Google Play, 1.3.0 comercial)

> Atualizado em 01/12/2026. Estado técnico: ver `00_ESTADO_TECNICO.md` (outro agente). Decisões do dono incorporadas: 1.3.0 comercial, público: todas as idades, foco Google Play. Nada foi enviado ao Play Console.

## 1. Já executado (nesta entrega, só docs/ e tool/legal)
- 01 ficha (pt-BR, en-US, es-419) e 02 notas, com contagem e validação de limites por script (título ≤30, curta ≤80, completa ≤4000, notas ≤500).
- 03 assinaturas com ids reais do código e estado real do console lido pela API (produto `aprovaura_premium` existente).
- 04 Data safety, 05 declarações, 06 acesso, 07 mudanças legais, 08 comparativo, 09 roteiro.
- `docs/legal/*` PT/EN/ES atualizados (Termos §1, §2, §5, §12; Política §2, §4, §5, §10; README) e páginas do site regeneradas (`tool/legal/build_site_pages.py`; sobram só os marcadores do endereço). Nada publicado.
- Documentos antigos de `docs/release/*` marcados como substituídos (estratégia "gratuita" abandonada) com apontamento para esta pasta; histórico preservado.
- Leitura da Google Play Developer API (somente leitura): produção versionCode 11/1.2.0; ficha só pt-BR; assinatura com 2 base plans ativos (R$ 19,90 e R$ 190,00, BR), sem ofertas.

## 2. Homologado
- Nada novo homologado por este agente. Anteriores (docs): homologação técnica de IA com dados sintéticos (26/11), pagamentos só com testes automatizados de Edge Functions, login Apple HOMOLOGADO pelo dono em dispositivo real em 01/12/2026 (login Google: ver `docs/AUTH_SOCIAL_HOMOLOGACAO.md`). Compra real/sandbox no Play: **não feita**.

## 3. Depende do dono
- Endereço do controlador (bloqueia publicar Termos/Política e o `--check`).
- Senha da conta de revisão (só no console) e criação/cortesia da conta.
- Perfil de pagamentos/comerciante (declarar até 01/02/2027), dados fiscais.
- Service account financeira, Pub/Sub, RTDN, license testers.
- Feature graphic, ícone e capturas na nova identidade.
- Aprovar textos (01/02), (sem 18+ no cadastro: decisão encerrada), retenções (contador), revisão por advogado/RIPD.
- Autorizar a ativação coordenada dos flags (09 Fase H).

## 4. Configurar no Play Console
Seguir 09 (Fases B a F, H). Itens: ficha en-US/es-419, público-alvo todas as idades, Data safety, IARC, acesso, declarações, benefícios da assinatura, RTDN, testes de licença, release interno → produção.

## 5. O que impede de fato a publicação
1. Política/Termos novos não publicados e endereço pendente (a política do site contradiz o app).
2. Perfil de pagamentos/merchant e `payment_catalog.verified` (sem isso não vende).
3. Edge Functions de pagamento e Pub/Sub/RTDN ainda não publicados/criados (PENDENCIAS_EXTERNAS §4), e secrets do Google.
4. Compra de teste ainda não validada ponta a ponta.
5. Política Play de IA: possível exigência de reporte de conteúdo gerado dentro do app [CONFIRMAR].
6. Capturas e feature graphic inexistentes.
7. Conta de revisão e acesso (06).
Não impedem, mas devem ser decididos: provedores de IA efetivos e termos do plano gratuito; regiões da assinatura além do Brasil.

## 6. [CONFIRMAR] (lista consolidada)
Limites e rótulos do console; classificação IARC real; Data safety atual; permissões BILLING já na 1.2.0 (comparar AABs); enquadramento dos provedores de IA como não-compartilhamento; existência de botão de reporte de IA; pausa de assinatura desligada; regiões; preço citado na ficha; renomear §10 da Política; preço App Store nos Termos; texto de aceite 18+.

## 7. Artefatos e commit (preencher pelo coordenador)
- AAB final: `C:\Users\lucas\aura-release\1.3.0+12-comercial-d774168pp-release.aab` · SHA-256: `123ba634a08fa0d9a1650510a5a68826c9d3510c61861426b895be85f89e456e` · versionCode/versionName: 12 / 1.3.0 (assinado com a chave de upload; jarsigner OK; x-aura-client e Supabase de producao presentes)
- APK de teste: `C:\Users\lucas\aura-release\1.3.0+12-comercial-d774168pp-release.apk` · SHA-256: `8b4311c3aa727c0fd1c8ca9ba6290ea85ee3a7032265c233d95e47fc0b535256`
- Commit final: `d774168` (codigo-fonte do app inalterado desde `d45bbb1`)


## Atualização 01/12/2026 — RTDN Google Play (executado)
- Projeto GCP `gen-lang-client-0711282501`: API Pub/Sub ativada; tópico `aprovaura-play-rtdn`; publisher concedido a `google-play-developer-notifications@system.gserviceaccount.com`; assinatura push autenticada (OIDC, conta de serviço do cofre, audience = URL de `payments-google`); Pub/Sub service agent com TokenCreator nessa conta.
- Secrets `GOOGLE_PUBSUB_SA_EMAIL` e `GOOGLE_PUBSUB_AUDIENCE` do Supabase alinhados com a assinatura.
- Play Console > Configuração da rentabilização: RTDN ativado com o tópico acima, conteúdo "subscrições e compras anuladas"; notificação de teste enviada e alterações guardadas.
- Validação: chamada com token OIDC válido gerado pela conta de serviço retorna 200 `{"ok":true,"ignored":"type"}`; sem token retorna 401. Conta de serviço consulta `subscriptionsv2` e `voidedpurchases` (autorizada).
- Testadores de licença: lucasdiogo1234@gmail.com já na lista "Aprovaura testadores" (RESPOND_NORMALLY).
- Pendente: compra de teste com o app instalado pelo Play (a 1.3.0 está em análise em produção), IA de redação (ver estado dos provedores), ativação das flags.

## Atualização 01/12/2026 (2) — IA de redação e RTDN (homologado)
- Secrets `GROQ_API_KEY`, `CLOUDFLARE_AI_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` atualizados a partir do cofre (autorização do dono); `ESSAY_AI_PROVIDER=multi`; provedores `groq` (prioridade 1) e `cloudflare` (2) habilitados em `essay_ai_providers`; Gemini segue desligado.
- Homologação com redações sintéticas (`tool/qa/essay_ai_e2e.py`, usuário de teste do cofre): Groq avaliou (status `evaluated`, 4,5 s); com a Groq desligada, o fallback Cloudflare avaliou (status `evaluated`, 41,5 s) e a Groq foi religada; 3ª correção avaliada; 4ª retornou 409 `daily_limit_reached` (limite de 3/dia confirmado em produção).
- RTDN: mensagens publicadas no tópico foram entregues pela assinatura push e confirmadas (métrica `push_request_count` classe `ack`, Cloud Monitoring). A notificação de teste do Play devolve `ignored: type` por desenho.
- Pendente: compra de teste com o app instalado pelo Play (trilha interna), restauração e cancelamento; ativação das flags comerciais.

## Atualização 01/12/2026 (3) — Homologação de compra Google Play (emulador, licença de teste)
- APK local de teste `BILLING_TEST_ENTRY=true` (mesmo applicationId, `env.json` de produção; não é o AAB da loja; fora do repositório em `aura-release/homologacao-billing-test`). `enforcement_enabled=false`, sem `launch_marker`, carência intacta; provedor `google/sandbox` habilitado só durante o teste (vale apenas para `payment_test_users`) e DESLIGADO ao final.
- Compra mensal com cartão de teste do Play (assinatura de teste, renova a cada 5 min): app registrou `google:client`, RTDN real do Pub/Sub chegou e foi processado (`google:rtdn`, 12:28:05); entitlement `google` ativo criado; tela "Premium ativado".
- Renovação: RTDN `subscription_state_active` às 12:33:06, `ends_at` avançou 12:32:59 → 12:37:59.
- Cancelamento (API do Play): RTDN `subscription_state_canceled` às 12:33:51; assinatura `canceled`, `auto_renew=false`, acesso até o fim do período; "Minha assinatura" mostra "Cancelada — vale até o fim do período".
- Restauração: "Restaurar compras" reconciliou sem duplicar entitlement.
- RTDN ponta a ponta (Play → Pub/Sub → Supabase) comprovado.
- Limitação: a conta usada é administrador e tem cortesia, logo a liberação do Premium para aluno comum não foi isolada nesta conta (a origem `google` do entitlement foi comprovada).
- Backlog visual (a pedido do dono, sem novo build antes de ~2 dias): confirmação "Premium ativado!" como bottom sheet.

## Atualização 01/12/2026 (4) — ATIVAÇÃO COMERCIAL EM PRODUÇÃO (autorizada pelo dono)
- Backup: `C:\dev\aura-backups\20261201_ativacao_comercial\antes.json` (commercial_config, payment_providers_config, payment_catalog, essay_ai_providers; fora do git).
- Executado às 12:39 UTC: `admin_set_commercial_enforcement(true)` (launch_marker 2026-12-01 12:39:13), `legacy_grace_until` = +72 h (usuários existentes mantêm acesso até 04/12/2026 12:39 UTC, depois veem o paywall sem novo teste), `email_verification_required=true` com `email_verification_since` = agora (só contas novas precisam confirmar o código; o teste de 72 h dos novos usuários começa na confirmação), provedor `google/production` habilitado e catálogo Google `verified=true` (preços conferidos com o Play: R$ 19,90 e R$ 190,00).
- Mantidos: `legacy_client_policy='allow'` (apps 1.2.0 seguem sem 402), `emergency_disable=false`, `min_version_*` nulos; IA de redação ativa (Groq principal, Cloudflare fallback, 3/dia); Mercado Pago e Apple produção DESLIGADOS (sem credenciais/aprovação).
- Parceiros: 1 parceiro ativo, 2 links, 0 comissões (sem compras reais ainda).
- Reverter: `admin_update_commercial_config({"emergency_disable":true})` (reabre tudo) ou `admin_set_commercial_enforcement(false)`; provedor volta com `update payment_providers_config set enabled=false`.
