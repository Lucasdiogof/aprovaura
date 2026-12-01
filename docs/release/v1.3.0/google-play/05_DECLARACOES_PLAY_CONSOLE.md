# 05 — Declarações do Play Console (Conteúdo do app)

> Versão 1.3.0 comercial, público ADULTO (decisão do dono; não reaberta). Base: AndroidManifest, `pubspec.yaml`, `docs/release/CHECKLIST_GOOGLE_PLAY_CONSOLE.md` §3–§5, 03 e 04. Rótulos do console mudam: [CONFIRMAR a redação exata de cada pergunta ao preencher].

## 1. Público-alvo e conteúdo
| Campo | Resposta | Nota |
|---|---|---|
| Faixas etárias de destino | **Somente 18 anos ou mais** | Não marcar nenhuma faixa menor. Alinha Termos/Política (07). O app não verifica idade; o aceite dos Termos declara 18+ [CONFIRMAR que a tela de cadastro/aceite diga 18+; hoje o texto de aceite foi escrito antes desta decisão — ajuste de UI fora deste pacote] |
| O app atrai crianças inadvertidamente? | Não | Conteúdo de estudo para exames; mascote Aurudo é amigável mas o foco é adulto [CONFIRMAR leitura do console] |
| Programa Famílias | Não se aplica | — |
| Publicado na faixa atual: ficha atual do app | Já existente em produção (1.2.0) | Se o console tinha faixas menores marcadas, a mudança para 18+ exige reenvio da declaração |

## 2. Classificação de conteúdo (IARC), campo a campo
Categoria do questionário: **Referência, notícias ou educação** (não jogo, não rede social, não "utilitário/produtividade" puro) [CONFIRMAR nome da opção].
| Pergunta IARC | Resposta | Por quê |
|---|---|---|
| Violência (realista/fantasia/sangue) | Não | Questões escolares; menções históricas são texto educativo [CONFIRMAR amostra de História/Literatura] |
| Sexualidade e nudez | Não | — |
| Linguagem imprópria | Não | — |
| Substância controlada (drogas, álcool, tabaco) | Não (referência educativa em Biologia/Química não é promoção) | — |
| Jogos de azar simulados/real | Não | Sem apostas |
| Medo/horror | Não | — |
| Interação entre usuários / conteúdo gerado por usuário visível a outros | **Não** | Sem chat nem feed; redações são privadas; professor não conversa com aluno |
| Compartilha localização do usuário | Não | Sem permissão de localização |
| Compras digitais | **Sim** | Assinatura Premium via Play Billing |
| Acesso irrestrito à internet / navegador | Não | Links só para páginas próprias |
| Conteúdo gerado por IA | Sim, se o questionário perguntar (correção de redação) [CONFIRMAR] | Ver §4 |
Resultado esperado: classificação baixa (Livre/Everyone/PEGI 3/ClassInd Livre) [CONFIRMAR resultado real]. O público-alvo adulto é declaração separada e não depende da classificação.

## 3. Anúncios e acesso
- **Anúncios**: "Não, meu app não contém anúncios" (sem SDK de anúncios; sem AD_ID).
- **Advertising ID**: "Não usa". Conferir o manifesto mesclado do AAB final: se `com.google.android.gms.permission.AD_ID` aparecer, remover ou justificar [CONFIRMAR].
- **Acesso ao app**: "Todas ou algumas funcionalidades restritas" > instruções em 06 (conta de revisão com Premium). Senha só no campo do console.

## 4. IA gerada / conteúdo gerado (política de IA do Google Play)
- O app tem uma função de **IA generativa**: correção de redação (nota estimada e comentários), apenas sob solicitação do usuário, 3 por dia, sem chatbot e sem geração de imagem/áudio.
- Declaração: marcar "o app inclui recursos de IA generativa" se o formulário existir [CONFIRMAR]. Descrição para o campo livre: "Correção de redação por IA: o texto escrito pelo usuário é analisado e devolve nota estimada (0–200 por competência) e comentários. Não é conteúdo para outros usuários; não há conversa livre."
- Política Play de IA: exige mecanismo para o usuário **sinalizar conteúdo gerado ofensivo/impróprio** dentro do app e uso de relatos para moderação [CONFIRMAR se existe botão "reportar" na tela de correção; se não existir, é uma LACUNA de produto a decidir com o coordenador antes de publicar — saída: Perfil > suporte por e-mail marketing@lucksrei.com é insuficiente se o Play exigir fluxo no app].
- O texto da redação sai para provedores de IA (04). Aviso na tela de redação/política: [CONFIRMAR existência do aviso no app].

## 5. Permissões
| Permissão (APK final, conferida em RELEASE_CANDIDATO) | Uso | Declaração |
|---|---|---|
| `INTERNET` | Supabase | Normal; nada a declarar |
| `com.android.vending.BILLING` | Assinaturas Play Billing (biblioteca 9.1.0 via `in_app_purchase_android`) | Provavelmente JÁ estava na 1.2.0 (o plugin `in_app_purchase` consta no commit 508dfbb) [CONFIRMAR com `aapt2 dump permissions` no AAB 11 e no 12; ver 08]; normal; sem formulário |
| `ACCESS_NETWORK_STATE` | Plugin de rede | Normal |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Vêm do `flutter_secure_storage`; o app não usa biometria | Sem formulário; removíveis com `tools:node="remove"` se o Play questionar [CONFIRMAR no AAB final] |
Permissões sensíveis (SMS, chamadas, localização, câmera, microfone, arquivos amplos, QUERY_ALL_PACKAGES, VPN, Acessibilidade): **nenhuma**. Serviço em primeiro plano, alarme exato, full-screen intent, Health Connect: não se aplica.

## 6. Declarações financeiras e de monetização
- **Recursos financeiros** (Financial features): "Meu app não oferece recursos financeiros" (assinatura de conteúdo educativo não é app financeiro) [CONFIRMAR].
- **Assinaturas recorrentes**: informações exigidas (preço, renovação automática, cancelamento) estão na ficha (01) e no paywall; link de cancelamento: Play Store > Pagamentos e assinaturas. Sem "Free Trial" no nome de SKU (03).
- **Compras no app**: marcar "contém compras no app" (ficha mostrará "Contém compras no app").
- **Perfil de pagamentos / status de comerciante**: aviso do console para declarar o estatuto de comerciante até 01/02/2027 [DONO] (09).
- **Pagamento externo**: o app Android não mostra link de Pix/Mercado Pago; qualquer cobrança digital passa pelo Play Billing. Mercado Pago existe só no app web [CONFIRMAR UI do build final].
- **Programa de parceiros**: comissão a professores é relação comercial fora da loja; não compra de bens digitais em app; não altera o preço pago pelo aluno.

## 7. Demais declarações do formulário "Conteúdo do app"
- Política de privacidade: https://lucksrei.com/projects/aura/privacy/ (precisa estar publicada na versão nova; 07/09).
- Exclusão de conta: caminho no app (Perfil > Excluir minha conta) + URL https://lucksrei.com/projects/aura/data-deletion/.
- App de governo: Não (ressalva de independência no texto). Notícias: Não. COVID/saúde: Não. Encontros, jogos de azar, VPN: Não. Apps financeiros: Não.
- Conformidade de exportação EUA: responder conforme padrão [CONFIRMAR].
- Categoria: Educação. Contato: marketing@lucksrei.com · https://lucksrei.com/projects/aura/ · endereço público do desenvolvedor: `[ENDEREÇO DO CONTROLADOR — PENDENTE]` [DONO; o Play pode exigir endereço para contas de organização/comerciante].
- Segurança dos dados: ver 04.
