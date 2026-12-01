# 09 — Roteiro manual do Play Console (ordem de execução)

> Versão 1.3.0 (versionCode 12) comercial. Responsável: **[DONO]** = só o dono no console/Cloud; **[AGENTE]** = coordenador/agente com autorização. Rótulos do console mudam [CONFIRMAR]. Credenciais e senhas só nos campos seguros. Referências: 01–08 desta pasta e `docs/release/PLANO_ATIVACAO_COMERCIAL.md`.
> Princípio: **nada do servidor é ligado antes de a 1.3.0 estar disponível em produção na Play.** O app 1.3.0 com flags desligadas se comporta como app liberado; por isso a ativação (Fase H) vem por último.

## Fase A. Pré-requisitos (antes de abrir o console)
1. [DONO] Endereço do controlador → [AGENTE] regenerar páginas legais (07 §3.1) e publicar Termos + Política (`publish_legal_version`, site) para que a URL da política esteja coerente.
2. [DONO] Conta de revisão e senha (06). [AGENTE] cria a conta, e-mail provado, cortesia sem comissão.
3. [AGENTE] Confirmar o AAB final (10): assinatura, versionCode 12, `x-aura-client`, permissões (`aapt2 dump permissions`) e comparar com o AAB 11 (08).
4. [AGENTE] Edge Functions de pagamento publicadas (`supabase/deploy_payments_functions.ps1`, `admin-provision-partner`), secrets `GOOGLE_SA_JSON`, `GOOGLE_PACKAGE_NAME`, `GOOGLE_PUBSUB_AUDIENCE`, `GOOGLE_PUBSUB_SA_EMAIL` (valores do cofre; nunca impressos). Chamada sem assinatura deve responder 401/400.
5. [DONO] Decidir os [CONFIRMAR] bloqueantes de 10.

## Fase B. Perfil de pagamentos e conta (Configurações)
6. [DONO] Perfil de pagamentos/comerciante ativo; **declarar o estatuto de comerciante** (aviso: até 01/02/2027). Dados fiscais/bancários para receber.
7. [DONO] Dados públicos do desenvolvedor (nome, e-mail marketing@lucksrei.com, endereço Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil, site).
8. [DONO] Configurações > Testes de licença: adicionar e-mails dos testadores (03 §8).

## Fase C. Ficha principal (Crescer > Presença na loja > Ficha principal)
9. [DONO] Idioma padrão pt-BR; **adicionar en-US e es-419**.
10. [DONO] Colar título, descrição curta e completa de cada idioma (01). Categoria Educação. Contato e site.
11. [DONO] Ícone 512×512, feature graphic 1024×500 e capturas (≥2 telefone) na identidade aprovada [fora deste pacote].
12. [DONO] Política de privacidade: https://lucksrei.com/projects/aura/privacy/.

## Fase D. Conteúdo do app (Política > Conteúdo do app)
13. [DONO] Público-alvo: **todas as idades** (ver `docs/release/GOOGLE_PLAY_DECLARACOES.md` §1).
14. [DONO] Segurança dos dados: preencher conforme 04 e **publicar** o formulário.
15. [DONO] Acesso ao app: instruções de 06; e-mail e senha no campo seguro.
16. [DONO] Classificação de conteúdo (IARC) conforme 05 §2; anexar o certificado resultante.
17. [DONO] Anúncios: não. Declaração de IA, recursos financeiros, governo/notícias/saúde: 05 §3–§7.
18. [DONO] Exclusão de conta: caminho no app + URL https://lucksrei.com/projects/aura/data-deletion/.

## Fase E. Monetização (Monetizar com o Play > Produtos > Assinaturas)
19. [DONO] Abrir `aprovaura_premium` (já existe; **conferir/ajustar**, não recriar): base plans `monthly` R$ 19,90 P1M e `annual` R$ 190,00 P1Y ativos; carência 7/14 dias; **sem ofertas**; substituir benefícios pelos textos de 03 §6 (pt-BR, en-US, es-419); decidir regiões além de BR (03 §1).
20. [DONO] Monetização: **notificações em tempo real (RTDN)** com tópico Pub/Sub (03 §7); enviar notificação de teste. [AGENTE] confirma que vira evento tratado.
21. [DONO] Service account com permissões financeiras e acesso à API (Usuários e permissões); [AGENTE] valida `subscriptionsv2.get` com compra de teste.
22. [AGENTE] Marcar `payment_catalog.verified=true` somente depois dos testes da Fase G.

## Fase F. Versão e testes
23. [DONO] Teste interno: Testar e lançar > Teste > Interno: criar release com o **AAB 1.3.0 (12)**, notas de 02 nos 3 idiomas; testadores = license testers; revisar e lançar.
24. [DONO] Se a conta exigir teste fechado (12+ testadores por 14 dias) [CONFIRMAR tipo/data da conta], executar antes da produção.
25. [DONO/AGENTE] Pre-launch report: ler e corrigir bloqueios.

## Fase G. Testes de compra (com flags de PRODUÇÃO ainda desligadas; ambiente de teste do servidor [AGENTE])
26. Compra mensal e anual com license tester; confirmar entitlement com ref `sandbox:`, sem receita/comissão.
27. Renovação acelerada, cancelamento (acesso até o fim), carência (pagamento recusado), restaurar compras em outro aparelho, reembolso/voided, conta com assinatura em outro provedor, troca mensal↔anual.
28. Teste de 72 h: conta nova + código de e-mail; fim do teste exibe paywall; conta antiga sem teste.
29. Redação por IA: 3 correções e bloqueio da 4ª; texto salvo se indisponível.
30. Exclusão de conta; login Google; recuperação de senha.
31. Se algo falhar: corrigir e reenviar novo versionCode (13+).

## Fase H. Publicação em produção e ativação coordenada
32. [DONO] Produção: criar release com o AAB aprovado, notas de 02, **liberação gradual** (ex.: 10–20% → 100%) ou direta, conforme decidido; enviar para revisão (ficha, Data safety e declarações vão juntas).
33. [DONO] Aguardar aprovação e **disponibilidade real** da 1.3.0 na Play (verificar na loja, não só "aprovada").
34. Ativação do servidor (PLANO_ATIVACAO_COMERCIAL §15–§19), cada passo com autorização do dono:
   a. [AGENTE] Web publicada de forma coordenada (portais `/partners`, `/privacidade`, `/atualizar`).
   b. [AGENTE] Confirmação de e-mail: templates + SMTP (Resend) aplicados, `email_verification_required=true`, `mailer_autoconfirm=false` (rollback pronto).
   c. [AGENTE] Provedor `google` em `payment_providers_config.enabled=true` (só com `verified=true`); IA de redação ligada (provedores Groq/Cloudflare e interruptor `ESSAY_AI_PROVIDER`) [CONFIRMAR responsável pelo religamento].
   d. [AGENTE] `admin_set_commercial_enforcement(true)` (fixa `launch_marker`; usuário novo recebe 72 h após confirmar e-mail).
   e. [AGENTE] Compra real de baixo valor, validada ponta a ponta (entitlement + pagamento + cron de conciliação).
   f. [AGENTE] Monitorar 72 h (`payment_events`, `payment_conflicts`, logs); depois `min_version_*` e, quando a base migrar, `legacy_client_policy='block'`.
   g. Rollback: `admin_update_commercial_config({"emergency_disable": true})` (reabre acesso a todos); depois provedor `enabled=false`.
35. [DONO] Após a ativação, conferir se a ficha pública e a política estão no ar e iguais ao enviado.

## Atenções
- Não criar oferta "Free Trial" no Play: o teste de 72 h é do servidor.
- O app Android não oferece Pix/Mercado Pago; só Play Billing.
- Se a revisão do Play pedir a conta com paywall visível, usar conta sem Premium + license tester (06).
