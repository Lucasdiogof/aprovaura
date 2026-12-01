# Política de Privacidade — AprovaAura

Versão 2027-01-15.

Esta Política explica quais dados o AprovaAura trata, para quê, com quem os compartilhamos e quais são seus direitos (Lei Geral de Proteção de Dados — LGPD). Substitui a política de 01/12/2026 (versão 2026-12-01). O que mudou: data de nascimento e autorização do responsável para menores (itens 2 e 10), regras de idade para a correção por IA e para o compartilhamento com professor (itens 5 e 9), denúncias dentro do app e novos prazos de retenção (item 7).

## 1. Controlador e contato

Controlador: Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia, Goiás, Brasil.
Encarregado pelo tratamento de dados: o próprio controlador, pelo canal marketing@lucksrei.com. Nos termos da Resolução CD/ANPD nº 2/2022, agentes de tratamento de pequeno porte podem ser dispensados de indicar encarregado, desde que mantenham canal de comunicação com os titulares, que é este.
Canal de privacidade e suporte: marketing@lucksrei.com · https://lucksrei.com/projects/aura/support/

## 2. Dados que tratamos

| Categoria | Exemplos |
|---|---|
| Conta | e-mail, senha (**não é guardada em texto puro**; as credenciais são gerenciadas pelo serviço de autenticação), confirmação de e-mail |
| Login com Google ou Apple | nome, e-mail e identificador único fornecidos pelo provedor; no Google, também o endereço (URL) da foto do perfil; no login com Apple, o e-mail real ou o endereço oculto ("Ocultar meu e-mail"). Detalhes no item 2.1 |
| Perfil | nome e nome de usuário, objetivo de estudo (ENEM, Vestibulares ou Concursos), ano do exame; idioma e tema ficam só no aparelho. Contas antigas podem ter "matérias de interesse" salvas, que o app não usa mais |
| Idade | **data de nascimento** (dia, mês e ano) informada por você, ou por quem fez o cadastro, na tela de idade, e o que dela decorre: se a conta é de menor de 18 anos e se precisa de autorização do responsável. Não pedimos documento, foto nem biometria. Contas criadas antes da versão 1.3.1 podem ser solicitadas a informar a data no próximo acesso |
| Responsável | quando a autorização do responsável é necessária: **e-mail do responsável** (informado pelo menor), a declaração do responsável (maior de 18 anos e responsável legal), os escopos concedidos ou negados (uso do app; compartilhamento de desempenho com professor), data e hora, versão do texto apresentado, método e um **código irreversível (hash) do IP**. O link de autorização é de **uso único**: guardamos apenas o hash do token, nunca o token. Também guardamos um hash do e-mail do responsável, só para limitar abusos |
| Compartilhamento com professor | registro da autorização, da revogação e da verificação de elegibilidade (para menores, a autorização do responsável) |
| Denúncias | quando você usa "Denunciar esta correção" (correção de redação por IA) ou reporta erro em uma questão: seu ID de usuário, a correção ou questão, o motivo e o texto opcional que você escrever |
| Estudo | respostas, progresso por matéria/tópico, simulados, sequência de dias e pontos |
| Redações | tema, texto, rascunho e resultado da correção (nota estimada e comentários) |
| Professor | vínculo com professor parceiro (quando existir) e seus consentimentos. Se você for professor parceiro (por convite do administrador): nome de divulgação, código, percentual e chave Pix para pagar comissões, tratados no portal de professores |
| Assinatura e pagamentos | plano, período, valores e identificadores de transação. **Não recebemos nem guardamos número de cartão.** |
| Aceites | registro de qual versão dos Termos e desta Política você aceitou, quando, por qual meio (cadastro ou app) e em qual plataforma (Android, iOS ou Web) |
| Registros de acesso | endereço IP e data/hora de acesso, conforme exige a lei |

### 2.1 Login com Google ou Apple, senha e recuperação de conta

- Você pode criar a conta com e-mail e senha, ou **entrar com Google ou Apple**. Nesse caso recebemos do provedor, conforme sua autorização: **nome, e-mail e um identificador único** da sua conta no provedor; o Google informa também o endereço (URL) da foto do seu perfil, que o serviço de autenticação registra, mas que o app não usa nem exibe. A Apple pode entregar o seu e-mail real ou um **endereço oculto** ("Ocultar meu e-mail"); usamos o endereço que ela fornecer. A Apple entrega o nome só no primeiro acesso. Não recebemos a senha do Google nem a da Apple.
- Para novas contas por esses provedores, pedimos **nome e nome de usuário** (você pode editar o que o provedor sugerir) e o **aceite dos Termos e desta Política**.
- **Não há tela para conectar ou desconectar provedores.** Se você entrar com Google ou Apple usando o mesmo e-mail de uma conta que já existe e cujo e-mail já foi comprovado, o login é associado a essa conta; com um e-mail diferente (por exemplo, "Ocultar meu e-mail"), é criada uma conta nova.
- Você pode **criar ou alterar uma senha** em Perfil → Minha conta → Segurança e recuperá-la pela tela de login. Senhas **não são armazenadas em texto puro**: as credenciais são gerenciadas pelo serviço de autenticação (Supabase).
- **Como deixar de usar o provedor:** você pode remover o acesso do AprovaAura nas configurações da sua conta Google ou Apple (Apple: Ajustes → seu nome → Iniciar sessão com a Apple). Isso impede novos logins por esse provedor, mas **não apaga** sua conta nem seus dados aqui; se não tiver senha, crie uma antes para continuar entrando. Para apagar tudo, exclua a conta (item 8): os dados de login com o provedor são apagados e, no caso da Apple, o token é revogado.
- Guardamos, cifrado, o **token de renovação da Apple**, somente para poder **revogá-lo quando você excluir a conta** (item 8).
- **Teste gratuito sem repetição**: para impedir que o mesmo teste seja usado várias vezes, guardamos um **código irreversível (hash salgado) do identificador do provedor**, sem e-mail e sem vínculo com a sua conta.
- **Confirmação e recuperação de conta**: enviamos por e-mail um código de confirmação e, se você pedir, um código ou link para redefinir a senha.

## 3. Finalidades e bases legais (LGPD, art. 7º)

| Finalidade | Base legal |
|---|---|
| Criar e manter sua conta, autenticar, confirmar e-mail, enviar e-mails transacionais | Execução de contrato (art. 7º, V) |
| Prestar o Serviço: questões, simulados, progresso, personalização por matérias | Execução de contrato (art. 7º, V) |
| Entrar com Google ou Apple | Execução de contrato (art. 7º, V) |
| Impedir o reuso do teste gratuito (código irreversível do identificador do provedor) | Legítimo interesse (art. 7º, IX) |
| Corrigir redações por IA quando você solicitar | Execução de contrato (art. 7º, V), a seu pedido; veja o item 5 |
| Cobrança, acesso pago, conciliação financeira, cortesias | Execução de contrato (art. 7º, V) e obrigação legal (art. 7º, II) |
| Guarda de registros de acesso e de dados fiscais/financeiros | Obrigação legal (art. 7º, II) |
| Compartilhar suas estatísticas com o professor que o indicou | **Consentimento** específico e revogável (art. 7º, I); para menores de 18 anos, **autorização do responsável legal** |
| Pedir a data de nascimento, aplicar as regras por idade, pedir, registrar e permitir revogar a autorização do responsável, e enviar e-mails ao responsável (pedido, confirmação e aviso) | Proteção do melhor interesse da criança e do adolescente e cumprimento de obrigação legal ou regulatória (LGPD, art. 14 e art. 7º, II); para crianças, **consentimento específico e em destaque** de um dos pais ou do responsável (art. 14, §1º). O e-mail do responsável é usado só para isso |
| Receber e tratar denúncias de correções de IA e de erros em questões | Legítimo interesse (art. 7º, IX) e segurança do Serviço |
| Segurança, prevenção a fraude e abuso, diagnóstico de falhas | Legítimo interesse (art. 7º, IX), com análise de impacto e sem prejudicar seus direitos |
| Registrar seus aceites de Termos e Política | Obrigação legal e exercício regular de direitos (art. 7º, II e VI) |

Não vendemos dados, **não fazemos perfilamento comportamental nem publicidade comportamental**.

## 4. Com quem compartilhamos (operadores)

Estes provedores tratam dados em nosso nome, na medida necessária:

| Provedor | O que recebe |
|---|---|
| **Supabase** (banco, autenticação, funções, armazenamento) | conta, perfil, progresso, respostas, redações, vínculo com professor, consentimentos, registros de pagamento (valores e IDs de transação, sem cartão) e aceites |
| **Cloudflare** (hospedagem web e entrega de conteúdo) | dados de rede necessários para entregar o app web (como IP), conteúdo servido |
| **Provedores de IA** (Groq e Cloudflare Workers AI; o Google Gemini não é usado) | apenas tema, textos de apoio, texto da redação e critérios, **sem seus identificadores**; para menores de 18 anos, somente nas condições do item 5 |
| **Resend** (e-mails transacionais) | seu e-mail, o e-mail do responsável (quando há pedido de autorização) e o conteúdo da mensagem (por exemplo, o código de confirmação ou o link de autorização) |
| **Google** e **Apple** (login) | os provedores recebem o pedido de login e nos devolvem nome, e-mail e identificador, conforme sua autorização; a Apple também recebe a revogação do token quando você exclui a conta. Valem as políticas deles |
| **Apple (App Store)** e **Google Play** | dados da compra/assinatura feita na respectiva loja, conforme as políticas delas; não vemos seu cartão |
| **Mercado Pago** | dados de pagamento na web (cartão ou Pix), tratados pelo Mercado Pago; não vemos seu cartão |
| **Professor parceiro** (só com seu consentimento) | apenas estatísticas de desempenho, item 9 |

Também podemos divulgar dados quando a lei ou ordem de autoridade exigir.

## 5. Correção de redação e provedores de IA

- **Situação atual: a correção de redação por IA está disponível** para quem tem acesso Premium ou teste ativo e atende às regras de idade abaixo. A IA serve **exclusivamente** para corrigir redações que você enviar: não há chatbot nem conversa livre. O limite é de **3 correções por dia** por usuário, somado entre todos os provedores.
- **Regras de idade**: adultos podem usar. Para **menores de 18 anos**, a correção por IA só é liberada **com autorização do responsável** (item 10); sem ela, a redação continua salva, nada é enviado ao provedor e nenhuma correção é descontada do limite. [CONDICIONAL-IA18: a migration 20270102000100 aplica hoje o corte de uso (16 anos) à IA; o servidor da 1.3.1 deve aplicar o corte de 18 anos (configurável) antes desta Política ser publicada. Se o corte final for outro, ajustar este item e o item 10.]
- A correção usa **provedores de IA externos**, em ordem de prioridade, com troca automática se o primeiro estiver indisponível ou sem franquia: hoje **Groq** e **Cloudflare Workers AI**. O **Google Gemini** permanece integrado, mas **não é usado** e, em nenhuma hipótese, receberia dados de menores (os termos do plano gratuito dele usam o conteúdo para melhorar produtos e proíbem aplicações usadas por menores de 18 anos). Se mudarmos de provedor, atualizaremos esta Política antes. A escolha entre eles é interna.
- Enviamos **sem identificadores**: nenhum nome, e-mail, ID de conta, data de nascimento ou nome de usuário. O texto da redação, porém, é conteúdo que **você escreveu**; **evite incluir dados pessoais seus ou de terceiros**. Não registramos em nossos logs o texto da redação nem a resposta completa da IA; guardamos apenas contagens de uso e códigos de erro, sem conteúdo. A redação e a correção ficam guardadas na sua conta para seu histórico.
- Segundo a documentação oficial dos provedores consultada em 01/12/2026: a **Cloudflare** informa que o conteúdo processado no Workers AI não é usado para treinar modelos e que, na inferência padrão, entradas e saídas não são retidas depois da resposta (pode haver retenção se recursos como o AI Gateway, com registro ou cache, forem ligados; **não os usamos**: chamamos a API do Workers AI diretamente); a **Groq** informa que, por padrão, não retém dados de inferência, que pode manter registros temporários por até 30 dias para confiabilidade e prevenção de abuso, que oferece a opção de retenção zero (ZDR) e que, pelo contrato, não pode usar entradas e saídas para treinar modelos sem permissão do cliente; a Groq guarda dados em nuvem nos Estados Unidos. [CONDICIONAL-ZDR: se a retenção zero da Groq for ativada na conta antes da publicação, acrescentar "e a retenção zero está ativada na nossa conta"; se não for ativada, remover este marcador e manter o texto acima.] Esses provedores podem processar dados fora do Brasil. Não controlamos esses prazos.
- A correção é **gerada por inteligência artificial**, pode conter erros e é **apoio ao estudo e estimativa de treino, não nota oficial do ENEM** nem parecer de banca ou professor. Se preferir, não use a correção por IA: o restante do app não depende dela.
- **Denúncia dentro do app**: no resultado da correção, o botão **"Denunciar esta correção"** permite informar que ela é incorreta, ofensiva ou inadequada (com texto opcional de até 500 caracteres). Cada correção pode ser denunciada uma vez; as denúncias são analisadas pelo administrador e usadas para melhorar o serviço. Você também pode escrever para marketing@lucksrei.com.

## 6. Transferência internacional

O banco de dados e a autenticação (Supabase) ficam na região São Paulo (sa-east-1, AWS). Nossos provedores (como Supabase, Cloudflare, Resend, Google, Apple, Mercado Pago e, para a correção por IA, Groq e Cloudflare) podem processar dados em outros países, inclusive fora do Brasil, como os Estados Unidos. Essas transferências observam os arts. 33 e seguintes da LGPD e a Resolução CD/ANPD nº 19/2024 e dependem dos acordos de tratamento de dados que cada provedor publica. Pelo que consultamos em 01/12/2026, o acordo da Groq (vigência 15/10/2025) cita cláusulas-padrão da União Europeia, do Reino Unido e da Suíça, e o da Cloudflare (versão 6.4, de 03/04/2026) cita cláusulas-padrão da UE, o Data Privacy Framework e certificações CBPR/PRP; **não identificamos nesses acordos uma cláusula específica para a LGPD**. Por isso adotamos medidas de minimização (envio sem identificadores, sem dados de contato) e, para menores, autorização do responsável antes de qualquer envio à IA. Você pode pedir mais informações pelo canal de atendimento.

## 7. Retenção

- **Conta, perfil, progresso, redações e data de nascimento**: enquanto a conta existir; apagados na exclusão (item 8).
- **E-mail do responsável**: apagado quando o pedido vence (7 dias), é cancelado ou substituído, e sempre que a conta é excluída; enquanto a autorização estiver ativa, é mantido para enviarmos confirmações e avisos ao responsável.
- **Registro das autorizações do responsável** (escopos, datas, versão do texto, hash de IP): enquanto a conta existir, para comprovar o consentimento e permitir a revogação; apagado com a conta.
- **Denúncias de correção ou de questão**: enquanto a conta existir; a denúncia de correção não contém o texto da redação.
- **Registros de acesso**: **6 meses**, por obrigação legal (Marco Civil da Internet, art. 15).
- **Dados financeiros** (valores, datas, IDs de transação): **anonimizados e preservados** pelo prazo exigido por obrigação legal/fiscal, conforme a legislação fiscal e tributária aplicável.
- **Registro de aceites** dos Termos e da Política: pelo tempo necessário para comprovar o consentimento e o cumprimento de obrigações.
- Dados enviados aos provedores de IA: sem retenção por padrão, segundo a documentação de cada um (a Groq pode manter registros por até 30 dias); não controlamos esse prazo.

## 8. Exclusão de conta

Você pode excluir a conta **no app (Perfil → Excluir conta)** ou pelo link https://lucksrei.com/projects/aura/data-deletion/. Para conta de menor, o **responsável** também pode excluí-la pelo link de autorização (item 10), em duas etapas. A ação é permanente.

- **Apagado**: perfil, data de nascimento, progresso, respostas, redações, vínculos e consentimentos associados, registros de autorização do responsável e o e-mail do responsável, denúncias e dados de login.
- **Revogação de token (Apple)**: se você entrou com Apple, revogamos o token guardado **antes** de apagar a conta (isso vale também quando a exclusão é pedida pelo responsável). Se a Apple não responder, a exclusão **não é concluída** e pode ser tentada de novo.
- **Anonimizado e preservado**: registros financeiros, sem vínculo com você, por obrigação legal.
- **Retido por lei**: registros de acesso por 6 meses.
- A exclusão **não cancela assinaturas feitas em lojas** (Apple/Google): cancele-as na loja.

## 9. Indicação de professor e compartilhamento de desempenho

São coisas **separadas**:

**Vínculo comercial (indicação)**: a indicação de professor é opcional e pode ser feita no cadastro ou depois, em **Minha conta**. O vínculo serve para calcular a comissão do professor sobre pagamentos feitos **depois** do vínculo; ela **não depende** do compartilhamento de desempenho e não muda o preço que você paga. O professor vê, no portal, **indicadores comerciais agregados**, a situação comercial de cada vínculo (teste, assinatura, expirado ou cortesia, e o plano) identificada apenas por um **rótulo pseudônimo**, e as suas comissões. **Não vê** nome, e-mail, estatísticas de estudo, redações, respostas, credenciais nem dados de pagamento.

**Compartilhamento de desempenho (autorização separada)**: vale para usuários de **qualquer idade** e só ocorre com **autorização registrada**. Você liga ou desliga o compartilhamento em **Minha conta → Acompanhamento pelo professor** [CONDICIONAL-UI: confirmar o nome e o caminho do cartão na versão final do app]. Para **menores de 18 anos**, é preciso **antes** a autorização **separada** do **pai, mãe ou responsável legal** para esse compartilhamento (escopo "compartilhamento" do link de autorização, item 10), que o responsável pode revogar **sozinha**, sem afetar o uso do app; revogá-la desliga também o consentimento do aluno. Sem ela o compartilhamento fica **bloqueado** e o professor não vê dados individuais. Para **adultos**, o compartilhamento depende da sua autorização registrada e da elegibilidade verificada por nós; a simples declaração de ser adulto não basta. Com a autorização, o professor vê a **identificação necessária (nome e nome de usuário), questões respondidas, acertos e erros, desempenho por matéria, atividade, evolução e a situação Premium**, e **nunca** e-mail, senha, credenciais, dados de pagamento ou financeiros, nem redação completa. A autorização pode ser revogada **a qualquer momento**, no app, pelo responsável (no caso de menor) ou pelo canal de suporte: a revogação interrompe o acesso do professor aos dados individuais, **sem desfazer o vínculo comercial** nem apagar comissões já geradas. Guardamos o histórico das autorizações, revogações e verificações para fins de comprovação.

## 10. Crianças e adolescentes

O AprovaAura pode ser usado por **pessoas de todas as idades**, inclusive crianças e adolescentes. **Não somos um serviço dirigido a crianças** e não estamos na categoria infantil das lojas; a classificação indicativa de uma loja informa o conteúdo e **não é um limite de idade** para usar o app. Tratamos os dados de crianças e adolescentes **em seu melhor interesse**, conforme o art. 14 da LGPD, e observamos o ECA Digital (Lei nº 15.211/2025) e as orientações da ANPD, em especial o Enunciado CD/ANPD nº 1/2023.

### 10.1 Data de nascimento

- No primeiro acesso à versão 1.3.1 (ou ao criar a conta) pedimos a **data de nascimento** em uma tela neutra: dia, mês e ano, sem valor pré-preenchido e sem indicar idade mínima. Guardamos apenas a data, para saber se há restrição de idade e quando ela termina; **não pedimos documento, foto ou biometria**.
- A data é **informada por você**: não é uma verificação de identidade. Depois de informada por um menor, a data não pode ser alterada no app para uma idade maior (apenas pelo suporte, mediante comprovação razoável).

### 10.2 Regras por idade

- **Menores de 16 anos**: o uso do app depende de **autorização do responsável**. O limite atual é 16 anos; é uma configuração que podemos ajustar, informando aqui, e **não** um limite legal universal.
- **Menores de 18 anos**: o **compartilhamento de desempenho com professor** (item 9) e a **correção por IA** (item 5) dependem de autorização do responsável, em escopos separados.
- **16 e 17 anos**: sem autorização de uso, mas com as exigências acima para compartilhamento e IA.
- **18 anos ou mais**: sem autorização de responsável.
- Enquanto a autorização exigida não existe, a conta de menor fica **sem acesso ao conteúdo e às compras**, podendo apenas informar a idade, pedir a autorização, ver os Termos e esta Política, sair e excluir a conta. O **teste de 72 horas só começa** depois que a exigência for cumprida.
- **Contas antigas** sem data de nascimento continuam funcionando até o app pedir a data; depois seguem as regras acima.

### 10.3 Como pedimos a autorização do responsável

- O menor informa o **e-mail do responsável** (diferente do próprio). Enviamos ao responsável uma mensagem com um **link de uso único, válido por 7 dias**. Quem abre o link vê o nome do menor e o e-mail dele parcialmente ocultado, **declara ser maior de 18 anos e responsável legal** pelo menor e escolhe, **separadamente**, se autoriza o **uso do app** e o **compartilhamento de desempenho com professor** (o compartilhamento é opcional e vem desmarcado).
- Registramos: versão do texto mostrado, escopos, data e hora, método e um hash do IP. O responsável recebe uma **mensagem de confirmação** com a forma de revogar [CONDICIONAL-UI: confirmar que o e-mail de confirmação está implementado na 1.3.1; os modelos de e-mail estão em desenvolvimento separado].
- Se o responsável não responder em 7 dias, o pedido **vence** e o e-mail dele é apagado; o menor pode pedir de novo. Para evitar abuso, limitamos o número de pedidos por conta e por e-mail de responsável.
- Para crianças, o e-mail do responsável é usado **somente** para pedir a autorização (LGPD, art. 14, §3º).

### 10.4 Limite dessa autorização (leia)

**Um e-mail confirmado não é verificação de identidade.** Não conseguimos provar que quem abriu o link é, de fato, adulto ou responsável legal do menor, nem queremos coletar documentos ou biometria de famílias para isso, por respeito à minimização de dados. Fazemos **esforços razoáveis, considerando as tecnologias disponíveis** (LGPD, art. 14, §5º): link de uso único com prazo, declaração do responsável, e-mail diferente do do menor, limites contra abuso e registro. Por isso **não dizemos que a idade ou o responsável foram "verificados"**. Se você acha que houve erro ou uso indevido, fale conosco (marketing@lucksrei.com); podemos rever e, se for o caso, revogar a autorização.

### 10.5 Direitos do responsável

Pelo mesmo link, o responsável pode, **a qualquer momento**: ver a situação; **conceder ou revogar cada autorização separadamente** (revogar o uso volta a bloquear o acesso do menor; revogar o compartilhamento interrompe o acesso do professor); e **excluir a conta** do menor, em duas etapas (item 8). Também pode pedir acesso, correção e exclusão dos dados do menor por marketing@lucksrei.com (item 11).

### 10.6 Compras

Menores sem a autorização exigida não contratam nem restauram assinatura. O pagamento é sempre feito na conta de loja ou no meio de pagamento de quem paga, e o responsável responde pelas assinaturas feitas sob a sua autorização.

### 10.7 Sinais de idade das lojas

Hoje **não usamos** os sinais de idade fornecidos pelas lojas (Play Age Signals e Declared Age Range, da Apple). Se passarmos a usá-los, atualizaremos esta Política e os usaremos **apenas** para adequar a experiência à idade e cumprir a lei, nunca para publicidade, perfilamento ou análise.

### 10.8 Território e COPPA

O AprovaAura é dirigido ao público brasileiro (ENEM, vestibulares e concursos) e, na Google Play, está disponível **somente no Brasil** (conferido no Play Console em 01/12/2026). [CONDICIONAL-TERRITORIO: conferir em App Store Connect > Disponibilidade os países da App Store e ajustar esta frase; se houver distribuição nos EUA, descrever o tratamento da COPPA.] Não nos dirigimos a crianças de outros países. Se um dia o serviço for oferecido nos Estados Unidos ou na União Europeia, atualizaremos esta Política antes e, enquanto não houver método de consentimento parental adequado, o compartilhamento com professor ficará bloqueado para menores de 13 anos fora do Brasil.

### 10.9 Outros compromissos

**Sem perfilamento comportamental e sem publicidade comportamental.** O app não tem anúncios, chat, feed ou interação entre usuários, e não usa recursos de uso compulsivo. A redação enviada à IA não leva identificadores (item 5).

## 11. Seus direitos

Nos termos do art. 18 da LGPD, você pode solicitar: confirmação do tratamento; acesso; correção; anonimização, bloqueio ou eliminação de dados desnecessários; portabilidade; informação sobre compartilhamentos; informação sobre a possibilidade de não consentir e suas consequências; revogação do consentimento; e revisão de decisões automatizadas. Peça pelo canal de privacidade/encarregado. Você também pode reclamar à Autoridade Nacional de Proteção de Dados (ANPD).

## 12. Segurança

Usamos HTTPS, controle de acesso em nível de linha (cada usuário acessa apenas seus dados), senhas não armazenadas em texto puro (credenciais gerenciadas pelo serviço de autenticação), segregação de operadores e acesso administrativo auditado. Nenhum sistema é 100% seguro; em caso de incidente relevante, comunicaremos você e a ANPD conforme a lei.

## 13. Mudanças nesta Política

Mudanças materiais serão avisadas com antecedência e, quando exigido, pediremos novo aceite. Cada versão tem número e data de vigência.
