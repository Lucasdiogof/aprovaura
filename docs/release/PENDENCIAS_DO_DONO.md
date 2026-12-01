# Pendências manuais do dono: lista única (01/12/2026)

> Consolida o que só o dono pode fazer. Não repete o que já foi feito (RTDN/Pub/Sub, secrets, IA homologada com Groq e Cloudflare, login Apple testado, anual Apple e mensal/anual Google criados, endereço do controlador definido). Nenhum segredo aqui. Decisão definitiva: app para TODAS as idades, sem 18+, sem CAPTCHA.
> Estado lido em 01/12 pela API do Google Play (somente leitura): produção versionCode 12 (1.3.0), release `completed`, notas em pt-BR/en-US/es-419; ficha textual só em pt-BR; assinatura `aprovaura_premium` com `monthly` R$ 19,90 e `annual` R$ 189,90 (BR), sem ofertas. A API não diz se o release está em análise ou liberado.

## 0. Decisão de preço (RESOLVIDA em 01/12)
Preço definitivo: mensal R$ 19,90 e anual **R$ 189,90** em todas as lojas e na Web. Console do Google, `payment_catalog` (Apple, Google e MP = 18990) e testes conferem. Nada a fazer.

## 1. Google Play Console (https://play.google.com/console)
1. **Público-alvo e conteúdo**: preencher conforme `docs/release/GOOGLE_PLAY_DECLARACOES.md` §1 (todas as idades). Salvar e reabrir as demais declarações que o console marcar (§0 do mesmo arquivo). Não clicar em enviar sem conferir.
2. **Segurança dos dados**: conferir contra §4 do mesmo arquivo (já enviada em 01/12).
3. **Ficha en-US e es-419**: adicionar idiomas e colar `v1.3.0/google-play/01_FICHA_DA_LOJA.md`.
4. **Gráfico de destaque 1024x500 e capturas** na nova identidade (não existem no repo).
5. **Conta de revisão**: criar a senha e colar no campo seguro de Acesso ao app (instruções em `v1.3.0/google-play/06_ACESSO_E_CONTA_DE_REVISAO.md`).
6. **Benefícios da assinatura**: trocar o texto único atual por `03_ASSINATURAS_E_PLANOS.md` §6.
7. **Perfil de pagamentos/comerciante**: declarar o estatuto até 01/02/2027.
8. **Compra de teste**: instalar a 1.3.0 pela trilha interna/produção com a conta de licença "Aprovaura testadores" e comprar mensal, depois anual; conferir entitlement; cancelar. (Já homologado no emulador; falta com o app instalado pela Play.)
9. **Google Cloud (login Google)**: em Play Console > Integridade do app copiar SHA-1 e SHA-256 da chave de assinatura do Play; no Google Cloud (projeto do cofre) > Credenciais confirmar um cliente OAuth Android por SHA-1 (upload, Play e Play legado já estão no cofre). Só criar cliente novo se o Play mostrar um SHA-1 diferente (chave híbrida). Testar login Google em build instalado pela Play.

## 2. Apple (https://appstoreconnect.apple.com/apps/6817047910)
Revisão em andamento: **não alterar nada** até a aprovação. Depois, seguir `docs/release/APPLE_POS_APROVACAO.md`. O dono ainda precisa: enviar capturas/localização do grupo de assinatura se faltarem, guardar o backup do `.p8` e, após aprovar, testar compra sandbox com o Apple ID de teste.

## 3. Mercado Pago (Web)
Autorizar **1 Pix real de valor mínimo** ou criar usuários de teste válidos (as credenciais de teste do vendedor retornam 401/403, então a homologação foi só simulada). Baixar 1 relatório de liberações com venda real para validar a conciliação. Provedor segue desligado até verificar.

## 4. Cloudflare
Conferir no painel que o plano Workers AI é o Free e se o `studio-worker` do Beard divide a cota (10 mil neurons/dia); abrir Portal > Correção por IA logado e validar. Conferir que o Workers Builds (Git) não republica sozinho o Worker do Aura.

## 5. Resend
Conferir titularidade da chave e um e-mail renderizado (PT/EN/ES); decidir plano pago se passar de ~60 cadastros/dia.

## 6. Jurídico e site (com o agente de docs/legal)
Publicar Termos e Política novos (3 idiomas) já com o endereço Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO e com o texto "todas as idades"; hoje o site tem a política de 28/09 e Termos em 404. Revisão por advogado e RIPD/DPO (salvaguardas para menores, autorização do responsável no acompanhamento por professor) não bloqueiam o cadastro, mas bloqueiam a "revisão jurídica final".

## 7. Ativação coordenada (último passo, só com ok do dono)
Depois de a 1.3.0 estar liberada nas duas lojas: ordem de `docs/release/FLAGS_E_COMPATIBILIDADE.md` e `PLANO_ATIVACAO_COMERCIAL.md` (enforcement, e-mail obrigatório, provedores só após `verified=true`, desligar `apple/sandbox`, agendar conciliação com `pg_cron`). Nada disso foi ligado.

## 8. Decisões que ainda são do dono
- Mecanismo de reporte de conteúdo de IA dentro do app (a política de IA do Google pode exigir); hoje só e-mail.
- Tela neutra de idade para login Google/Apple só se o Google exigir por causa do público infantil (hoje não há pergunta de idade).

## 1.3.1: pendências do dono da frente jurídico/lojas (01/12/2026)
1. **Groq ZDR**: ativar em console.groq.com > Settings > Data Controls (sem sessão no navegador do agente; nada habilitado). Depois resolver `CONDICIONAL-ZDR` nos textos legais. Ver `IA_PROVEDORES_MENORES.md`.
2. **Cloudflare**: conferir em AI > AI Gateway que nenhum gateway é usado pelo AprovaAura (o código chama a API direta).
3. **IA para menores**: decidir se a autorização do responsável basta (provedores: "não comprovado") e o corte (hoje 16 no código; pretendido 18). Continua desativada.
4. **Verificação do responsável**: aceitar o risco residual do e-mail e escolher a restrição de `VERIFICACAO_RESPONSAVEL.md` §4 (compartilhamento com professor para menores).
5. **Textos legais 2027-01-15**: resolver os marcadores `[CONDICIONAL-...]`, revisar pt/en/es, executar `ATIVACAO_2027-01-15.md` só depois de backend, web e app no ar.
6. **Apple**: questionário com Shared Location e Dating and Relationships até **12/01/2027** (não 15/01); conferir países em Disponibilidade; capturas iOS exigem Mac (roteiro em `APPLE_PROXIMA_VERSAO_PRONTO.md` §4); registrar data de nascimento adulta na conta demo; App Privacy com Other Data Types (data de nascimento) e `PrivacyInfo.xcprivacy` (frente iOS).
7. **Google Play** (só depois de publicar a 1.3.1): público-alvo 13–15, 16–17, 18+; Data Safety com data de nascimento, e-mail do responsável e compartilhamento com professor; reenviar IARC; confirmar o detalhe do aviso edge-to-edge (o Console só mostrou o título); integrar Play Age Signals antes de jan/2027 (frente Flutter).
