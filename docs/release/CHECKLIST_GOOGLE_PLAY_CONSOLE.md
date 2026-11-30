# Checklist — Google Play Console (AprovaAura 1.2.0+11)

> Data-base: 30/11/2026. Rascunho de preenchimento; **nada foi enviado ao console**. Marcadores: **[DONO]** ação só do dono; **[VERIFICAR]** não confirmado; **[ENDEREÇO DO CONTROLADOR PENDENTE]**. Nenhuma senha neste arquivo: credenciais de teste vão no campo seguro do console. Textos: TEXTOS_DAS_LOJAS.md. Dados: INFORMACOES_PRIVACIDADE.md. Revisor: INSTRUCOES_REVISORES.md. Rótulos de console mudam; confirmar ao preencher.
> Fatos: applicationId `com.lucasdiogof.aprovaura`; `versionName 1.2.0`, `versionCode 11` (pubspec `1.2.0+11`) [VERIFICAR no AAB final]; minSdk 24; target/compile 36 (Flutter local) [VERIFICAR no AAB]; Play Billing Library 9.1.0 (via `in_app_purchase_android 0.5.5`) [VERIFICAR no AAB]. Permissão declarada: INTERNET (+ BILLING por mesclagem). AAB não gerado nesta tarefa (só sob pedido do dono).

## 0. Estado de partida (leitura dos documentos)
- Premium desligado (`enforcement_enabled=false`); produtos comerciais desligados em produção; IA de redação desativada. Termos de Uso 404; Política nova não publicada (ver PRONTIDAO_LANCAMENTO §4).
- **Bloqueios do dono antes de qualquer envio para produção:** endereço do controlador (publica Termos/Política e preenche dados de desenvolvedor), conta demo, decisão de menores, público-alvo.

## 1. Conta de desenvolvedor e perfil
- [ ] Perfil de pagamentos/merchant criado (Google Play perfil de pagamentos existe segundo PRONTIDAO); **declarar estatuto de comerciante até 01/02/2027** (aviso do console) [DONO].
- [ ] Dados do desenvolvedor públicos: nome (Lucas Diogo Franca / Lucksrei), e-mail de suporte marketing@lucksrei.com, [ENDEREÇO DO CONTROLADOR PENDENTE], site https://lucksrei.com/projects/aura/ [VERIFICAR obrigatoriedade de endereço público para contas de organização/individual].
- [ ] Verificação de identidade/telefone/dispositivo do desenvolvedor concluída; se conta pessoal nova, requisito de teste fechado (12+ testadores por 14 dias) [VERIFICAR: depende do tipo e da data de criação da conta].

## 2. Ficha principal (Store listing)
- [ ] Nome do app (título): "AprovaAura: ENEM e Vestibular" (≤30). Descrição curta (≤80) e completa (≤4000): TEXTOS_DAS_LOJAS.md (PT padrão; EN e ES como traduções do listing).
- [ ] Ícone 512×512 PNG (32 bits, ≤1 MB) com a **nova identidade visual aprovada** [DONO fornece arquivo final; não substituir logo aprovada].
- [ ] Gráfico de destaque (feature graphic) 1024×500 JPEG/PNG sem alfa: **não existe no repo** [PENDENTE].
- [ ] Capturas de telefone (mín. 2, máx. 8 por idioma): ver ROTEIRO_SCREENSHOTS.md. Tablet 7"/10": opcional, recomendado.
- [ ] Categoria: Educação. Tags: [VERIFICAR lista do console].
- [ ] Contato: e-mail marketing@lucksrei.com; site; telefone opcional.
- [ ] Idioma padrão: Português (Brasil); adicionar English (en-US) e Español (es-419 ou es-ES) [VERIFICAR].
- [ ] Sem alegações enganosas: não prometer aprovação, não citar Inep/MEC como afiliados, não anunciar IA nem Premium cobrando agora (ver TEXTOS).

## 3. Política de privacidade, exclusão de conta, acesso ao app
- [ ] **URL da política de privacidade**: https://lucksrei.com/projects/aura/privacy/ (responde 200 hoje com a política de 28/09; a nova minuta 2026-12-01 só vale após publicar). Também acessível no app: Perfil → Política de Privacidade [VERIFICAR rótulo].
- [ ] **Exclusão de conta** (Data safety › "Account deletion"): caminho no app **Perfil → Excluir minha conta**; **URL web https://lucksrei.com/projects/aura/data-deletion/** (200 na leitura de 30/11). O nome do app/desenvolvedor na página deve coincidir com o da ficha [VERIFICAR]. Declarar que alguns dados ficam retidos por lei (financeiros anonimizados; logs de acesso 6 meses).
- [ ] **App access** → "All or some functionality is restricted" → instruções: ver INSTRUCOES_REVISORES.md §2. Colar e-mail e senha da conta demo **somente no campo do console** [DONO]. Conta sem admin, e-mail confirmado, sem vínculo de parceiro; manter ativa durante a revisão. Mencionar que login Google exige conta Google real do revisor (alternativa: e-mail/senha demo).
- [ ] Anúncios: **"No, my app does not contain ads"** (nenhum SDK de anúncios; V).

## 4. Público-alvo e conteúdo
- [ ] **Público-alvo**: marcar **13–15, 16–17 e 18+**; **não** marcar "5 e menos", "6–8", "9–12" (app não é para crianças; sem Families Policy). [DONO + advogado]: Política §10 prevê uso por menores de 12 com responsável; resolver essa tensão antes de publicar (decisão pendente, PRONTIDAO §9-A2).
- [ ] "O app atrai crianças?": responder honestamente: foco ENEM/vestibular/concursos; não usa personagens/estética infantil [VERIFICAR com o dono: mascote Aurudo é amigável; avaliar se pode "atrair crianças"].
- [ ] **Classificação de conteúdo (IARC)**, respostas esperadas (confirmar leitura de cada pergunta no console):
  - Categoria: referência/educação/utilitário (não jogo, não rede social).
  - Violência, sexo/nudez, linguagem imprópria, drogas, jogos de azar, medo: **Não** (conteúdo de questões escolares); **[VERIFICAR]** amostra de questões de História/Literatura/Biologia (menções históricas a violência, educação sexual) e responder "Não" ou "sim, referência educativa" conforme o formulário.
  - Interação entre usuários / conteúdo gerado por usuário compartilhado: **Não** (sem chat, sem feed; professores não conversam com alunos).
  - Compartilha localização: **Não**.
  - Compras digitais: **Sim** (assinatura Premium via Play Billing; presente no código mesmo desligada) [VERIFICAR: declarar "Sim" se o AAB contém o fluxo de compra].
  - Acesso irrestrito à internet / navegador: **Não** (links só para páginas próprias).
  - Resultado esperado: baixa classificação (ex.: Livre/Everyone, PEGI 3, ESRB Everyone, ClassInd Livre) [VERIFICAR resultado real].
- [ ] Apps de notícias/saúde/governo/financeiros/COVID: **Não**.

## 5. Declarações do app (App content)
- [ ] Declaração de IA gerada: se o console perguntar sobre conteúdo gerado por IA — o app não gera conteúdo por IA nesta versão (correção de redação **desativada**). **[VERIFICAR]** se há questões/explicações produzidas com IA no banco; se sim, avaliar a política de "AI-generated content" do Play antes de responder.
- [ ] Permissões sensíveis e SMS/chamadas/localização em segundo plano/acesso a todos os arquivos/VpnService/QUERY_ALL_PACKAGES/AccessibilityService: **nenhuma** (V no AndroidManifest).
- [ ] Foreground service, alarmes exatos, full-screen intent, Health Connect, Photo/Video: **não se aplica**.
- [ ] Declaração de Financial features: **não é app financeiro** (assinatura de conteúdo). [VERIFICAR]
- [ ] Conteúdo do governo: **não é app de governo**; ressalva de independência já no texto (não afiliado ao Inep/MEC).
- [ ] Apps de encontro/jogos de azar/saúde/COVID/VPN: não.
- [ ] Conformidade com leis de exportação dos EUA: marcar conforme padrão [VERIFICAR].
- [ ] Declaração "Advertising ID": **não usa** (sem SDK que a use). Se o console avisar de `AD_ID` por dependência, remover/justificar [VERIFICAR no manifesto mesclado].

## 6. Segurança dos dados (Data safety) — campo a campo
Base: INFORMACOES_PRIVACIDADE.md §2–§4. Resposta proposta (confirmar com o dono; sem Premium ativo o item de compras ainda deve ser declarado porque o código de compra está no AAB).

**Visão geral**
| Pergunta | Resposta |
|---|---|
| O app coleta ou compartilha algum dado do usuário exigido? | **Sim** |
| Todos os dados são criptografados em trânsito? | **Sim** (HTTPS para Supabase/Cloudflare; [VERIFICAR] ausência de tráfego em claro) |
| Os usuários podem pedir exclusão dos dados? | **Sim** (no app + URL web) |
| O app segue a política de Families? | **Não se aplica** (sem público infantil) |
| Validação independente de segurança (MASA)? | Não |

**Tipos de dados coletados** (em todos: "Collected" sim; "Shared": ver coluna; "Processed ephemerally": **Não**; obrigatório/opcional na coluna)
| Categoria › Tipo | Coletado | Compartilhado | Obrigatório? | Finalidades |
|---|---|---|---|---|
| Informações pessoais › **Nome** (nome informado/do provedor; nome de usuário vai aqui ou em "Outras informações") | Sim | **Não** (operadores não contam; professor só com consentimento, bloqueado hoje) | Obrigatório | Funcionalidade do app; Gerenciamento de conta |
| Informações pessoais › **Endereço de e-mail** | Sim | Não | Obrigatório | Funcionalidade do app; Gerenciamento de conta; Comunicações do desenvolvedor (e-mails de confirmação/segurança — não marketing, **[VERIFICAR]** se haverá marketing) |
| Informações pessoais › **IDs do usuário** (id da conta; identificador do provedor Google/Apple; hash antifraude) | Sim | Não | Obrigatório | Funcionalidade do app; Gerenciamento de conta; Prevenção de fraude, segurança e conformidade |
| Informações pessoais › **Outras informações** (nome de usuário, objetivo/ano do exame, vínculo com professor) | Sim | Não | Obrigatório (nome de usuário) / opcional (professor, ano) | Funcionalidade do app; Personalização |
| Informações financeiras › **Histórico de compras** (plano, id de transação, datas; sem cartão) | Sim | Não (Google processa a compra; Mercado Pago só na web) | Opcional (só quem assina) | Funcionalidade do app; Gerenciamento de conta |
| Atividade no app › **Interações com o app** (respostas, progresso, favoritos, simulados, sequência, XP) | Sim | Não | Obrigatório (inerente) | Funcionalidade do app; Personalização |
| Atividade no app › **Outro conteúdo gerado pelo usuário** (rascunhos de redação) | Sim | **Não** (IA desativada; ao ativar, passa a **Sim** para provedores de IA) | Opcional | Funcionalidade do app |
| Informações e desempenho do app › **Diagnósticos** (última atividade/plataforma em `user_activity`) | [VERIFICAR] declarar como "Diagnósticos" se confirmado que é coletado | Não | Obrigatório | Funcionalidade do app; Análise [VERIFICAR] |

**Não coletados (marcar "não")**: Localização, Mensagens, Fotos e vídeos, Áudio, Arquivos e documentos, Agenda, Contatos, Histórico de pesquisa/navegação, Informações de saúde e condicionamento, Dispositivo ou outros IDs (sem GAID/Android ID próprio), Falhas (crash logs) e outros dados de desempenho (sem SDK de crash) [VERIFICAR]. Informações financeiras: cartão/banco **não** coletados.

**Compartilhamento:** responder **"Não compartilha dados com terceiros"**. Justificativa: Supabase, Cloudflare, Resend, Apple, Google, Mercado Pago agem como provedores de serviço/processadores em nome do app (exceção do Play); o professor parceiro só recebe dados individuais com consentimento ativo e elegibilidade verificada (hoje nenhum aluno elegível; recurso indisponível) [DONO + advogado confirmam se a exceção "ação iniciada pelo usuário" cobre esse caso quando o recurso existir]. **Ao ativar IA de redação ou compartilhamento com professor, rever esta seção e republicar.**

**Práticas:** política de privacidade URL (§3); exclusão: caminho no app + URL; informar retenções legais.

## 7. Monetização
- [ ] **Perfil de pagamentos** e merchant: [DONO].
- [ ] Declarar que o app tem compras no app/assinaturas (marcar "contains in-app purchases" se o AAB inclui Billing) [VERIFICAR].
- [ ] **Assinaturas** (Monetizar › Produtos › Assinaturas), quando for ativar (coordenar com ativação comercial; com Premium desligado pode-se criar em rascunho e **não ativar**):
  - Produto `aprovaura_premium` (IDs idênticos aos semeados em `supabase/migrations/20261129000100_payment_integrations.sql`; o app lê do servidor).
  - Base plan `monthly`: renovação automática, 1 mês, **R$ 19,90**. Base plan `annual`: renovação automática, 1 ano, **R$ 190,00** (≈20% menos que 12 × R$ 19,90). Moeda BRL; revisar conversões para outros países ou limitar a Brasil [VERIFICAR distribuição].
  - **Sem oferta de teste no Play.** O teste de 72 h é do próprio app (servidor), sem cartão, sem cobrança. Não criar SKU/oferta "free trial".
  - Benefícios (≤ limite do console [VERIFICAR]): questões e simulados, revisão de erros e favoritos, mesma conta no celular e web. **Não listar IA/correção de redação.**
  - Cancelamento: Play Store › Perfil › Pagamentos e assinaturas › Assinaturas. Restaurar compras: botão no paywall e em Minha assinatura (V no código).
  - Período de carência/retenção, RTDN: **sem RTDN** por decisão (conciliação periódica cobre; agendamento ainda inexistente, PRONTIDAO §9-F) [DONO decide].
  - Conta de teste de licença (License testers) e **compra de teste com 2ª conta** [DONO].
- [ ] Preço no paywall: anual sempre como total (R$ 190,00/ano) e com link do Subscription Center (V no desenho; reconfirmar com build final).
- [ ] Web/Mercado Pago/Pix: **não** oferecer link de pagamento externo dentro do app Android (Play exige Billing para bens digitais) [VERIFICAR a UI do build].

## 8. Testes e trilhas
- [ ] Trilha **Teste interno**: enviar AAB assinado (upload key/Play App Signing [DONO]); testadores internos por e-mail; testar login Google (SHA-1/SHA-256 do Play App Signing no Cloud Console/Supabase [VERIFICAR config do OAuth Android]), cadastro, recuperação, exclusão de conta, onboarding, simulados.
- [ ] Teste fechado (se exigido por conta nova), depois **Produção** com liberação gradual (ex.: 10–20% → 100%).
- [ ] **Pré-lançamento (pre-launch report)**: rodar e ler; conta demo necessária para o robô [DONO fornece credenciais no campo do console].
- [ ] `min_version_*` e fluxo de atualização obrigatória: coordenar com ativação comercial.
- [ ] Versão: `versionCode 11` / `versionName 1.2.0` [VERIFICAR; cada upload exige código maior]. Notas da versão: NOTAS_DA_VERSAO.md (≤500 por idioma).

## 9. Ordem sugerida (sem ativar cobrança)
1. Publicar Termos/Política (depende do endereço) → 2. Conta demo → 3. Data safety, IARC, público-alvo, acesso, exclusão → 4. Ficha + capturas + feature graphic → 5. AAB no teste interno → 6. Testar login Google/Apple (via web), exclusão, senha → 7. Revisar pre-launch → 8. Produção gradual. Assinaturas: só na ativação comercial (autorização do dono).

## 10. Lacunas desta revisão
- Capturas e feature graphic inexistentes na nova identidade; acervo antigo (08/10) mostra IA de redação, **não usar** (ROTEIRO_SCREENSHOTS).
- Não há como o revisor do Play ver o paywall com a flag desligada em build de loja: a entrada de teste só existe com `--dart-define=BILLING_TEST_ENTRY=true` (ver INSTRUCOES_REVISORES §4).
- Termos 404; Política nova não publicada; endereço pendente.
- Resposta de Data safety para "Diagnósticos" e para marketing por e-mail depende de confirmar o que é coletado.
- Texto de menores (<12) pendente de advogado.
