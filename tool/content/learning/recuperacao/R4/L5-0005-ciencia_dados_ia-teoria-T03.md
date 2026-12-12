## Ideia central

Sistemas de inteligência artificial aprendem padrões a partir de dados e passam a influenciar decisões sobre pessoas: crédito, seleção de emprego, atendimento de saúde, policiamento. Uso responsável significa reduzir os danos possíveis dessas decisões. Os documentos de referência convergem em princípios como **justiça e não discriminação**, **transparência e explicabilidade**, **responsabilização**, **privacidade**, **segurança e robustez** e **supervisão humana**.

## Princípios de referência

- **UNESCO, Recomendação sobre a Ética da Inteligência Artificial (2021)**: adotada pelos Estados-membros, lista entre seus princípios proporcionalidade e não causar dano, segurança, privacidade e proteção de dados, responsabilidade e prestação de contas, transparência e explicabilidade, supervisão e decisão humanas, e justiça e não discriminação.
- **NIST, AI Risk Management Framework 1.0 (2023)**: guia voluntário que organiza a gestão de riscos em quatro funções: **governar**, **mapear**, **medir** e **gerenciar**.

Os nomes variam, mas o núcleo é estável: saber o que o sistema faz, com que dados, com que erros, para quem, e quem responde por ele.

## Viés algorítmico

Viés é um erro sistemático que prejudica certos grupos. Pode nascer em várias etapas:

- **nos dados**: amostra que não representa a população atendida, rótulos que repetem decisões discriminatórias do passado;
- **na modelagem**: escolha de variáveis, de métricas de sucesso e de limiares de decisão;
- **no uso**: aplicar o modelo a um contexto diferente daquele em que foi treinado.

Retirar o atributo sensível (raça, sexo) **não basta**: outras variáveis podem funcionar como **proxy**. O CEP, por exemplo, pode refletir renda e composição racial de um bairro. A detecção exige medir o desempenho **por subgrupo** e auditar periodicamente. Existem várias definições matemáticas de justiça (taxas iguais de aprovação, taxas iguais de erro etc.), e em geral não é possível satisfazer todas ao mesmo tempo: escolher qual priorizar é decisão que precisa ser justificada.

## Transparência e explicabilidade

Modelos simples, como árvores de decisão curtas e regressões, são **interpretáveis**: dá para ver por que decidiram. Modelos complexos (redes neurais profundas, grandes conjuntos de árvores) costumam ser chamados de "caixa-preta" e dependem de técnicas de **explicação a posteriori**, que produzem aproximações do comportamento do modelo, não o raciocínio exato. Transparência inclui também documentar finalidade, dados de treino, limitações e desempenho conhecido.

## Privacidade e a LGPD

No Brasil, sistemas que tratam dados pessoais seguem a **Lei 13.709/2018 (LGPD)**:

- o tratamento precisa de uma das **bases legais** do art. 7º e deve respeitar os princípios do art. 6º, entre eles finalidade, adequação, necessidade e **não discriminação**;
- o art. 20 garante ao titular o direito de pedir **revisão de decisões tomadas unicamente com base em tratamento automatizado** que afetem seus interesses, como as que definem perfil pessoal, profissional, de consumo ou de crédito;
- dado **anonimizado**, que não permite identificar a pessoa por meios razoáveis, não é considerado dado pessoal, salvo se a anonimização puder ser revertida (art. 12);
- na **pseudonimização** (definida no art. 13, §4º, dentro das regras sobre estudos em saúde pública), o dado perde a possibilidade de associação a uma pessoa, a não ser pelo uso de informação adicional que o controlador mantém separada, em ambiente controlado e seguro; como a reidentificação continua possível, a leitura corrente é que o dado pseudonimizado segue sendo dado pessoal.

Minimizar os dados coletados e restringir o acesso reduzem o risco desde o projeto.

## Regulação baseada em risco

O **Regulamento (UE) 2024/1689**, da União Europeia, classifica sistemas pelo risco: algumas práticas são **proibidas**, sistemas de **alto risco** têm obrigações reforçadas (gestão de riscos, qualidade dos dados, documentação, supervisão humana) e outros têm deveres de **transparência**. As obrigações entram em vigor de forma escalonada, e parte dos prazos foi objeto de proposta de adiamento pela própria União Europeia em 2025 e 2026. No Brasil, o PL 2338/2023 foi aprovado no Senado em dezembro de 2024 e enviado à Câmara dos Deputados em 2025; enquanto não houver lei específica, valem a LGPD e as normas setoriais.

## Exemplo resolvido

Um banco usa um modelo para aprovar crédito. A auditoria encontra: taxa de aprovação de 70% no grupo A e 45% no grupo B, com renda e histórico de pagamento parecidos entre os grupos. O modelo não usa raça, mas usa o CEP.

1. **Diagnóstico**: a diferença persiste com perfis financeiros parecidos, o que sugere viés; o CEP é candidato a proxy.
2. **Medição**: comparar, por grupo, aprovação e taxa de erro (bons pagadores recusados). Se o grupo B tem mais recusas indevidas, o dano está confirmado.
3. **Correção**: testar o modelo sem o CEP ou com variáveis menos correlacionadas a grupo; reavaliar o limiar; documentar a métrica de justiça escolhida e o motivo.
4. **Governança**: manter canal para o cliente pedir revisão da decisão automatizada (LGPD, art. 20), registrar quem aprovou o modelo e repetir a auditoria periodicamente.

## Erros comuns

1. **"Retirei o atributo sensível, então o modelo é justo."** Proxies reintroduzem a discriminação; é preciso medir por grupo.
2. **"Alta acurácia geral garante tratamento justo."** A média pode esconder erros concentrados num subgrupo pequeno.
3. **"Explicação a posteriori mostra exatamente como o modelo decide."** É uma aproximação, útil e limitada.
4. **"Dado pseudonimizado deixa de ser dado pessoal."** Enquanto houver como reidentificar, continua sendo.
5. **"A responsabilidade é do algoritmo."** Responde quem desenvolve, contrata ou usa o sistema.

## Em resumo

- Princípios recorrentes: justiça, transparência, responsabilização, privacidade, robustez, supervisão humana.
- Viés pode vir dos dados, da modelagem ou do uso; proxies tornam insuficiente apagar o atributo sensível.
- LGPD: base legal, princípios (inclusive não discriminação) e revisão de decisões automatizadas (art. 20).
- Regulação baseada em risco: práticas proibidas, alto risco com obrigações, transparência.
- Dica de prova: desconfie de afirmações absolutas ("elimina o viés", "sempre explicável").
