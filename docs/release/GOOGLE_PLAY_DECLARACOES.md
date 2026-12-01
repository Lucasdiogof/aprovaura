# Google Play: declarações do Play Console, campo a campo (AprovaAura 1.3.0+12)

> Preparado em 01/12/2026. **Nada foi enviado nem alterado no Play Console** (a API não expõe declarações; o Chrome com o Play Console não estava conectado nesta sessão, então nenhuma tela foi lida). Pacote `com.lucasdiogof.aprovaura`. Rótulos do console mudam: seguir o sentido de cada pergunta e conferir antes de enviar.
> **Decisão definitiva do dono (01/12):** o app é para TODAS as idades (crianças, adolescentes e adultos); sem 18+; sem CAPTCHA; classificação etária é indicativa e não exige maioridade para cadastro; professores acompanham alunos de todas as idades mediante autorizações aplicáveis.
> Substitui a seção 1 de `v1.3.0/google-play/05_DECLARACOES_PLAY_CONSOLE.md` (que dizia "somente 18+"). O restante de 04 (Data safety) e 05 (§2 a §7) continua válido, com os ajustes abaixo.

## 0. Ordem de preenchimento (Política > Conteúdo do app) e o que mudou com "todas as idades"
| # | Declaração | Estado conhecido | Ação |
|---|---|---|---|
| 1 | Política de privacidade | URL https://lucksrei.com/projects/aura/privacy/ | Conferir que a versão publicada cobre login Google/Apple, IA, Premium e todas as idades (agente de docs/legal) |
| 2 | Acesso ao app | Concluída (edição de 20/10 segundo relatório) | Reenviar só se mudar a conta de revisão (ver `INSTRUCOES_REVISORES.md`; senha só no console) |
| 3 | Anúncios | Concluída | "Não contém anúncios" |
| 4 | Classificação de conteúdo (IARC) | Concluída | Refazer só se alguma resposta abaixo (§3) divergir da enviada |
| 5 | **Público-alvo e conteúdo** | **MUDA** | Preencher §1 |
| 6 | Segurança dos dados | Atualizada e enviada em 01/12 (relatório) | Conferir §4 e a coerência com a política |
| 7 | Recursos financeiros | Concluída | "Nenhum recurso financeiro" |
| 8 | Apps de governo | Concluída | Não (ressalva de independência na ficha) |
| 9 | Saúde / notícias / COVID / jogos de azar / VPN / encontros | Concluídas | Todas "Não" |
Também: **Exclusão de conta** (parte da Segurança dos dados), **IA generativa** (§5) e **Família/Families** (§2). Se o console listar nove pendências, são normalmente 1, 5, 6 e as que ele reabrir ao salvar o público-alvo (4, 7 a 9 reabrem em cadeia); responder como na tabela.

## 1. Público-alvo e conteúdo (campo a campo)
| Campo | Resposta |
|---|---|
| Faixas etárias de destino | Marcar **todas**: 5 e menos, 6 a 8, 9 a 12, 13 a 15, 16 a 17, 18+ (decisão do dono: todas as idades). Alternativa de menor risco regulatório, só com autorização do dono: omitir "5 e menos" (o produto é de estudo para ENEM/vestibular/concursos; crianças pequenas não são público real) |
| A ficha atrai crianças? | **Sim** (consequência de marcar faixas até 12) |
| Programa "Projetado para a família" (Designed for Families) | Não participar do programa (opcional); a Política para Famílias, porém, **se aplica** assim que houver faixas menores de 13 marcadas |
| Publicidade | Nenhuma (sem SDK de anúncios) |
| Conta/Login | Existe (e-mail, Google, Apple), sem idade perguntada no cadastro |

### 1.1 O que a Política para Famílias exige com faixas menores de 13 (verificado em support.google.com, 01/12)
Público misto (crianças e mais velhos):
- Sem anúncios: **atendido**. Sem AAID/AD_ID: manifesto só tem `INTERNET` (BILLING vem do plugin de compras); conferir o manifesto mesclado do AAB final: não deve aparecer `AD_ID`.
- **SDKs/APIs não aprovados para crianças** só podem ser usados atrás de uma **tela neutra de idade** ou sem coletar dados de crianças, e o usuário não pode ser obrigado a passar por eles para acessar o conteúdo. Neste app: **Google Sign-In** (`google_sign_in`), **Sign in with Apple**, **Play Billing** (`in_app_purchase`) e provedores de IA via servidor. O login por e-mail e senha permite acessar tudo sem Google/Apple: isso atende "não obrigar". Risco a confirmar com o Google: a política pode pedir tela neutra de idade para ligar Google/Apple a crianças [CONFIRMAR; a decisão do dono é não ter faixa etária no cadastro].
- **Dados coletados de crianças** devem ser divulgados, incluindo dados de autenticação e e-mail: coberto pelo Data safety (§4); a Política de Privacidade precisa falar de menores com precisão (agente de docs/legal) e citar COPPA/LGPD art. 14.
- Permissões: nenhuma sensível; sem telefone, localização, Bluetooth.
- Recursos sociais: **não existem** (sem chat, sem feed). Nada a declarar.
- IA generativa: a página de Famílias não trata do tema; ver §5.
Resumo para o dono: marcar "todas as idades" é viável e coerente com o produto (sem anúncios, sem social), mas o Google pode pedir ajustes (tela neutra de idade para login social, texto de menores na política). Isso não bloqueia o envio; pode gerar rejeição de revisão, e a correção seria só de declaração/política.

## 2. Classificação de conteúdo (IARC)
Categoria: **Referência, notícias ou educação** (não jogo, não rede social). Respostas: violência, sexo/nudez, linguagem imprópria, drogas, jogos de azar, medo/horror = **Não** (questões escolares; menções históricas educativas); interação entre usuários/conteúdo de usuário visível a outros = **Não**; localização compartilhada = **Não**; compras digitais = **Sim** (assinatura Play Billing); acesso irrestrito à internet = **Não**; conteúdo gerado por IA = **Sim** se perguntado (correção de redação). Resultado esperado: Livre/Everyone/PEGI 3 [CONFIRMAR resultado real]. A classificação é indicativa e **não** é restrição de cadastro.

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
| Coletados | Nome; e-mail; IDs de usuário; outras informações (usuário, objetivo, ano do exame, código de professor); **histórico de compras**; interações com o app; **outro conteúdo gerado pelo usuário (redações)** |
| Não coletados | Cartão/pagamento, localização, contatos, fotos, áudio, arquivos, saúde, falhas/diagnósticos, IDs de dispositivo, publicidade |
| Compartilhado com terceiros | **Redação (outro conteúdo do usuário)**: compartilhada com provedores de IA quando a correção por IA é usada (declaração conservadora já enviada em 01/12). Nenhum outro tipo compartilhado (Supabase, Cloudflare, Resend, Google Play e Mercado Pago agem em nome do app) |
| Obrigatório/opcional | Conta e atividade: obrigatórios; compras e redações: opcionais |
| Finalidades | Funcionalidade, gerenciamento de conta, prevenção de fraude e segurança (e-mail, IDs); personalização; análise interna (interações) |
| Retenção/exclusão | Financeiro anonimizado por obrigação fiscal; logs de acesso 6 meses; hash antifraude do teste (24 meses, sem vínculo com a conta) |
| Segue a Política para Famílias? | **Sim, se o público incluir menores de 13** (declaração de §1) |

## 5. IA generativa e conteúdo gerado (declarar com precisão)
- Recurso: **correção de redação por IA** (nota estimada por competência e comentários), só sob ação do usuário, **máximo de 3 por dia**, sem chatbot, sem geração de imagem/áudio, sem conversa livre.
- Estado: a função existe no app e no servidor; o acesso é controlado por flag/limite no servidor (em 01/12 os provedores Groq e Cloudflare Workers AI foram homologados e estão habilitados no banco; Gemini DESLIGADO). **Declarar como se estivesse ativa**: quando ativa, o texto da redação digitada pelo usuário, o tema e os critérios são enviados à Edge Function e dela a **Groq** e/ou **Cloudflare Workers AI**, sem nome, e-mail ou id; o resultado volta ao usuário e fica no histórico da conta dele.
- Campo livre sugerido (en): "Optional AI essay feedback. When the user submits an essay, the text, topic and criteria are sent through our server to external AI providers (Groq and Cloudflare Workers AI) without account identifiers, and an estimated score with comments is returned. Up to 3 per day. No chatbot, no image or audio generation, no content shared with other users."
- Reporte de conteúdo gerado ofensivo (política Play de IA): hoje só e-mail (marketing@lucksrei.com). Se o formulário exigir fluxo no app, é lacuna de produto [CONFIRMAR no console]; para público infantil, vale priorizar.

## 6. Assinaturas e monetização
- Produto `aprovaura_premium`, base plans `monthly` (R$ 19,90) e `annual` (ver preço em `PENDENCIAS_DO_DONO.md`: console lido em 01/12 mostra R$ 189,90), sem ofertas de loja (teste de 72 h é do app/servidor). Contém compras no app: **Sim**.
- Compra por menores: a assinatura é feita pela conta Google do titular; recomenda-se informar em texto que menores devem comprar com autorização do responsável (Family Link/Aprovar compras). Sem pagamento externo no app Android.
- Recursos financeiros: **não oferece**. Perfil de pagamentos/comerciante: declarar até 01/02/2027 [DONO].
- Programa de parceiros: comissão fora da loja; não altera o preço pago pelo aluno.

## 7. Outros campos
- Exclusão de conta: caminho no app + URL acima. Categoria: Educação. Contato: marketing@lucksrei.com, https://lucksrei.com/projects/aura/. Endereço do desenvolvedor: Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil.
- Ficha (títulos/descrições): `v1.3.0/google-play/01_FICHA_DA_LOJA.md`; números: 82 matérias, 10.660 questões (10.630 servidas), texto usa "mais de 80 matérias" e "mais de 10 mil questões".

## 8. Não enviar sem o dono
Qualquer botão "Enviar para análise"/"Publicar" fica com o dono. Este documento não executa nada.
