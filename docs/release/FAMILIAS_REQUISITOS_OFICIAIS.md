> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Aprovaura: requisitos oficiais para menores, famílias e consentimento parental

> Data da pesquisa: 01/12/2026. Pesquisa em fontes oficiais. **Não é parecer jurídico e não houve revisão por advogado.** Tudo que depende de interpretação está marcado. Legenda de natureza de cada item: **[LEI]** obrigação legal; **[CONTRATO]** termos de desenvolvedor/API; **[LOJA]** política da loja; **[REC]** recomendação nossa. `[NÃO CONFIRMADO]` = não achado ou não lido no texto oficial integral.

## 0. Contexto e premissas

- Países/territórios de distribuição: **não estão documentados** nos arquivos lidos (`TEXTOS_DAS_LOJAS.md`, `INFORMACOES_PRIVACIDADE.md`, `PENDENCIAS_EXTERNAS.md`, `05_DECLARACOES_PLAY_CONSOLE.md`). O checklist da App Store diz só "Brasil (e outros países se desejado)"; a ficha Play tem texto em espanhol. **[NÃO CONFIRMADO]**: Brasil é tratado como principal; EUA, UE/EEE e demais são hipótese (seções 5 e 6 condicionais). Ação do dono: confirmar/limitar territórios em Play Console e App Store Connect (limitar ao Brasil reduz muito a superfície jurídica).
- **Inconsistência interna a corrigir:** `05_DECLARACOES_PLAY_CONSOLE.md` §1 diz "somente 18+", e `INFORMACOES_PRIVACIDADE.md` §5 diz "13+, sem restrição a 18+". Decisão definitiva do dono: uso por todas as idades. O doc 05 deve ser reescrito (seção 6).
- Princípios do dono (definitivos): uso por todas as idades; sem público infantil (≤5) declarado nas lojas, sem proibir uso autorizado; distinguir público-alvo declarado × classificação indicativa × idade permitida × autorização do responsável; professor com duas autorizações separadas e revogáveis (usar o app / compartilhar dados acadêmicos); métodos gratuitos e proporcionais; sem simular conformidade.

## 1. Resumo executivo e decisão recomendada

**Veredito sobre a proposta provisória: VALIDADA COM UM AJUSTE DE FUNDAMENTO e uma ressalva grande.**

| Faixa | Proposta do dono | O que a fonte oficial realmente exige | Decisão recomendada |
|---|---|---|---|
| < 12 anos (criança, ECA art. 2º) | consentimento específico LGPD art. 14 | **[LEI]** LGPD art. 14 §1: consentimento específico e em destaque de ao menos um dos pais/responsável; §5: esforços razoáveis, consideradas as tecnologias disponíveis | **Manter.** Portão parental obrigatório antes de qualquer tratamento |
| 12–15 | "vinculação a responsável por ECA Digital" | **Não encontrei obrigação legal.** O art. 24 da Lei 15.211 (vincular contas até 16 anos a conta de responsável) está no Capítulo IX "Das Redes Sociais". O Aprovaura não é rede social (sem chat, feed ou interação entre usuários, conforme doc 05). Para adolescentes a LGPD admite as bases dos arts. 7º e 11 com melhor interesse (Enunciado CD/ANPD 1/2023) | **Manter o portão parental como [REC], não como [LEI]**: fundamentos de prudência (melhor interesse, capacidade civil para contratar assinatura [NÃO CONFIRMADO: Código Civil não lido], expectativa das lojas). Não chamar de "exigência do ECA Digital" em textos públicos |
| 16–17 | sem portão de uso; compartilhamento com professor exige responsável | Nada exige portão de uso. Compartilhamento com professor é tratamento a justificar pelo melhor interesse | **Manter.** Compartilhamento com professor depende de autorização do responsável para < 18 **[REC]** |
| ≥ 18 | livre | — | Livre |

**Método recomendado (validado):** data de nascimento neutra, com entrada livre (não limitada a anos de adulto) + e-mail do responsável com link de uso único (7 dias) + declaração de ser maior de 18 e responsável + registro (versão do texto, data, método, hash de IP opcional) + revogação/exclusão pelo mesmo link. Sinais de idade das plataformas (Play Age Signals, Apple Declared Age Range) como camada adicional.

**Ressalvas honestas (detalhe na seção 5):**
1. O método é **esforço razoável gratuito, não prova de que o signatário é adulto**. E-mail diferente não basta como prova (premissa do dono, correta). O texto da LGPD pede "esforços razoáveis, consideradas as tecnologias disponíveis", não prova forte. Documentar isso, sem prometer "verificação".
2. **Play Age Signals passa a ser obrigatório no Brasil a partir de janeiro de 2027** (lado Google). O app deve ser capaz de receber o sinal, ao menos como camada adicional. Para apps de baixo risco, o guia preliminar da ANPD (minuta) cita receber o sinal de idade das lojas como mecanismo adequado.
3. Se houver distribuição nos EUA com usuário < 13 identificado, COPPA exige consentimento parental verificável. E-mail plus só vale se a informação da criança não for divulgada a terceiros, e **compartilhar com professor é divulgação**. Sem método gratuito que cubra isso, a limitação deve ser documentada e o compartilhamento com professor para < 13 fora do Brasil deve ficar bloqueado.
4. Enquadramento no ECA Digital: um app educacional geral voltado a estudantes tem alta chance de se enquadrar em "acesso provável" por adolescentes (público de ENEM). Tratar como **dentro do âmbito [REC conservadora]**, mas com obrigações de baixo risco (seção 3.4). Confirmar com advogado.

## 2. Lojas

### 2.1 Google Play

| Tema | O que a fonte diz (paráfrase) | Natureza | Aplicação ao Aprovaura |
|---|---|---|---|
| Público-alvo e conteúdo | A política Families vale quando um dos públicos-alvo é criança. As faixas declaradas devem ser precisas, e imagens ou termos infantis podem pesar mesmo com faixas mais velhas. Marcar várias faixas só se o app for de fato adequado a todas. Apps com público misto devem usar tela de idade neutra. URL: https://support.google.com/googleplay/android-developer/answer/9893335 | **[LOJA]** | Declarar faixas **13–15, 16–17, 18+**. Não marcar "5 ou menos", "6–8", "9–12". Revisar o mascote Aurudo e textos para não parecer "apelo infantil". Não entrar no Programa Famílias |
| Se o público inclui crianças | Exige conteúdo adequado, declarações exatas (Público-alvo, Data Safety, IARC), SDKs certificados para apps só infantis, ou tela de idade neutra com SDKs não certificados fora do alcance de crianças em apps de público misto (mesma URL) | **[LOJA]** | Como não declaramos criança como público, Families não se aplica. **Risco:** se a autorização parental permite < 13, o Google pode ver "criança no público real". Mitigação: manter declaração 13+ e política de privacidade que diz que < 12 só com autorização do responsável; não coletar nada de < 12 antes dela. Confirmar tolerância com suporte do Play **[NÃO CONFIRMADO]** |
| Data Safety e menores | A mesma política exige divulgar dados de crianças coletados, inclusive via SDKs. Regras específicas do formulário para menores: **[NÃO CONFIRMADO]** (página de Data Safety não lida) | **[LOJA]** | Declarar data de nascimento/faixa, e-mail do responsável, registro de autorização como dados coletados, finalidade "gerenciamento de conta/conformidade" |
| AI-Generated Content | Cobre conteúdo gerado por IA em resposta a prompts do usuário (exemplos: chatbots, imagem/vídeo). Exige impedir conteúdo restrito e **oferecer denúncia/sinalização dentro do app**. Não cita explicitamente ferramenta de feedback de redação. URL: https://support.google.com/googleplay/android-developer/answer/13985936 | **[LOJA]** | Aplicabilidade à correção de redação por IA **[NÃO CONFIRMADO]**. Por prudência, incluir botão "Reportar problema na correção" no app antes de ativar IA |
| Exclusão de conta | Apps com criação de conta devem ter caminho de exclusão no app **e** link web, e declarar retenção. URL: https://support.google.com/googleplay/android-developer/answer/13327111 | **[LOJA]** | Já implementado (Perfil > Excluir minha conta; página web). Manter o link no Play Console. A revogação/exclusão pelo link do responsável deve ter a mesma rota |
| Play Age Signals API | API em beta. Retorna `ageLower`/`ageUpper` (faixa, ex.: 13–15; 18+ sem limite superior), `installId`, data de aprovação de mudança significativa e origem da faixa. Status SHARED / NOT_SHARED / VERIFICATION_REQUIRED. Fora de regiões obrigatórias, depende de o usuário/responsável escolher compartilhar. **Brasil: retorno obrigatório a partir de janeiro de 2027.** Sem dados coletados pela biblioteca cliente; sem custo declarado (**gratuita: [NÃO CONFIRMADO] explicitamente**, a página não menciona preço). Uso só para experiências adequadas à idade e conformidade, **proibido para publicidade, marketing, perfilamento, analytics**; só o app que pediu pode usar. URLs: https://developer.android.com/google/play/age-signals/overview , https://developer.android.com/google/play/age-signals/request-age-signals , https://developer.android.com/distribute/age-appropriate-experiences/regional-protections | **[CONTRATO]** (termos da API) e **[LOJA]** | Usar só como sinal de apoio ao portão (nunca para analytics). Não depende dele (usuário pode não compartilhar). Preparar integração antes de jan/2027 |
| Brasil / ECA Digital na Play | Desenvolvedores de apps voltados a crianças e adolescentes, ou de acesso provável por eles, devem obter faixa etária das lojas. Apps 18+ bloqueados a menores. Pode ser preciso reenviar o questionário IARC. URL: https://support.google.com/googleplay/android-developer/answer/6223646 | **[LOJA]** (espelha a lei) | Reenviar questionário IARC conferindo ClassInd; sem loot boxes no app |

### 2.2 Apple App Store

| Tema | O que a fonte diz (paráfrase) | Natureza | Aplicação |
|---|---|---|---|
| 1.3 Kids Category | Regras para a categoria infantil: sem links externos/compras sem portão parental, sem analytics/anúncios de terceiros com dados identificáveis. URL: https://developer.apple.com/app-store/review/guidelines/ | **[LOJA]** (só se optar pela categoria) | **Não entrar** na Kids Category (decisão do dono). Evitar "For Kids" em metadados e não sugerir que crianças são o público principal (2.3.8, 5.1.4) |
| 5.1.4 Crianças | Cuidar de dados de crianças; cumprir COPPA/GDPR; pode pedir data de nascimento ou contato dos pais só para cumprir essas leis, mantendo funcionalidade independente da idade; portão parental não substitui consentimento parental | **[LOJA]** | Nosso portão de data de nascimento é permitido para esse fim. Não deixar o recurso "só para adultos" quebrar a funcionalidade básica |
| 5.1.1(i)(ii)(iii) | Política de privacidade no app e na ficha, com retenção e exclusão; consentimento antes de coletar dados; minimização | **[LOJA]** | Texto da política e fluxo devem coincidir. Coletar só data de nascimento (ou faixa) e e-mail do responsável |
| 5.1.1(v) | Se há criação de conta, deve haver exclusão no app; não exigir dados desnecessários | **[LOJA]** | Já atendido; manter |
| 4.8 Login | Se o login principal for social (Google), oferecer equivalente com coleta limitada (Sign in with Apple). Exceção para apps educacionais que exigem conta existente | **[LOJA]** | Login Apple já existe (doc de memória); manter |
| 5.1.2(i) / 1.2 IA | Divulgar e obter permissão explícita antes de compartilhar dados pessoais com **IA de terceiros**; "AI content creation apps" entram nas regras de UGC | **[LOJA]** | Hoje IA desligada. Ao ativar: consentimento explícito para envio da redação, política atualizada |
| Declared Age Range API | API para pedir faixa etária, com consentimento do usuário/responsável. Retorna faixa/categoria conforme a lei da região, método de aferição, se há controles parentais, e elegibilidade a recursos regulatórios (iOS 26.2+: checagem regional; 26.4: `requiredRegulatoryFeatures`; 26.5: valor único `confirmed`). **Disponível mundialmente.** **Sem custo mencionado ([NÃO CONFIRMADO] explicitamente).** Em regiões com exigência legal o desenvolvedor deve usar; fora, é opcional. URLs: https://developer.apple.com/support/age-assurance/ , https://developer.apple.com/news/?id=f5zj08ey | **[LOJA]** + dependência legal da região | Brasil: Apple diz que o desenvolvedor pode usar a API para obter categoria etária (somente se usuário/responsável aceitar). Forum de desenvolvedores relata `isEligibleForAgeFeatures` falso no Brasil (não oficial). Tratar como camada opcional e tolerar ausência |
| Brasil na Apple | Desde 24/02/2026 a Apple bloqueia download de apps 18+ por usuários não confirmados como adultos no Brasil, Austrália e Singapura. Contas Apple de menores de 18 no Brasil exigem Family Sharing (https://support.apple.com/en-us/126783) | **[LOJA]** | Classificação etária do app deve ficar **abaixo de 18+**, senão perde menores. Responder questionário de idade com precisão |
| Texas / Utah / Louisiana | Utah (novas contas, 06/05/2026) e Louisiana (01/07/2026): categorias de idade compartilhadas via API. Texas: **[NÃO CONFIRMADO]** na fonte Apple lida | **[LEI estadual, dirigida às lojas]** | Só relevante se distribuir nos EUA |
| Classificação etária × público-alvo | Rating da Apple reflete conteúdo sensível, não define quem pode usar. 13+ permite que responsável autorize < 13 via Screen Time | **[LOJA]** | Escolher rating pelo conteúdo (provável 4+/9+); não escolher 13+ ou 16+ para "filtrar" público |

## 3. Brasil

### 3.1 LGPD art. 14 (Lei 13.709/2018, texto planalto.gov.br)
URL: https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm . Natureza: **[LEI]**.
- Caput: dados de crianças **e adolescentes** são tratados em seu **melhor interesse**.
- §1: dados de **crianças** exigem consentimento **específico e em destaque** de ao menos um dos pais ou do responsável legal. Criança é < 12 anos (ECA art. 2º; texto do ECA não relido nesta pesquisa).
- §2: manter públicos tipos de dados, uso e como exercer direitos do art. 18.
- §3: exceção: coleta sem consentimento só se necessária para contatar os pais (uso único, sem armazenamento) ou para proteção da criança, e nunca repassada a terceiro sem consentimento. **Efeito prático:** o e-mail do responsável coletado do menor para pedir autorização pode ser usado uma vez e não ficar armazenado antes da autorização. Se guardarmos o e-mail do responsável (para revogação, prova), isso só vale **depois** do consentimento. Se o responsável não responder em 7 dias: **descartar o e-mail e a conta pendente**.
- §4: não condicionar participação a dados além do estritamente necessário.
- §5: "todos os esforços razoáveis" para verificar que o consentimento veio do responsável, "consideradas as tecnologias disponíveis".
- §6: informação simples, clara e acessível, adequada ao entendimento da criança (textos de linguagem simples para menores).

### 3.2 Enunciado CD/ANPD nº 1/2023
URL: https://www.gov.br/anpd/pt-br/assuntos/noticias/anpd-divulga-enunciado-sobre-o-tratamento-de-dados-pessoais-de-criancas-e-adolescentes e https://bibliotecadigital.mj.gov.br/handle/1/10215 . **[LEI/regulamentação, posição da autoridade]**: dados de crianças e adolescentes podem ser tratados com qualquer base dos arts. 7º ou 11, **desde que o melhor interesse prevaleça**, avaliado no caso concreto. Consequência: o consentimento do responsável é a base natural para criança, mas para adolescentes outras bases (execução de contrato, legítimo interesse com teste de balanceamento documentado) são possíveis. O compartilhamento com o professor é o ponto mais sensível; manter consentimento específico. Texto integral não relido do Diário Oficial; há uma versão de guia com transcrição divergente ("art. 14" no lugar de "art. 11") **[NÃO CONFIRMADO o texto formal]**. Guia/estudos preliminares da ANPD sobre consentimento de criança: **[NÃO CONFIRMADO]** (não lidos).

### 3.3 ECA Digital (Lei 15.211/2025)
URL: https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm . Natureza: **[LEI]**.
- **Vigência:** 17/03/2026 (art. 41-A, redação da Lei 15.352/2026). **Decreto regulamentador 12.880/2026** de 18/03/2026. A ANPD é quem regulamenta e fiscaliza (decreto; https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english).
- **Âmbito (art. 1º, parágrafo único):** produtos/serviços de TI direcionados a crianças e adolescentes **ou de acesso provável por eles** (probabilidade de uso e atratividade, facilidade de acesso, risco relevante). Vale para fornecedores no Brasil ou no exterior.
- **Melhor interesse e padrões protetivos (arts. 3º, 5º, 7º):** configurações de privacidade mais protetoras por padrão.
- **Verificação de idade (art. 9º, §1º):** a vedação à autodeclaração vale para **serviços com conteúdo impróprio, inadequado ou proibido** para menores de 18. O guia orientativo (minuta) da ANPD confirma que a obrigação não incide de modo uniforme: verificação obrigatória só para conteúdo/serviço **proibido**; para "impróprio" aplicam-se classificação indicativa, supervisão parental e segurança por padrão. O Aprovaura é conteúdo educacional livre: **não há vedação de autodeclaração para ele**, mas a autodeclaração é "não confiável" e não pode ser a única barreira em contexto de maior risco.
- **Guia ANPD "Mecanismos de aferição de idade" (MINUTA, consulta de maio/2026; versão definitiva [NÃO CONFIRMADO] publicada):** classifica **"plataformas de conteúdo educacional e cultural"** como **baixo risco**, cuja aferição deve ter mínimo impacto em privacidade, com exemplos "receber sinal de idade das lojas" e "credenciais verificáveis", priorizando minimização de dados e menos fricção. Risco moderado inclui interação entre usuários, dados sensíveis, IA generativa de uso geral. Fonte: minuta SEI 00261.003182/2026-47, https://www.gov.br/mj/pt-br/assuntos/noticias/eca-digital-impulsiona-debate-sobre-credenciais-verificaveis-para-protecao-on-line-de-criancas-e-adolescentes/GuiaOrientativoMecanismosdeAferiodeIdade.pdf e https://www.gov.br/anpd/pt-br/assuntos/eca-digital/mecanismos-confiaveis-de-afericao-de-idade-orientacoes-preliminares.pdf . **Conclusão [REC]: o app é de baixo risco desde que não tenha chat/feed e que a correção por IA seja específica de redação (não IA generativa de uso geral); essa premissa deve ser reavaliada ao ativar IA e o compartilhamento com professores.**
- **Lojas/SO (art. 12):** devem fornecer sinal de idade ao desenvolvedor por API que preserve privacidade. Downloads por menores dependem de consentimento informado dos responsáveis, silêncio não vale. Dados de aferição só para essa finalidade (art. 13). **Isto obriga as lojas, não nós**, mas o sinal chega ao app (Play Age Signals obrigatório no Brasil em jan/2027).
- **Vinculação de contas ≤16 anos (art. 24):** está no Capítulo IX **"Das Redes Sociais"**. **Não se aplica ao Aprovaura enquanto o app não for rede social.** (Atenção: se algum dia houver chat, feed, ranking público entre alunos ou comunidade, reavaliar.)
- **Publicidade e perfilamento (arts. 22 e 26):** vedado perfilamento para publicidade direcionada a crianças e adolescentes. **Aprovaura não tem anúncios**; manter assim para menores e não usar dados de menores para marketing/analytics (inclusive o sinal da Play Age Signals).
- **Loot boxes (art. 20):** vedadas em jogos voltados ou de acesso provável por menores. Aprovaura: sem caixas de recompensa; confirmar que nenhuma mecânica gamificada de sorteio/recompensa paga existe **[CONFIRMAR no produto]**.
- **Sanções (art. 35):** advertência com prazo de até 30 dias, multa de até 10% do faturamento do grupo no Brasil (ou R$ 10 a R$ 1.000 por usuário cadastrado, teto R$ 50 milhões por infração), suspensão e proibição (estas por via judicial).
- **Cronograma ANPD (https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english):** etapa II a partir de ago/2026 (diretrizes definitivas, adaptação até nov/2026) e fiscalização focada em aferição de idade a partir de jan/2027. Isso coincide com a obrigatoriedade do Play Age Signals no Brasil.
- Pergunta em aberto: se a ANPD publicou o guia definitivo após a minuta e se a classificação "educacional = baixo risco" foi mantida: **[NÃO CONFIRMADO]**. Verificar no site da ANPD antes do lançamento.

### 3.4 Obrigações do Aprovaura sob o ECA Digital (baixo risco, [REC])
Melhor interesse e privacidade por padrão para menores; sem anúncios/perfilamento; sem loot boxes; informações claras sobre riscos e medidas (art. 16); canal de contestação da idade/autorização (decreto art. 27, conforme guia); receber o sinal de idade das lojas quando disponível.

## 4. Outros regimes (condicionais: só se houver distribuição fora do Brasil, [NÃO CONFIRMADO])

| Regime | Aplicação | Natureza | O que fazer |
|---|---|---|---|
| **COPPA** (16 CFR 312; FTC) | Aplica-se a serviço dirigido a < 13 **ou com conhecimento real** de que o usuário é < 13. Serviço de público geral não precisa perguntar idade, mas **ao coletar data de nascimento passa a ter conhecimento real** (FAQs A.12, D.4, H.1, H.3). Tela de idade neutra: entrada livre, sem incentivar mentir (FAQ D.7). Fonte: https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions e https://www.ecfr.gov/current/title-16/chapter-I/subchapter-C/part-312 | **[LEI]** (EUA) | Se disponível nos EUA e a faixa < 13 for identificada: consentimento parental verificável (§312.5(b)). Métodos listados: formulário assinado, transação de pagamento, telefone, vídeo, checagem de documento, perguntas de conhecimento, foto de documento com reconhecimento facial, **e-mail plus** e **mensagem de texto plus**. E-mail plus só se a informação da criança **não for divulgada a terceiros** e exige etapa de confirmação adicional (por exemplo e-mail de confirmação ou contato postal/telefone) e aviso de direito de revogação. Custo de e-mail plus: sem custo de licença; custo operacional de e-mail transacional [NÃO CONFIRMADO valor]. **Limitação:** compartilhamento com professor = divulgação a terceiro, e o uso de processadores de IA precisa ser tratado como suporte a operações internas **[parecer jurídico]**. Opção segura: bloquear < 13 fora do Brasil ou geobloquear EUA |
| **GDPR art. 8** | Se o app for oferecido a titulares na UE/EEE e usar consentimento: criança abaixo de 16 anos (cada Estado pode reduzir até 13) exige consentimento do responsável, com esforços razoáveis de verificação (https://eur-lex.europa.eu/legal-content/PT/TXT/?uri=CELEX:32016R0679). Conferi pelo resumo do texto, a página não carregou (reconfirmar). Lista por Estado: **[NÃO CONFIRMADO]** | **[LEI]** (UE) | Só relevante se houver distribuição na UE/EEE. Fora do escopo se limitado ao Brasil |
| **DSA / diretrizes de proteção de menores** | **[NÃO CONFIRMADO]**; não pesquisado | — | Irrelevante sem distribuição na UE |
| **Login social, Google** | Contas Google de menores abaixo da idade mínima do país exigem consentimento e supervisão dos pais (Family Link); pais controlam acesso de apps de terceiros à conta da criança. Mínimo no Brasil: **[NÃO CONFIRMADO]** (fonte genérica "13 ou idade aplicável"). https://support.google.com/families/answer/7103338 | **[CONTRATO/POLÍTICA do provedor]** | Login Google por menor supervisionado pode ser bloqueado pelo responsável; não é prova de idade nem de autorização para o nosso app |
| **Login social, Apple** | No Brasil, conta Apple de < 18 exige Family Sharing e consentimento dos pais (https://support.apple.com/en-us/126783). Comportamento do Sign in with Apple para contas gerenciadas de crianças: **[NÃO CONFIRMADO]** | **[POLÍTICA do provedor]** | Nenhum login social substitui a autorização parental própria do Aprovaura |

## 5. Métodos gratuitos de aferição de idade e consentimento: prós e contras

| Método | Custo | Prós | Contras | Parecer |
|---|---|---|---|---|
| Data de nascimento neutra (autodeclaração) | Grátis | Mínima coleta; aceito como primeira etapa pela Apple (5.1.4), pela FTC (tela neutra) e pelo decreto (primeira etapa) | Sem evidência; menor pode mentir. A ANPD o considera pouco confiável para risco maior | **Usar** como triagem; entrada livre (dia/mês/ano), sem texto que incentive a mentir; guardar só a faixa/derivado se possível; não permitir voltar e trocar a data sem consequência (cookie/flag) |
| E-mail do responsável + link único + declaração de maior de 18 e responsável ("e-mail plus") | Grátis (e-mail transacional) | Proporcional; método reconhecido pela FTC desde que sem divulgação a terceiros; registra a manifestação específica; permite revogação pelo mesmo link | Não prova que o respondente é adulto, nem identidade; um menor pode usar o próprio e-mail secundário | **Usar como método principal** para < 12 (LGPD §5, esforço razoável) e para a autorização opcional/recomendada de 12–15. **Mitigações gratuitas:** link de uso único e expiração de 7 dias; confirmação em duas etapas (link, depois e-mail de confirmação com opção de revogar, que atende a exigência "plus"); bloquear o mesmo e-mail do responsável igual ao do menor; limitar contas por e-mail de responsável; registrar versão do texto/data/método/hash de IP opcional. **Declarar publicamente a limitação** |
| Sinal da plataforma (Play Age Signals / Apple Declared Age Range) | Grátis (custo não declarado) | Baseado em verificação da própria loja; privado (faixa, não data); alinhado ao ECA Digital e ao guia ANPD (baixo risco) | Só quando o usuário/responsável compartilha (exceto Brasil na Play em jan/2027); ausência não prova nada; uso restrito (sem analytics/marketing); instabilidade relatada na API da Apple no Brasil | **Usar como camada adicional**: se faixa < 12, abrir portão parental; se faixa ≥ 18, dispensar portão. Nunca usar para decidir "é adulto" se conflitar sem contestação (o decreto prevê direito de contestar) |
| Cartão de crédito ou microtransação | Pago | Aceito pela FTC (transação) | Custo/estorno; exclui famílias sem cartão; coleta financeira | **Descartar** |
| Documento oficial ou biometria (selfie, estimativa facial) | Pago/complexo | Alto grau de confiança | Coleta excessiva para app de baixo risco; contraria minimização e a orientação de menor impacto no guia ANPD | **Descartar** |
| Confirmação pela compra na loja (Family Sharing / Ask to Buy / Family Link) | Grátis (já existe) | Controle parental da loja já aprovado pelos responsáveis | Só vale para quem compra Premium; não cobre uso gratuito | **Sinal complementar** (informar na política) |

**Observação importante:** se a estimativa de risco mudar (chat, feed, IA geral), pode ser necessário método mais forte; sem método gratuito que o atenda, documentar a limitação e restringir o recurso (não simular conformidade).

## 6. Estrutura recomendada do fluxo

1. Cadastro: pedir só data de nascimento neutra (ou faixa derivada) e e-mail. Nenhum dado além do necessário antes da autorização.
2. **< 12:** tratamento pausado até a autorização. Coletar só o e-mail do responsável para envio único (LGPD art. 14 §3); sem cadastro completo, sem analytics, sem IA. Se não houver resposta em 7 dias, apagar tudo.
3. **12–15 [REC]:** mesmo fluxo de autorização, com texto adaptado ao adolescente. Registrar claramente que é medida do app, não exigência do ECA Digital. Decisão do dono poder reduzir o rigor aqui (risco jurídico é menor).
4. **16–17:** uso livre.
5. **Professor (qualquer idade, quando o recurso for ativado):** duas autorizações separadas: (a) uso do app (quando aplicável por idade), (b) compartilhamento de dados acadêmicos com o professor, revogáveis individualmente. Para < 18, (b) exige o responsável **[REC]**. Sem portal complexo: revogação pelo link do e-mail e pelas configurações do app.
6. Revogação e exclusão pelo mesmo link; a exclusão deve seguir a mesma rota da exclusão de conta.
7. Registro de prova: versão do texto, data, método, hash de IP opcional (minimizar; definir retenção).

## 7. Lacunas, limitações e dependências do dono ou de parecer jurídico

1. **Territórios de distribuição não confirmados.** Define se COPPA/GDPR entram. Recomendo travar em Brasil enquanto não houver parecer.
2. **Nenhum método gratuito prova que o signatário é adulto.** A LGPD pede esforço razoável; não afirmar "verificado" em nenhum texto.
3. **COPPA e compartilhamento com professor** para < 13 não têm método gratuito adequado; bloquear fora do Brasil.
4. **Guia ANPD ainda minuta nas fontes lidas;** conferir versão final e a classificação "educacional = baixo risco".
5. **Play:** aplicabilidade do AI-Generated Content à correção de redação, regras de Data Safety para menores, e tolerância a "13+ com autorização parental para menores" não confirmadas.
6. **Apple:** custo da Declared Age Range e comportamento no Brasil (eligibilidade relatada como instável) não confirmados oficialmente.
7. Capacidade civil para contratar Premium por < 16/< 18 e o efeito do "aceite" por menor: **[NÃO CONFIRMADO]**, Código Civil não lido; parecer jurídico.
8. Art. 14 §3 (exceção de contato dos pais) e retenção do e-mail do responsável: modelar com cuidado; parecer.
9. Dono decide: nível de rigor em 12–15 (obrigatório ou opcional), retenção das provas, geobloqueio/limite de territórios.
10. **Este documento não é revisão jurídica.**

## 8. Declarações de loja e políticas a mudar

**Google Play Console**
- Público-alvo: marcar 13–15, 16–17, 18+ (nunca ≤12); declarar que o app não é voltado a crianças; revisar termos/imagens do Aurudo.
- Programa Famílias: não aderir.
- Classificação IARC: reenviar; categoria "Referência, notícias ou educação"; interação entre usuários = Não; conteúdo gerado por IA conforme resposta; conferir ClassInd. Não escolher classificação 18+.
- Data Safety: incluir data de nascimento/faixa, e-mail do responsável, registro de autorização, dados acadêmicos compartilhados com professor, texto de redação (IA, quando ativa); finalidade e retenção; link de exclusão.
- Integrar Play Age Signals (beta) antes de jan/2027; ajustar a política (uso só para adequação por idade).
- Botão de denúncia de conteúdo gerado por IA (preventivo).

**App Store Connect**
- Age rating pelo conteúdo (provável 4+/9+); responder a questionário de loot boxes = Não (senão Brasil vira 18+).
- Kids Category = Não; não usar "For Kids" em metadados.
- App Privacy (Privacy Nutrition Labels): idem Data Safety (dados vinculados ao usuário; sem rastreamento).
- Declared Age Range: integrar de forma opcional.
- Exclusão de conta no app; login com Apple mantido.

**Política de privacidade e Termos**
- Separar: público-alvo declarado × classificação indicativa × idade permitida × autorização do responsável.
- Descrever o fluxo de autorização, a limitação (esforço razoável, sem verificação documental), revogação, exclusão, retenção das provas e o uso do sinal de idade das lojas.
- Linguagem simples e adaptada a menores (LGPD art. 14 §6).
- Corrigir contradição 18+ vs 13+ entre `05_DECLARACOES_PLAY_CONSOLE.md` e `INFORMACOES_PRIVACIDADE.md`.
- Informar que Premium é para uso conforme controles parentais da loja.

## 9. Fontes (acesso em 01/12/2026)

- LGPD (Lei 13.709/2018): https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
- Lei 15.211/2025 (ECA Digital): https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm
- ANPD, ECA Digital (cronograma, documentos): https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english
- ANPD, orientações preliminares de aferição de idade: https://www.gov.br/anpd/pt-br/assuntos/eca-digital/mecanismos-confiaveis-de-afericao-de-idade-orientacoes-preliminares.pdf
- Minuta do Guia Orientativo ANPD/MJ (maio/2026): https://www.gov.br/mj/pt-br/assuntos/noticias/eca-digital-impulsiona-debate-sobre-credenciais-verificaveis-para-protecao-on-line-de-criancas-e-adolescentes/GuiaOrientativoMecanismosdeAferiodeIdade.pdf
- Enunciado CD/ANPD 1/2023: https://www.gov.br/anpd/pt-br/assuntos/noticias/anpd-divulga-enunciado-sobre-o-tratamento-de-dados-pessoais-de-criancas-e-adolescentes ; https://bibliotecadigital.mj.gov.br/handle/1/10215
- Google Play, Families / Target Audience: https://support.google.com/googleplay/android-developer/answer/9893335
- Google Play, exclusão de conta: https://support.google.com/googleplay/android-developer/answer/13327111
- Google Play, AI-Generated Content: https://support.google.com/googleplay/android-developer/answer/13985936
- Google Play, Age Signals e dados: https://support.google.com/googleplay/android-developer/answer/16585319
- Google Play, distribuição no Brasil: https://support.google.com/googleplay/android-developer/answer/6223646
- Play Age Signals API: https://developer.android.com/google/play/age-signals/overview ; https://developer.android.com/google/play/age-signals/request-age-signals ; https://developer.android.com/distribute/age-appropriate-experiences/regional-protections
- Apple, App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- Apple, Age assurance Q&A: https://developer.apple.com/support/age-assurance/
- Apple, notícia de 24/02/2026 (Brasil, Utah, Louisiana): https://developer.apple.com/news/?id=f5zj08ey
- Apple, contas no Brasil: https://support.apple.com/en-us/126783
- FTC, COPPA FAQ: https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions
- eCFR 16 CFR 312.5: https://www.ecfr.gov/current/title-16/chapter-I/subchapter-C/part-312/section-312.5
- GDPR art. 8 (EUR-Lex; carregamento falhou, conferência parcial): https://eur-lex.europa.eu/legal-content/PT/TXT/?uri=CELEX:32016R0679
- Google Family Link: https://support.google.com/families/answer/7103338

## 10. Atualização de 01/12/2026 (reconferência em fontes oficiais)

- **Territórios**: Google Play Console (leitura, 01/12/2026): produção do Aprovaura segmentada para **1 país: Brasil**. App Store: países **a conferir** em App Store Connect > Disponibilidade (pendência do dono). Efeito: COPPA/GDPR não se aplicam enquanto não houver distribuição nos EUA/UE; a Política (10.8) diz isso e promete atualizar antes de qualquer expansão.
- **ECA Digital**: vigência 17/03/2026 confirmada no texto do Planalto (art. 41-A). O art. 9º, §1º veda autodeclaração para verificar idade em acesso a conteúdo/serviço restrito; art. 24 permanece no capítulo "Das Redes Sociais".
- **ANPD**: o guia definitivo de aferição de idade **não aparece como publicado** na página oficial do cronograma (consulta 01/12/2026); fiscalização focada em aferição de idade a partir de jan/2027. A frase "educacional = baixo risco" vem só da minuta de maio/2026 (não aparece na página oficial do cronograma).
- **Play Age Signals**: página oficial de proteções regionais: "Starting January 2027" retorno **obrigatório** no Brasil (dia exato não informado); API ainda beta; notas de versão: retorno a usuários elegíveis no Brasil desde 17/03/2026.
- **Apple, questionário de classificação**: a nota oficial de 02/11/2026 (https://developer.apple.com/news/?id=yxkh08us) diz que a App Store Connect passa a exibir, desde 16/11/2026, os novos descritores **Shared Location** e **Dating and Relationships**, com declaração obrigatória até **12/01/2027**. **O prazo "15/01/2027" citado em documentos anteriores não foi encontrado em fonte oficial; usar 12/01/2027.** O prazo anterior (31/01/2026) é de outra atualização.
- **Contradição interna resolvida**: "todas as idades" é regra de **uso permitido** (com autorização do responsável quando aplicável), não de público-alvo declarado. Play: declarar 13–15, 16–17, 18+ (sem faixas até 12), como na seção 8; ver `GOOGLE_PLAY_DECLARACOES.md`.
