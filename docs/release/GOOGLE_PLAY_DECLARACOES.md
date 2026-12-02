# Google Play: declarações do Play Console, campo a campo (AprovaAura 1.3.1+13; base 1.3.0+12)

> Preparado em 01/12/2026. **Nada foi enviado nem alterado no Play Console** (a API não expõe declarações; o Chrome com o Play Console não estava conectado nesta sessão, então nenhuma tela foi lida). Pacote `com.lucasdiogof.aprovaura`. Rótulos do console mudam: seguir o sentido de cada pergunta e conferir antes de enviar.
> **Decisão definitiva do dono (01/12):** o app é para TODAS as idades (crianças, adolescentes e adultos); sem 18+; sem CAPTCHA; classificação etária é indicativa e não exige maioridade para cadastro; professores acompanham alunos de todas as idades mediante autorizações aplicáveis.
> Substitui a seção 1 de `v1.3.0/google-play/05_DECLARACOES_PLAY_CONSOLE.md` (que dizia "somente 18+"; esse arquivo agora é HISTÓRICO). O restante de 04 (Data safety) e 05 (§2 a §7) vale com os ajustes abaixo.
> **Revisão de 01/12/2026 (frente jurídico/lojas, 1.3.1):** (a) **contradição resolvida**: "todas as idades" é regra de USO permitido (com autorização do responsável quando aplicável), **não** de público-alvo declarado; o Play deve declarar **13–15, 16–17 e 18+** (sem faixas até 12 e sem 18+ exclusivo), como já decidido em `ADEQUACAO_MENORES_1_3_1.md` e `FAMILIAS_REQUISITOS_OFICIAIS.md` (a versão anterior desta seção mandava marcar todas as faixas, inclusive 5 e menos, o que aciona a Política para Famílias sem as salvaguardas); (b) Play Console lido em 01/12/2026 (somente leitura): **produção em 1 país, Brasil**; **"Tarefas de políticas: 0 apps"** e "Envios para publicação: 0" na conta; (c) nada foi alterado no Console e nada deve ser alterado **antes da publicação real** da 1.3.1.

## 0. Ordem de preenchimento (Política > Conteúdo do app) e o que mudou com "todas as idades"
| # | Declaração | Estado conhecido | Ação |
|---|---|---|---|
| 1 | Política de privacidade | URL https://lucksrei.com/projects/aura/privacy/ | Conferir que a versão publicada cobre login Google/Apple, IA, Premium e todas as idades (agente de docs/legal) |
| 2 | Acesso ao app | Concluída (edição de 20/10 segundo relatório) | Reenviar só se mudar a conta de revisão (ver `INSTRUCOES_REVISORES.md`; senha só no console) |
| 3 | Anúncios | Concluída | "Não contém anúncios" |
| 4 | Classificação de conteúdo (IARC) | Concluída | Refazer só se alguma resposta abaixo (§3) divergir da enviada |
| 5 | **Público-alvo e conteúdo** | **MUDA** | Preencher §1 (13–15, 16–17, 18+) só depois da publicação real da 1.3.1 |
| 6 | Segurança dos dados | Atualizada e enviada em 01/12 (relatório) | Conferir §4 e a coerência com a política |
| 7 | Recursos financeiros | Concluída | "Nenhum recurso financeiro" |
| 8 | Apps de governo | Concluída | Não (ressalva de independência na ficha) |
| 9 | Saúde / notícias / COVID / jogos de azar / VPN / encontros | Concluídas | Todas "Não" |
Também: **Exclusão de conta** (parte da Segurança dos dados), **IA generativa** (§5) e **Família/Families** (§2). Se o console listar nove pendências, são normalmente 1, 5, 6 e as que ele reabrir ao salvar o público-alvo (4, 7 a 9 reabrem em cadeia); responder como na tabela.

## 1. Público-alvo e conteúdo (campo a campo)
| Campo | Resposta |
|---|---|
| Faixas etárias de destino | Marcar **13 a 15, 16 a 17 e 18+**. **Não** marcar "5 e menos", "6 a 8" nem "9 a 12" (acionaria a Política para Famílias; o produto é estudo para ENEM/vestibular/concursos e as crianças pequenas não são o público real). Menores de 13 **podem** usar o app com autorização do responsável (regra de uso, não de declaração). Se o dono preferir declarar também "9 a 12", fazê-lo só depois de revisão jurídica e de assumir a Política para Famílias (ver `FAMILIAS_GOOGLE_PLAY.md`) |
| A ficha atrai crianças? | **Não** (sem visual infantil exagerado; revisar mascote Aurudo e ícones antes de enviar, ver `FAMILIAS_GOOGLE_PLAY.md` A10) |
| Programa "Projetado para a família"/Famílias | **Não participar** |
| Publicidade | Nenhuma (sem SDK de anúncios) |
| Conta/Login | Existe (e-mail, Google, Apple). **Pede data de nascimento em tela neutra** (dia/mês/ano, sem valor inicial nem idade mínima); menores de 16 só usam com autorização do responsável por e-mail; compartilhamento com professor e IA exigem autorização do responsável para menores de 18 (limites configuráveis, não universais) |
| Alcance territorial | Produção **somente Brasil** (conferido no Console em 01/12/2026). COPPA/GDPR não se aplicam enquanto for assim; ampliar países exige reavaliar |

**Resumo**: público-alvo declarado (13+) x classificação indicativa (IARC, informativa) x idade permitida de uso (todas) x autorização do responsável (regra do app) são coisas distintas e não devem ser confundidas na ficha, na Política e nas respostas ao Console.

### 1.1 Política para Famílias: o que vale com o público declarado 13+
- Com o público-alvo declarado **só 13+**, a Política para Famílias **não é acionada**. O Google pode, porém, considerar o **público real** (ficha, imagens, termos infantis; menores de 13 que usam com autorização). Mitigações já no produto: tela neutra de data de nascimento, autorização do responsável, sem anúncios, sem AAID, sem localização, sem recursos sociais.
- Se um dia declarar faixas até 12: SDKs/APIs não aprovados para crianças (hoje `google_sign_in`, `sign_in_with_apple`, `in_app_purchase`, mais `supabase_flutter`) só podem ficar atrás da tela neutra de idade ou sem coletar dados de crianças; o login por e-mail e senha já permite acessar tudo sem eles. A tela de idade do app aparece depois do login social (portão `ageRequired`), o que precisaria ser reavaliado nesse cenário.
- Dados de crianças coletados devem ser divulgados no Data Safety (§4 inclui data de nascimento e e-mail do responsável). Não há `AD_ID`; SDKs de analytics/crash: nenhum (conferido em `pubspec.yaml`).

## 2. Classificação de conteúdo (IARC)
Categoria: **Referência, notícias ou educação** (não jogo, não rede social). Respostas: violência, sexo/nudez, linguagem imprópria, drogas, jogos de azar, medo/horror = **Não** (questões escolares; menções históricas educativas); interação entre usuários/conteúdo de usuário visível a outros = **Não**; localização compartilhada = **Não**; compras digitais = **Sim** (assinatura Play Billing); acesso irrestrito à internet = **Não**; conteúdo gerado por IA = **Sim** se perguntado (correção de redação). Resultado esperado: Livre/Everyone/PEGI 3 [CONFIRMAR resultado real]. A classificação é indicativa e **não** é restrição de cadastro. Respostas devem refletir o acervo real (levantamento de 01/12/2026 em `APPLE_PROXIMA_VERSAO_PRONTO.md` §5: violência histórica e referências educativas a drogas/suicídio em fração mínima das questões; nenhum conteúdo sexual, palavrões, azar ou terror): se o questionário perguntar por violência ou drogas apenas como referência, responder o grau mais baixo que não seja "nenhum" e conferir o resultado (pode sair acima de "Livre"). **Reenviar o IARC** só quando o dono publicar a 1.3.1 (a Play pede reenvio quando regras do Brasil/ECA Digital mudam: https://support.google.com/googleplay/android-developer/answer/6223646).

## 3. Anúncios e acesso
- Anúncios: **"Não, meu app não contém anúncios"**. Advertising ID: **não usa** (conferir ausência de `AD_ID` no AAB final).
- Acesso ao app: "Todas ou algumas funcionalidades restritas": colar o texto de `v1.3.0/google-play/06_ACESSO_E_CONTA_DE_REVISAO.md` (já corrigido para "all ages"); e-mail e senha da conta de revisão só no campo seguro do console.

## 4. Segurança dos dados (Data safety), resumo exato
Detalhe completo em `v1.3.0/google-play/04_DATA_SAFETY_CAMPO_A_CAMPO.md`. Conferir que o formulário enviado em 01/12 diz:
| Pergunta | Resposta |
|---|---|
| Coleta ou compartilha dados? | **Sim** |
| Criptografado em trânsito? | **Sim** |
| Pedido de exclusão? | **Sim**: app (Perfil > Excluir minha conta) e https://lucksrei.com/projects/aura/data-deletion/ |
| Coletados | Nome; e-mail (**inclui o e-mail do responsável**, informado pelo menor, quando há pedido de autorização); IDs de usuário; **outras informações: data de nascimento**, usuário, objetivo, ano do exame, código de professor, registro de autorização do responsável; **histórico de compras**; interações com o app; **outro conteúdo gerado pelo usuário (redações)**; denúncias de correção/questão. Registros de acesso com IP por 6 meses (obrigação legal): conferir se o formulário exige declarar IP como "IDs de dispositivo ou outros" [CONFIRMAR no Console] |
| Não coletados | Cartão/pagamento, localização, contatos, fotos, áudio, arquivos, saúde, falhas/diagnósticos, IDs de dispositivo, publicidade |
| Compartilhado com terceiros | **Redação (outro conteúdo do usuário)**: compartilhada com provedores de IA (Groq e Cloudflare Workers AI) quando a correção por IA é usada (declaração conservadora já enviada em 01/12; para menores, só com autorização do responsável). **Compartilhamento com professor** (identificação necessária, interações/desempenho): iniciado pelo usuário ou pelo responsável, com consentimento destacado e revogável. A Play admite não declarar como "compartilhamento" transferências iniciadas pelo usuário, mas a leitura é interpretativa [CONFIRMAR]; opção conservadora recomendada: declarar "Nome" e "Interações com o app" como compartilhados (opcional), finalidade "funcionalidade do app". Nenhum outro tipo compartilhado (Supabase, Cloudflare, Resend, Google Play e Mercado Pago agem em nome do app) |
| Obrigatório/opcional | Conta e atividade: obrigatórios; compras e redações: opcionais |
| Finalidades | Funcionalidade, gerenciamento de conta, prevenção de fraude e segurança (e-mail, IDs); **conformidade com a lei (data de nascimento, autorização do responsável)**; personalização; análise interna (interações) |
| Retenção/exclusão | Financeiro anonimizado por obrigação fiscal; logs de acesso 6 meses; hash antifraude do teste (24 meses, sem vínculo com a conta); e-mail do responsável apagado ao vencer (7 dias), cancelar ou substituir; registros de autorização e data de nascimento apagados com a conta; **exclusão também pelo responsável** pelo link de autorização |
| Segue a Política para Famílias? | **Não se aplica** com o público declarado 13+ (§1); não marcar o selo "Committed to follow the Play Families Policy" |

## 5. IA generativa e conteúdo gerado (declarar com precisão)
- Recurso: **correção de redação por IA** (nota estimada por competência e comentários), só sob ação do usuário, **sem limite diário** (uma por vez, com intervalo mínimo), sem chatbot, sem geração de imagem/áudio, sem conversa livre.
- Estado: a função existe no app e no servidor; o acesso é controlado por flag/limite no servidor (em 01/12 os provedores Groq e Cloudflare Workers AI foram homologados e estão habilitados no banco; Gemini DESLIGADO). **Declarar como se estivesse ativa**: quando ativa, o texto da redação digitada pelo usuário, o tema e os critérios são enviados à Edge Function e dela a **Groq** e/ou **Cloudflare Workers AI**, sem nome, e-mail ou id; o resultado volta ao usuário e fica no histórico da conta dele.
- Campo livre sugerido (en): "Optional AI essay feedback. When the user submits an essay, the text, topic and criteria are sent through our server to external AI providers (Groq and Cloudflare Workers AI) without account identifiers, and an estimated score with comments is returned. No chatbot, no image or audio generation, no content shared with other users."
- **Menores**: correção por IA só com autorização do responsável (corte configurável; hoje 16 no código, 18 pretendido: ver `IA_PROVEDORES_MENORES.md`; **IA para menores não ativada** por este trabalho). Gemini nunca para menores. Provedores: conclusão "não comprovado" para menores (mesmo arquivo).
- **Reporte de conteúdo gerado ofensivo** (política Play de IA, https://support.google.com/googleplay/android-developer/answer/13985936): na 1.3.1 existe o botão **"Denunciar esta correção"** no resultado (tabela `essay_correction_reports`, triagem administrativa), mais o e-mail marketing@lucksrei.com. Isto atende ao requisito de denúncia dentro do app; a aplicabilidade da política à correção de redação segue [NÃO CONFIRMADA].

## 6. Assinaturas e monetização
- Produto `aprovaura_premium`, base plans `monthly` (R$ 19,90) e `annual` (R$ 189,90), sem ofertas de loja (teste de 72 h é do app/servidor). Contém compras no app: **Sim**.
- Compra por menores: menor sem a autorização exigida **não compra nem restaura** (gate no servidor e em `caller()`); a assinatura é feita pela conta Google de quem paga; os Termos (item 6) dizem que a conta de pagamento deve ser de maior de 18 anos ou do responsável, que responde por assinaturas feitas sob sua autorização. Sem pagamento externo no app Android.
- Recursos financeiros: **não oferece**. Perfil de pagamentos/comerciante: declarar até 01/02/2027 [DONO].
- Programa de parceiros: comissão fora da loja; não altera o preço pago pelo aluno.

## 7. Outros campos
- Exclusão de conta: caminho no app + URL acima. Categoria: Educação. Contato: marketing@lucksrei.com, https://lucksrei.com/projects/aura/. Endereço do desenvolvedor: Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil.
- Ficha (títulos/descrições): `v1.3.0/google-play/01_FICHA_DA_LOJA.md`; números: 82 matérias, 10.660 questões (10.630 servidas), texto usa "mais de 80 matérias" e "mais de 10 mil questões".

## 8. Play Age Signals, edge-to-edge e outros itens verificados em 01/12/2026
- **Play Age Signals**: a página oficial de proteções regionais (https://developer.android.com/distribute/age-appropriate-experiences/regional-protections) diz que **a partir de janeiro de 2027** a API retorna informação de idade, em caráter **obrigatório, no Brasil** (e na Califórnia), para ajudar a cumprir o ECA Digital; **o dia exato não é informado**; globalmente a API devolve a faixa se o usuário optar por compartilhar. Notas de versão da API: retorno a usuários elegíveis no Brasil desde 17/03/2026; a API ainda é **beta**. Termos (out/2025): só para experiências adequadas à idade; proibido para anúncios, marketing, perfilamento e análise. **Não está integrada na 1.3.1** (a Política diz que hoje não usamos sinais de idade); integração é tarefa futura da frente Flutter, antes de ou em janeiro/2027. Aplicabilidade: o app está disponível no Brasil, então o retorno deve chegar; a obrigação de usar decorre do ECA Digital (serviço de acesso provável por adolescentes), e o guia definitivo da ANPD ainda não foi confirmado como publicado.
- **Aviso edge-to-edge**: no Play Console, painel de lançamentos da produção, **"1 ação recomendada"**: "A funcionalidade de apresentação até às extremidades pode não ser apresentada para todos os utilizadores", categoria "Experiência do utilizador", **versão 12 (1.3.0)**. O painel de detalhes não abriu por leitura (só o título foi lido); a origem coincide com a análise estática de `ANDROID_EDGE_TO_EDGE.md` (varredura do Play sobre chamadas do embedding do Flutter protegidas por `SDK_INT < 35`; nada do app). **Não reintroduzir `enableEdgeToEdge()`** (quebra o build). Nenhuma declaração alterada.
- **Território**: produção **somente Brasil** (1 país/região). Conta: "Tarefas de políticas: 0 apps".
- **Perfil de pagamentos**: continua [DONO] até 01/02/2027.

## 9. Não enviar sem o dono
Qualquer botão "Enviar para análise"/"Publicar" fica com o dono. Este documento não executa nada.
