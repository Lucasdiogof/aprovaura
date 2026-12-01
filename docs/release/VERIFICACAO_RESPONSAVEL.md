> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Verificação do responsável: opções gratuitas, limites e conclusão (01/12/2026)

> Não é parecer jurídico nem revisão profissional. Fontes oficiais e datas: ver `FAMILIAS_REQUISITOS_OFICIAIS.md` (pesquisa de 01/12/2026) e a seção 5 abaixo (reconferência do mesmo dia). **Premissas fixas do dono**: app para todas as idades; sem CAPTCHA; sem serviço pago; limites 16/18 são **configuração provisória** (`age_policy`), **não exigência universal**.

## 1. Conclusão curta

1. **E-mail confirmado NÃO é verificação de identidade.** Prova apenas que alguém controla uma caixa de e-mail. Não prova que é adulto, nem que é pai, mãe ou responsável legal do menor. Os textos públicos (Política 10.4, Termos 3.1) dizem isso e **não usam a palavra "verificado"** para idade ou responsável.
2. **Não existe método gratuito que garanta que o responsável é adulto e que ele é quem diz ser** sem coleta excessiva (documento, biometria, cartão). O padrão legal citado é de "esforços razoáveis, consideradas as tecnologias disponíveis" (LGPD, art. 14, §5), e a minuta do guia da ANPD (plataformas educacionais como baixo risco, menor impacto em privacidade) aponta para minimização, não para checagem documental.
3. O método do app (data neutra + e-mail do responsável + link de uso único + declaração + registro + confirmação) é **esforço razoável gratuito**, a ser descrito honestamente. Enquanto não houver garantia mais forte, **restringir temporariamente uma operação** (item 4), sem proibir menores de usar o app.

## 2. Opções avaliadas

| Opção | Custo | Coleta | O que prova | Limite | Decisão |
|---|---|---|---|---|---|
| **Data de nascimento neutra** (dia/mês/ano, sem dica) | Grátis | Só a data | Nada (autodeclaração) | Menor pode mentir; ANPD a considera pouco confiável para risco maior. FTC e Apple aceitam como triagem | **Usar** (já implementado) |
| **E-mail do responsável + link único (7 dias) + declaração "maior de 18 e responsável"** | Grátis (Resend, já usado) | E-mail do responsável (apagado ao vencer/cancelar) | Controle da caixa de e-mail; manifestação específica e registrada | Não prova idade nem parentesco; menor pode criar e-mail secundário | **Usar** como método principal, com a limitação declarada |
| **Mitigações do mesmo método** (e-mail diferente do do menor; limites 1 pedido/5 min, 5/24 h por conta, 10/24 h por e-mail de responsável; token de 256 bits só em hash; hash de IP; texto versionado) | Grátis | Hash de IP e do e-mail | Dificulta abuso em massa, não fraude individual | Sem CAPTCHA (decisão do dono); rota pública sem limite por IP | **Já implementado**; documentar |
| **"E-mail plus"** (2ª etapa: e-mail de confirmação ao responsável com opção de revogar) | Grátis | Nada adicional | Dá ao responsável real a chance de notar e revogar | A FTC só aceita o e-mail plus se a informação da criança **não for divulgada a terceiros** (professor é terceiro) | **Usar** (e-mail de confirmação previsto para a 1.3.1; confirmar com a frente de e-mails) |
| **Sinais das lojas** (Play Age Signals; Apple Declared Age Range) | Grátis (custo não declarado nas páginas) | Faixa etária do usuário (não do responsável) | Faixa de idade do **menor**, verificada pela loja, só se o usuário/responsável compartilha; no Brasil a Play informa retorno obrigatório a partir de janeiro de 2027 | Não prova quem é o responsável; uso restrito (sem analytics/ads); API Play em beta; Apple instável no Brasil segundo relatos não oficiais | **Camada futura**, não integrada na 1.3.1 (a Política diz que hoje não usamos) |
| **Controles parentais da loja** (Family Link, Family Sharing, aprovação de compra) | Grátis (já existe) | Nenhuma | O responsável da família já foi aceito pela loja | Só cobre quem compra; não cobre o uso gratuito; não cobre o compartilhamento com professor | **Sinal complementar**; citado na Política |
| **Login gov.br / credenciais verificáveis** | Não confirmado para entes privados | CPF/atributos | Identidade e maioridade em níveis prata/ouro | Integração para o setor privado depende de credenciamento [NÃO CONFIRMADO]; coleta de identidade | **Não adotar agora**; reavaliar se a ANPD exigir (item 5) |
| Cartão, microtransação, Pix de prova | Pago (taxas) | Dados financeiros | Pagador adulto (cartão) | Exclui famílias sem cartão; coleta financeira; regra "sem serviço pago" | **Descartar** |
| Documento oficial, selfie, estimativa facial, SMS | Pago/complexo | Alta (biometria, documento) | Alta confiança | Excessivo para app de baixo risco; contraria minimização | **Descartar** |

## 3. Limites que precisam permanecer visíveis

- A autorização é **registro de uma manifestação feita por e-mail**; ela serve para o melhor interesse e para mostrar esforço razoável, não como prova em juízo de parentesco.
- Um menor pode usar o próprio e-mail secundário como "responsável"; o app só impede o mesmo e-mail da conta.
- Autodeclaração de data adulta no cadastro não é detectável. Contas legadas sem data seguem permitidas até a ativação gradual (`unknown_blocked_since`).
- COPPA: se houver usuário de 13 anos ou menos nos EUA (hoje a Play está só no Brasil; App Store a conferir), e-mail plus não cobre divulgação a terceiros. Sem método gratuito que cubra, o compartilhamento com professor para menores de 13 **fora do Brasil** deve ficar bloqueado (já na Política 10.8).
- O guia definitivo da ANPD de mecanismos de aferição **não consta como publicado** na página oficial consultada em 01/12/2026 (a página diz que ainda vale a versão preliminar de março/2026; definitivo previsto na etapa II, ago/2026; fiscalização focada em aferição de idade a partir de jan/2027). A classificação "educacional = baixo risco" vem da **minuta**; reconferir antes de afirmar.

## 4. Qual operação restringir temporariamente se não houver garantia (sem proibir menores)

Ordem de recomendação, da mais indicada para a menos:

1. **Compartilhamento de desempenho individual com professor para menores** (divulgação a terceiro de dados identificáveis): é o ponto em que um responsável falso causa mais dano e que o COPPA não cobre com e-mail plus. Recomendação: manter o **bloqueio rígido para menores de 13 anos fora do Brasil** e, no Brasil, manter a exigência de autorização separada do responsável (já implementada) **somada** ao e-mail de confirmação com revogação (e-mail plus). Se o dono não quiser aceitar o risco residual de e-mail falso, **desligar o compartilhamento para menores de 18** até haver sinal adicional (por exemplo, sinal de loja ou credencial verificável). Uso comum do app por menores com autorização **não é restringido**.
2. **Correção por IA para menores**: mesmo com autorização do responsável, a conclusão por provedor é "não comprovado" (`IA_PROVEDORES_MENORES.md`). Recomendação: mantê-la **desligada para menores** (padrão atual, `enabled=false`) até decisão do dono. Menores continuam usando todo o restante.
3. **Compra/assinatura por menor sem autorização**: já bloqueada.
Nada disso proíbe menores de usar questões, simulados, progresso e histórico.

## 5. Reconferência normativa de 01/12/2026 (resumo)

- ECA Digital: vigência de 17/03/2026 (art. 41-A, texto do Planalto); âmbito inclui serviços de "acesso provável" por crianças e adolescentes (art. 1º, parágrafo único); art. 9º, §1º veda autodeclaração para verificação de idade em acesso a conteúdo/serviço **restrito** (impróprio/proibido); art. 24 está no capítulo "Das Redes Sociais" (não se aplica ao AprovaAura sem chat/feed). Fonte: https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm
- ANPD, cronograma: etapa I (mar/2026) orientações preliminares; etapa II (ago/2026) guia definitivo e adaptação até nov/2026; etapa III (jan/2027) fiscalização focada em aferição de idade. Fonte: https://www.gov.br/anpd/pt-br/assuntos/eca-digital/eca-digital-english
- Play Age Signals: API ainda "beta"; termos de out/2025 (uso só para experiências adequadas à idade; proibido para anúncios, marketing, perfilamento, análise); Brasil "a partir de janeiro de 2027" retorno obrigatório (data exata do dia **não informada** na página oficial); as notas de versão informam que a API já retorna sinais a usuários elegíveis no Brasil desde 17/03/2026. Fontes: https://developer.android.com/google/play/age-signals/overview e https://developer.android.com/distribute/age-appropriate-experiences/regional-protections

## 6. Pendências do dono

1. Aceitar ou não o risco residual do e-mail (decisão de produto) e escolher a restrição do item 4.
2. Parecer humano (se desejar) sobre suficiência do método para crianças de até 12 anos no Brasil (art. 14 §§1º e 5º).
3. Reconferir o guia definitivo da ANPD antes da ativação.
