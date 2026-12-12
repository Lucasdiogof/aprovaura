## Ideia central

**Gestão de serviços de TI** (ITSM) trata a TI como provedora de **serviços** que ajudam o cliente a alcançar resultados. O **ITIL** é o conjunto de boas práticas mais usado para isso. No ITIL 4, serviço é um meio de possibilitar a **cocriação de valor**, facilitando resultados que o cliente quer alcançar sem que ele tenha de gerenciar custos e riscos específicos. A ideia que mais cai em prova: **incidente** restaura o serviço; **problema** elimina a causa.

## Sistema de valor de serviço (ITIL 4)

O ITIL 4, publicado em 2019, organiza a gestão de serviços no **Sistema de Valor de Serviço** (SVS), que transforma demanda e oportunidade em valor. Seus componentes:

- **princípios orientadores** (por exemplo: foco no valor, começar de onde você está, progredir iterativamente com feedback, colaborar e promover visibilidade, pensar e trabalhar de forma holística, manter a simplicidade e a praticidade, otimizar e automatizar);
- **governança**;
- **cadeia de valor de serviço**;
- **práticas**;
- **melhoria contínua**.

A **cadeia de valor** tem seis atividades: **planejar**, **melhorar**, **engajar**, **desenho e transição**, **obter/construir** e **entregar e suportar**. Elas não formam uma sequência fixa: combinam-se em fluxos de valor diferentes conforme a demanda. As **práticas** (34 no ITIL 4) substituíram os "processos" da versão anterior como unidade de organização.

O ITIL 4 também considera **quatro dimensões** da gestão de serviços: organizações e pessoas; informação e tecnologia; parceiros e fornecedores; fluxos de valor e processos.

Na **versão 3**, o ITIL se organizava num ciclo de vida de cinco estágios: estratégia, desenho, transição, operação e melhoria contínua de serviço. Em 2026 a PeopleCert, atual detentora do ITIL, lançou o **ITIL (Versão 5)**, apresentado como evolução do ITIL 4, com lançamento em fases. Editais costumam indicar a versão cobrada; os conceitos abaixo valem para o ITIL 4.

## Conceitos estáveis de prova

- **Incidente**: interrupção não planejada ou redução da qualidade de um serviço. Objetivo: **restaurar** o serviço o mais rápido possível, ainda que com solução de contorno.
- **Problema**: causa, real ou potencial, de um ou mais incidentes. Objetivo: **identificar e eliminar** a causa, ou reduzir sua probabilidade e impacto.
- **Erro conhecido**: problema já analisado, com causa identificada, ainda não resolvido em definitivo; costuma ter **solução de contorno** registrada.
- **Requisição de serviço**: pedido do usuário que faz parte do serviço normal (acesso, senha, equipamento), tratado por fluxo padronizado.
- **Mudança**: adição, modificação ou remoção de algo que possa afetar serviços. Tipos: **padrão** (pré-autorizada, baixo risco), **normal** (avaliada e autorizada) e **emergencial** (implementada o quanto antes, com avaliação e autorização aceleradas, nunca sem controle).
- **Item de configuração** e **CMDB**: componentes que precisam ser gerenciados e a base que registra esses itens e seus relacionamentos.
- **Catálogo de serviços**: informação estruturada sobre os serviços disponíveis.
- **SLA** (acordo de nível de serviço): entre provedor e cliente; **OLA** (acordo de nível operacional): entre áreas internas do provedor; **contrato de apoio** (*underpinning contract*): com fornecedor externo.

O ITIL é modelo de boas práticas: não se certifica uma organização "em ITIL". Para certificação organizacional de gestão de serviços existe a norma **ISO/IEC 20000-1**.

## Exemplo resolvido

Segunda-feira, 9h: o sistema de ponto eletrônico de um órgão fica fora do ar. Classifique as ações.

1. A central de serviços registra os chamados e o técnico reinicia o servidor de aplicação; às 9h40 o sistema volta. **Gerenciamento de incidente**: serviço restaurado, ainda sem saber a causa.
2. O mesmo travamento ocorreu três vezes no mês. Abre-se um registro para investigar. **Gerenciamento de problema**.
3. A análise mostra vazamento de memória numa biblioteca; enquanto não há correção, a orientação é reiniciar o serviço toda madrugada. **Erro conhecido** com **solução de contorno**.
4. A correção definitiva exige atualizar a biblioteca em produção, avaliada e aprovada antes da implantação. **Mudança normal**.
5. Um servidor pede acesso ao relatório de frequência da sua equipe. **Requisição de serviço**, não incidente: nada está quebrado.

## Erros comuns

1. **Dizer que o incidente busca a causa raiz.** Incidente restaura; quem investiga a causa é o problema.
2. **Tratar todo chamado como incidente.** Pedidos de acesso ou de equipamento são requisições de serviço.
3. **Achar que mudança emergencial dispensa controle.** Ela tem fluxo acelerado, com autorização e registro.
4. **Trocar OLA por contrato de apoio.** OLA é interno; contrato de apoio é com terceiro.
5. **Dizer que a organização é certificada em ITIL.** Certificam-se pessoas no ITIL; a organização se certifica na ISO/IEC 20000-1.

## Em resumo

- ITIL 4: sistema de valor de serviço com princípios, governança, cadeia de valor, práticas e melhoria contínua.
- Cadeia de valor: planejar, melhorar, engajar, desenho e transição, obter/construir, entregar e suportar.
- Incidente restaura; problema elimina a causa; erro conhecido tem causa identificada e solução de contorno.
- SLA com o cliente, OLA interno, contrato de apoio com fornecedor.
- Dica de prova: ao ler o caso, pergunte se o objetivo é **voltar a funcionar** (incidente) ou **não acontecer de novo** (problema).
