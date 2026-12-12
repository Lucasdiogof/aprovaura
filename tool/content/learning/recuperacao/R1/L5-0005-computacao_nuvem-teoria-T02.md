## Ideia central

Na computação em nuvem há duas classificações independentes. O **modelo de serviço** (IaaS, PaaS, SaaS) diz **o que** é contratado e quem administra cada camada. O **modelo de implantação** diz **para quem** a infraestrutura é provisionada e onde ela fica. A definição de referência, do NIST (SP 800-145), lista quatro modelos de implantação: privada, comunitária, pública e híbrida.

## Os quatro modelos de implantação

**Nuvem privada.** A infraestrutura atende com exclusividade a **uma organização**, que pode ter vários consumidores internos (secretarias, filiais, unidades de negócio). Pode ser possuída e operada pela própria organização, por um terceiro ou pelos dois, e ficar dentro ou fora das instalações dela.

**Nuvem comunitária.** Atende com exclusividade a um **grupo de organizações com preocupações em comum**: missão, requisitos de segurança, políticas, exigências de conformidade. Pode ser gerida por uma ou mais dessas organizações, por terceiro ou por combinação deles, dentro ou fora das instalações.

**Nuvem pública.** É provisionada para **uso aberto ao público em geral**. O dono e operador pode ser uma empresa, uma instituição acadêmica, um órgão de governo ou uma combinação deles, e ela fica nas instalações do provedor.

**Nuvem híbrida.** É a **composição de duas ou mais infraestruturas distintas** (privada, comunitária ou pública) que continuam sendo entidades separadas, mas são ligadas por tecnologia, padronizada ou proprietária, que permite **portabilidade de dados e de aplicações**. O exemplo clássico é o transbordamento de carga (*cloud bursting*): quando a demanda passa da capacidade da nuvem privada, o excedente roda temporariamente na pública.

## Como os dois eixos se combinam

Qualquer modelo de serviço pode existir em qualquer modelo de implantação:

| | IaaS | PaaS | SaaS |
|---|---|---|---|
| Pública | máquinas virtuais alugadas de um provedor aberto ao público | plataforma de execução de aplicações do provedor | correio eletrônico corporativo oferecido a qualquer cliente |
| Privada | servidores virtualizados com autosserviço só para o órgão | plataforma interna para as equipes do próprio órgão | sistema de protocolo oferecido às secretarias do mesmo órgão |

Por isso "SaaS" não é sinônimo de "nuvem pública", e "nuvem privada" não é sinônimo de "datacenter próprio".

## Critérios de escolha

- **Controle e isolamento** (dados sigilosos, exigência regulatória forte): favorecem a privada ou a comunitária.
- **Requisitos compartilhados** por um conjunto de instituições (por exemplo, órgãos de um mesmo setor): comunitária, que divide custos sem abrir mão de regras comuns.
- **Custo inicial baixo e elasticidade ampla**: pública, com pagamento pelo uso.
- **Combinar os dois mundos** mantendo portabilidade: híbrida.

A escolha não elimina responsabilidades: na pública, o cliente continua cuidando de acessos, configurações e dados.

## Exemplo resolvido

Classifique cada situação.

1. Uma universidade contrata de terceiro um ambiente hospedado no datacenter do fornecedor, de uso exclusivo dela, com autosserviço para os departamentos. **Privada**: o critério é a exclusividade de uso, não o local nem o dono do equipamento.
2. Cinco tribunais compartilham uma infraestrutura de nuvem com requisitos de segurança e normas comuns, sem acesso para o público. **Comunitária**: exclusividade para um grupo com preocupações compartilhadas.
3. Uma loja virtual mantém o sistema de pedidos na sua nuvem privada e, na semana de descontos, desvia o excesso de acessos para um provedor público, com as mesmas imagens de aplicação e sincronização de dados. **Híbrida**: duas infraestruturas distintas, ligadas por tecnologia que dá portabilidade.
4. Uma empresa mantém servidores próprios e, separadamente, usa um serviço de e-mail de um provedor público, sem integração entre os dois ambientes. **Não** é, por isso, uma nuvem híbrida: são usos paralelos, sem composição nem portabilidade. Os servidores próprios só seriam nuvem privada se tivessem as características de nuvem (autosserviço, elasticidade, medição).

## Erros comuns

1. **Igualar privada a "dentro de casa".** A privada pode ficar no datacenter de um terceiro; o que a define é o uso exclusivo de uma organização.
2. **Chamar de híbrida qualquer mistura de ambientes.** Sem ligação tecnológica que permita portabilidade, há apenas dois ambientes paralelos.
3. **Misturar os eixos.** IaaS, PaaS e SaaS respondem "o que se contrata"; privada, comunitária, pública e híbrida respondem "para quem e onde".
4. **Supor que a pública dispensa cuidados de segurança do cliente.** Credenciais, permissões e dados continuam sob responsabilidade de quem contrata.

## Em resumo

- Quatro modelos de implantação (NIST SP 800-145): privada, comunitária, pública e híbrida.
- Privada e comunitária: uso exclusivo (uma organização; um grupo com interesses comuns), dentro ou fora das instalações.
- Pública: aberta ao público, nas instalações do provedor.
- Híbrida: composição de infraestruturas distintas com portabilidade de dados e aplicações.
- Dica de prova: identifique primeiro **quem pode usar** a infraestrutura; local e propriedade dos equipamentos raramente decidem a questão.
