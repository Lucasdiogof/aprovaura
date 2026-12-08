# Privacidade e Data Safety — mensuração de campanhas (1.4.0+15) — PROPOSTA

> Preparado em 08/12/2026. **Nada foi publicado**: nem a política (site lucksrei.com), nem o Data Safety do Play Console, nem a ficha. Depende de aprovação do dono (e revisão jurídica). Só entra aqui o que a mensuração implementada exige; nenhuma pergunta de idade nova, consentimento novo, SDK publicitário ou envio à Meta.

## 1. O que o app faz de novo (fatos do código e do banco)
- Só em instalação Android que chegou por link da Play com `referrer` de campanha registrada (`utm_source=meta`). Orgânico: nada é lido além do referrer uma vez, nada é gravado nem enviado.
- Gera no aparelho um **token aleatório (UUID) por instalação**. Envia ao Supabase (sem sessão, só a chave pública): token, campanha, conjunto, criativo e, depois, **marcos** (`signup`, `first_question`, `ten_questions`, `first_session`, `d1`, `d7`, `d30`), cada um só com **data** (fuso de São Paulo), sem horário.
- O token **nunca é gravado junto de user_id, e-mail ou nome**, e as chamadas não leem a sessão. Sem ID de publicidade (AAID), sem ID de clique, sem fingerprinting, sem SDK, **nada vai à Meta**.
- Retenção: instalações com mais de **180 dias** são apagadas (eventos em cascata). Hoje a limpeza é oportunista, durante o uso; a migration `20270108000300_campaign_retention_cron.sql` (preparada, **não aplicada**) garante a limpeza diária.
- **O token é pseudônimo, não anônimo**: identifica uma instalação. Não deve ser descrito como "dado anônimo".

## 2. Data Safety (Play Console): comparativo
| Item | Declaração atual (01/12) | Proposta para 1.4.0 | Por quê |
|---|---|---|---|
| Coleta dados? | Sim | Sem mudança | — |
| **IDs de dispositivo ou outros** | **Não coletado** | **Coletado** (token aleatório por instalação, só em instalações vindas de campanha) | O Play classifica ID de instância do app como "IDs de dispositivo ou outros" |
| Interações com o app | Coletado (análise interna, funcionalidade) | Sem mudança de tipo; **acrescentar** a finalidade abaixo | Marcos de uso (cadastro, 10 questões etc.) também alimentam a medição |
| Finalidades do novo ID | — | **Análise** e **Publicidade ou marketing** (a Play inclui "medir o desempenho de anúncios" nesta finalidade). Não marcar "personalização" nem "prevenção de fraude" para este ID | Descrição fiel |
| Compartilhado com terceiros | Só redação (IA) e, se optar, nome/interações p/ professor | **Nenhuma mudança**: o token fica no nosso Supabase (operador); a Meta não recebe nada; a leitura do referrer na Play é local | Não há compartilhamento |
| Obrigatório ou opcional | — | **Obrigatório** (automático, só para instalações vindas de campanha; sem opt-out no app) | Honesto com a implementação; ver risco R2 |
| Criptografia em trânsito | Sim | Sem mudança | HTTPS |
| Exclusão | App e URL | Sem mudança; acrescentar na página de exclusão que o token **não está ligado à conta** e expira em 180 dias | O token não pode ser localizado por pessoa |
| Dados vinculados à pessoa | — | Declarar o ID como **não vinculado** à conta (não há vínculo técnico); mesmo assim ele é declarado como coletado | Formulário pergunta só se é coletado |
| "Anúncios" (Conteúdo do app) | Não contém anúncios | **Sem mudança** (o app não exibe anúncios; só medimos a campanha externa) | — |
| AD_ID / Advertising ID | Não usa | **Sem mudança**; conferir que o AAB não tem a permissão `AD_ID` | — |

## 3. Política de privacidade (lucksrei.com/projects/aura/privacy): textos exatos propostos
**Nova linha na tabela "Quais dados tratamos" (item 1):**

PT-BR: `Medição de campanhas (somente instalações vindas de um anúncio) | um código aleatório da instalação, o nome genérico da campanha e do anúncio, e datas de marcos de uso (cadastro, primeira questão, 10 questões, primeira sessão de estudo e retorno em 1, 7 e 30 dias). Não é ligado à sua conta, ao seu e-mail nem a qualquer ID de publicidade.`

EN: `Campaign measurement (only installs that came from an ad) | a random installation code, the generic campaign and ad names, and dates of usage milestones (sign-up, first question, 10 questions, first study session, and return after 1, 7 and 30 days). It is not linked to your account, e-mail or any advertising ID.`

ES: `Medición de campañas (solo instalaciones que llegaron desde un anuncio) | un código aleatorio de la instalación, el nombre genérico de la campaña y del anuncio, y fechas de hitos de uso (registro, primera pregunta, 10 preguntas, primera sesión de estudio y regreso a 1, 7 y 30 días). No se vincula a tu cuenta, a tu correo ni a ningún ID de publicidad.`

**Novo subitem (em "Como usamos"/finalidades), base legal: legítimo interesse (art. 7º, IX):**

PT-BR: `Medição de campanhas. Quando você instala o app a partir de um anúncio, o Google Play informa ao app, uma única vez, de qual campanha veio a instalação. O app então cria um código aleatório próprio dessa instalação e envia ao nosso servidor, sem sua conta, esse código, o nome da campanha e do anúncio e as datas dos marcos acima. Usamos apenas para saber, de forma agregada, quanto cada campanha custou e quantas pessoas começaram a estudar. Esse código é um identificador pseudônimo da instalação (não é anônimo) e é apagado em até 180 dias. Não enviamos esses dados à Meta nem a outros anunciantes, não usamos ID de publicidade, não montamos perfis nem fazemos publicidade comportamental. Instalações que não vieram de um anúncio não geram nenhum desses registros.`

EN: `Campaign measurement. When you install the app from an ad, Google Play tells the app once which campaign the install came from. The app then creates a random code specific to that installation and sends our server, without your account, that code, the campaign and ad names and the dates of the milestones above. We use it only to learn, in aggregate, how much each campaign cost and how many people started studying. This code is a pseudonymous identifier of the installation (not anonymous) and is deleted within 180 days. We do not send this data to Meta or other advertisers, do not use an advertising ID, do not build profiles and do not do behavioral advertising. Installs that did not come from an ad create none of these records.`

ES: `Medición de campañas. Cuando instalas la app desde un anuncio, Google Play informa a la app, una sola vez, de qué campaña viene la instalación. La app crea entonces un código aleatorio propio de esa instalación y envía a nuestro servidor, sin tu cuenta, ese código, el nombre de la campaña y del anuncio y las fechas de los hitos anteriores. Lo usamos solo para saber, de forma agregada, cuánto costó cada campaña y cuántas personas empezaron a estudiar. Este código es un identificador seudónimo de la instalación (no anónimo) y se elimina en un máximo de 180 días. No enviamos estos datos a Meta ni a otros anunciantes, no usamos ID de publicidad, no creamos perfiles ni hacemos publicidad comportamental. Las instalaciones que no vinieron de un anuncio no generan ninguno de estos registros.`

**Item 7 (Retenção), nova linha:** PT `Código de medição de campanha: apagado em até 180 dias após a instalação.` · EN `Campaign measurement code: deleted within 180 days of installation.` · ES `Código de medición de campaña: eliminado en un máximo de 180 días desde la instalación.`

**Mantidas sem mudança** (continuam verdadeiras): "não fazemos perfilamento comportamental nem publicidade comportamental", "não há anúncios", "não usamos sinais de idade". Atualizar a data/versão da política só se o dono publicar.

## 4. Riscos e pontos que dependem do dono/jurídico
- **R1 — menores:** o app admite todas as idades e não pergunta idade antes do cadastro. O anúncio é segmentado para 18+, mas quem instala pelo anúncio pode não ser adulto; o token não carrega idade nem conta. Mitigação: só instalações de campanha, sem vínculo com conta, 180 dias, finalidade única. Parecer jurídico sobre o enquadramento (legítimo interesse vs. consentimento) e ECA Digital recomendado antes de publicar.
- **R2 — sem opt-out no app:** a medição é automática. Se o jurídico exigir escolha, a alternativa é só medir cliques/instalações pela Play Console e desligar o token (sem custo por cadastro/ativo).
- **R3 — "anônimo":** nunca descrever o token como anônimo (texto acima já diz pseudônimo).
- **R4 — pedidos de titular:** o token não é ligado a pessoa; não conseguimos localizá-lo por e-mail. Dizer isso na política (já incluído) e na página de exclusão.
- **R5 — Play Install Referrer:** uso conforme a política da Play (dados do referrer só para atribuição); sem repasse a terceiros.
