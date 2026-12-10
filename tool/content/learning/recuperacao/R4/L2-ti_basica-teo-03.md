## Ideia central

A **Lei Geral de Proteção de Dados Pessoais** (Lei 13.709/2018, LGPD) regula o tratamento de dados de **pessoas naturais** por pessoas físicas e jurídicas, de direito público ou privado, inclusive em meios digitais. Para quem trabalha com TI, a lei se traduz em três perguntas: **quem responde** pelo tratamento (controlador, operador, encarregado), **que medidas de segurança** são devidas (arts. 46 a 50) e **o que fazer quando há incidente** (art. 48). As bases legais e os direitos do titular em detalhe ficam com a legislação específica; aqui o foco é a aplicação técnica.

## Conceitos que a TI precisa dominar (art. 5º)

- **Dado pessoal**: informação relacionada a pessoa natural identificada ou identificável. Endereço IP, identificador de dispositivo e geolocalização podem ser dados pessoais quando permitem chegar a alguém.
- **Dado pessoal sensível**: origem racial ou étnica, convicção religiosa, opinião política, filiação a sindicato ou a organização religiosa, filosófica ou política, saúde, vida sexual, dado genético ou biométrico, quando vinculado a uma pessoa natural. Uma base de biometria facial, portanto, é dado sensível.
- **Dado anonimizado**: não permite identificar o titular por meios técnicos razoáveis; não é dado pessoal, salvo se a anonimização puder ser revertida (art. 12).
- **Tratamento**: qualquer operação com dados pessoais: coleta, armazenamento, acesso, cópia, transferência, eliminação etc. Fazer backup de uma base de clientes é tratamento.

## Papéis

- **Controlador**: pessoa natural ou jurídica a quem competem as **decisões** sobre o tratamento (para que e como).
- **Operador**: quem realiza o tratamento **em nome do controlador**, seguindo suas instruções. O provedor de nuvem que hospeda a base de uma empresa costuma ser operador.
- **Encarregado**: pessoa indicada como **canal de comunicação** entre controlador, titulares e a autoridade nacional (ANPD); recebe reclamações e orienta a equipe (art. 41).

## Segurança e boas práticas (arts. 46 a 50)

- Os agentes de tratamento devem adotar **medidas técnicas e administrativas** para proteger os dados contra acessos não autorizados e contra destruição, perda, alteração ou difusão acidentais ou ilícitas (art. 46).
- Essas medidas devem ser observadas **desde a concepção** do produto ou serviço até a sua execução (art. 46, §2º): a ideia conhecida como privacidade desde a concepção.
- O dever de segurança alcança todos os que intervêm no tratamento e **continua depois do fim** dele (art. 47).
- Os sistemas devem ser estruturados para atender aos requisitos de segurança e de boas práticas (art. 49), e controladores e operadores podem adotar regras de boas práticas e de governança (art. 50).

Na prática: controle de acesso por perfil, criptografia de dados em repouso e em trânsito, registro de acessos (*logs*), minimização dos dados coletados, pseudonimização quando possível, contratos com operadores e plano de resposta a incidentes.

## Incidente de segurança (art. 48)

O **controlador** deve comunicar à **ANPD** e ao **titular** o incidente de segurança que possa acarretar **risco ou dano relevante** aos titulares. A comunicação deve informar, no mínimo: a natureza dos dados afetados, os titulares envolvidos, as medidas técnicas e de segurança utilizadas, os riscos, os motivos de eventual demora e as medidas adotadas para reverter ou mitigar os efeitos (art. 48, §1º). A ANPD avalia a gravidade e pode determinar providências, como ampla divulgação do fato (art. 48, §2º).

O prazo foi fixado pelo **Regulamento de Comunicação de Incidente de Segurança** (Resolução CD/ANPD nº 15/2024): **três dias úteis**, contados do conhecimento de que o incidente afetou dados pessoais, ressalvado prazo diferente em legislação específica; para agentes de pequeno porte, o prazo é em dobro.

## Direitos do titular em uma linha

O titular pode obter do controlador confirmação e acesso, correção, anonimização, bloqueio ou eliminação de dados desnecessários, portabilidade, informação sobre compartilhamento e revogação do consentimento (art. 18). Para a TI, isso exige sistemas capazes de **localizar, exportar, corrigir e apagar** os dados de uma pessoa.

## Exemplo resolvido

Uma clínica usa um sistema em nuvem contratado de uma empresa de software. Um funcionário perde um notebook sem criptografia com a planilha de 2 mil pacientes (nome, CPF e diagnóstico).

1. **Papéis**: a clínica decide sobre o tratamento: é a **controladora**. A empresa de software trata os dados por conta da clínica: **operadora**.
2. **Natureza dos dados**: diagnóstico é dado de saúde, logo **sensível**.
3. **Risco relevante?** Dados sensíveis, em volume considerável e sem criptografia: há risco relevante aos titulares. A clínica deve comunicar a **ANPD** e os **pacientes**, dentro do prazo regulamentar, com as informações do art. 48, §1º.
4. **Falha de segurança**: guardar dado sensível em notebook sem criptografia contraria o dever do art. 46.
5. **Correções**: criptografia de disco, proibição de cópias locais, acesso por perfil e registro de acessos.

## Erros comuns

1. **Trocar controlador por operador.** Quem decide finalidade e meios é o controlador; o operador executa em nome dele.
2. **Achar que todo incidente deve ser comunicado.** A obrigação vale para o que possa causar risco ou dano relevante; os demais devem ser registrados e avaliados.
3. **Dizer que a comunicação cabe ao encarregado ou ao operador.** O dever do art. 48 é do controlador (o encarregado pode ser o canal).
4. **Tratar dado pseudonimizado como anonimizado.** Se dá para reidentificar com informação guardada à parte, continua sendo dado pessoal.
5. **Pensar que a LGPD protege pessoas jurídicas.** Protege titulares pessoas naturais.

## Em resumo

- LGPD protege dados de pessoas naturais; tratamento é qualquer operação com eles.
- Controlador decide; operador executa; encarregado é o canal com titulares e ANPD.
- Segurança desde a concepção e mesmo após o fim do tratamento (arts. 46 e 47).
- Incidente com risco relevante: controlador comunica ANPD e titulares (art. 48), em três dias úteis pela Resolução CD/ANPD nº 15/2024.
- Dica de prova: identifique primeiro **quem decide** sobre o tratamento; daí saem as responsabilidades.
