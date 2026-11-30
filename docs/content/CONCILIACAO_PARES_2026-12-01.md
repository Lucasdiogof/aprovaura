# Pares muito semelhantes: varredura e acoes (01/12/2026)

Varredura em `questions` de producao (10.501; todo o staging remoto ja esta promovido) + pool local nao promovido (289 candidatas). Metodo: MinHash/LSH (128 perms, 3-gramas, Jaccard >= 0,6) e TF-IDF uni+bigramas (cosseno >= 0,80, mesma materia), classificados por codigo (`tool/content/conciliacao/similaridade.py`, `semantica.py`, `aposentar.py`). Nada foi apagado.

## Resumo (uniao das duas varreduras em producao)

| Classe | Pares | Acao |
|---|---|---|
| variacao_parametros | 9855 | MANTER: mesmo molde com numeros/contexto diferentes (testam o mesmo conceito de forma diferente); ex.: lote-0014-v10-090 x v10-094 (comissao com pelo menos um; 5 homens/2 mulheres x 3 engenheiros/2 arquitetos) |
| similaridade_lexical_sem_equivalencia | 859 | MANTER: enunciado parecido, problema/alternativa correta diferentes (inclui coincidencias de resultado) |
| mesmo_conceito_reformulado | 1 | APOSENTAR uma (ver abaixo) |

Aposentadorias aplicadas em producao: **8** (`question_provenance.review_state='aposentada'`, reversivel com `review_state='vigente'`). Criterio: mesmos numeros, mesma correta, mesmo conjunto de alternativas e enunciado com os mesmos tokens (operandos trocados) ou quase identico; nunca se a questao tem historico de usuario.

## Aposentadas

| Materia | Motivo | Sai | Fica | Enunciado (sai) |
|---|---|---|---|---|
| ingles | enunciado_quase_identico | `d4ace74e-8027-59b7-9746-20025ebc8857` | `33cfd354-15d7-5742-a583-36d9ab47a2e4` | Em uma tirinha, o balão de fala de um personagem diz apenas "..." enquanto ele olha para a tela quebrada do ce |
| matematica | operandos_trocados | `9a3bae90-402e-40a3-d3b0-5975dafde081` | `d982fd51-d9fd-3e2e-ff3f-11df02131dfe` | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após algumas horas, estão a 15  |
| matematica | operandos_trocados | `28e324be-d761-464e-7b76-ea5a75c879ee` | `28f10d41-ea8f-bff3-7172-b0945698438e` | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após algumas horas, estão a 45  |
| matematica | operandos_trocados | `67e1e116-08ed-91f8-f14e-b5467dd206f9` | `15e485c5-4d14-926b-0e3e-f9669f48c17b` | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 72 km e o outro 105 k |
| matematica | operandos_trocados | `47ecd8af-fa3a-b2e9-f907-68cb2aec5aa0` | `793ddcfe-740e-e1f6-9e1d-1b93503cd379` | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre 9 km e o outro 15 km |
| matematica | operandos_trocados | `529cfedf-f3be-5a8b-9ab0-f921c3aa289a` | `4d6a75c1-028c-1da5-e464-f0d0086c7cfd` | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre 16 km e o outro 39 k |
| matematica | operandos_trocados | `c27fdbfa-a041-6740-5897-c2087b51d34d` | `4131faad-71e1-3782-7901-60e22945425b` | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 48 km e o outro 70 km |
| matematica | operandos_trocados | `4dd36847-11c7-e54c-43a0-c22f3984481d` | `98ccc248-b994-ef6c-b23a-65eb4014afd2` | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre 33 km e o outro 7 km |

## Variacoes de parametros por materia (todas MANTIDAS)

| Materia | Pares |
|---|---|
| estatistica | 3113 |
| sistemas_operacionais | 1099 |
| logica_programacao | 1008 |
| matematica | 943 |
| informatica | 625 |
| matematica_financeira | 487 |
| fisica | 382 |
| economia | 316 |
| gestao_projetos | 294 |
| dir_eleitoral | 233 |
| geografia | 227 |
| quimica | 158 |
| contabilidade_geral | 150 |
| educacao_financeira | 133 |
| biologia | 83 |
| raciocinio_logico | 80 |
| redes | 73 |
| gestao_processos_qualidade | 66 |
| afo | 54 |
| banco_dados | 53 |
| contabilidade_publica | 46 |
| logistica | 41 |
| dir_penal | 36 |
| auditoria | 25 |
| contabilidade_custos | 22 |
| educacao_fisica | 22 |
| adm_materiais | 22 |
| dir_trabalho | 18 |
| arquitetura_computadores | 17 |
| dir_tributario | 16 |
| dir_proc_civil | 7 |
| legislacao_educacional | 5 |
| conhecimentos_bancarios | 1 |

Observacao: familias com dezenas de variacoes (estatistica, sistemas operacionais, logica de programacao, matematica) sao geradas por molde; manter e a decisao pedida. Se o dono quiser reduzir repeticao, a acao seria limitar a N variacoes por molde nos sorteios (nao feito).

## Similaridade lexical sem equivalencia (MinHash, 79 pares; manter)

| Materia | jp | jf | mesma correta | A | B |
|---|---|---|---|---|---|
| raciocinio_logico | 0.703 | 0.721 | True | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| ingles | 0.543 | 0.714 | True | Em uma tirinha de duas cenas, um gato pensa "Today I will be a good cat" e, na cena seguin | Em uma tirinha de duas cenas, um gato pensa "Hoy seré un buen gato" e, na cena seguinte, a |
| raciocinio_logico | 0.692 | 0.71 | False | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| matematica | 0.59 | 0.686 | True | Em um plano cartesiano, a reta r tem equação 3x + 4y + 15 = 0; o ponto P = (-4, 5). Qual é | Em um plano cartesiano, a reta r tem equação 3x + 4y − 16 = 0; o ponto P = (-1, -1). Qual  |
| biologia | 0.455 | 0.676 | False | Um indivíduo é classificado como heterozigoto para determinada característica quando: | Um indivíduo é classificado como homozigoto para determinada característica quando: |
| raciocinio_logico | 0.652 | 0.671 | False | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| matematica | 0.684 | 0.667 | True | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após alguma | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após alguma |
| matematica | 0.684 | 0.655 | False | Se A = {1, 2, 3} e B = {2, 3, 4}, qual é a união (A ∪ B)? | Se A = {1, 2, 3} e B = {2, 3, 4}, qual é a interseção (A ∩ B)? |
| raciocinio_logico | 0.691 | 0.64 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná |
| matematica | 0.684 | 0.633 | True | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após alguma | Dois navios partem do mesmo porto em rotas retilíneas que formam 60° entre si. Após alguma |
| matematica_financeira | 0.684 | 0.633 | True | Uma duplicata de R$ 3.000 é descontada 4 meses antes do vencimento em uma operação de desc | Uma duplicata de R$ 3.000 é descontada 3 meses antes do vencimento em uma operação de desc |
| banco_dados | 0.6 | 0.63 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {BC → F;  | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {DF → E;  |
| matematica | 0.636 | 0.628 | True | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 1 | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 7 |
| fisica | 0.4 | 0.622 | False | Uma das causas comuns da hipermetropia está relacionada a: | Uma das causas comuns da miopia está relacionada a: |
| raciocinio_logico | 0.682 | 0.616 | False | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br |
| portugues | 0.875 | 0.615 | False | Na frase "A professora explicou a matéria aos alunos", qual termo exerce a função de objet | Na frase "A professora explicou a matéria aos alunos", qual termo exerce a função de objet |
| gestao_projetos | 0.551 | 0.614 | True | Para a migração de um banco de dados, a equipe estimou duração otimista de 17 dias, mais p | Para a montagem de um estande de feira, a equipe estimou duração otimista de 17 dias, mais |
| ingles | 0.371 | 0.614 | True | Em uma tirinha, o personagem diz: "I finally finished my homework... said no student ever. | Em uma tirinha, o personagem diz: "Por fin terminé mi tarea... dijo ningún estudiante jamá |
| raciocinio_logico | 0.662 | 0.613 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br |
| raciocinio_logico | 0.667 | 0.597 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná |
| banco_dados | 0.66 | 0.593 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → E; B | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {AE → F;  |
| matematica | 0.636 | 0.591 | True | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  |
| matematica | 0.636 | 0.591 | True | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  |
| matematica | 0.636 | 0.591 | True | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 4 | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 60°. Um percorre 7 |
| raciocinio_logico | 0.652 | 0.584 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná |
| raciocinio_logico | 0.627 | 0.581 | False | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br |
| raciocinio_logico | 0.647 | 0.579 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| raciocinio_logico | 0.609 | 0.573 | True | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| contabilidade_geral | 0.605 | 0.571 | False | Uma loja comprou 100 unidades a R$ 10 cada e, depois, 100 unidades a R$ 14 cada. Vendeu 80 | Uma loja comprou 100 unidades a R$ 10 cada e, depois, 100 unidades a R$ 14 cada. Vendeu 80 |
| banco_dados | 0.667 | 0.571 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → F; E | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {BF → D;  |
| raciocinio_logico | 0.618 | 0.56 | False | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br |
| raciocinio_logico | 0.614 | 0.558 | True | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br |
| matematica | 0.636 | 0.556 | True | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  | Dois trilheiros saem do mesmo acampamento por caminhos retos que formam 120°. Um percorre  |
| banco_dados | 0.612 | 0.554 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → B; C | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → E; B |
| banco_dados | 0.646 | 0.554 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → F; E | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → F; B |
| raciocinio_logico | 0.618 | 0.553 | False | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| banco_dados | 0.604 | 0.545 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {B → C; D | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → F; A |
| banco_dados | 0.638 | 0.545 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → B; E | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → D; A |
| banco_dados | 0.6 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {BE → C;  | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → D; C |
| banco_dados | 0.6 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → B; B | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {E → A; A |
| banco_dados | 0.6 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → A; F | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → B; E |
| banco_dados | 0.6 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → E; D | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → B; E |
| banco_dados | 0.633 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → E; B | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → E; C |
| banco_dados | 0.6 | 0.544 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → D; A | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {AD → B;  |
| raciocinio_logico | 0.603 | 0.539 | False | Um bolo desapareceu da copa do escritório, e o autor é um dos quatro funcionários: Ana, Br | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| raciocinio_logico | 0.6 | 0.538 | False | Um arquivo sigiloso foi apagado do servidor da empresa, e o autor é um dos quatro funcioná | Uma janela do laboratório foi quebrada, e o autor é um dos quatro funcionários: Ana, Bruno |
| banco_dados | 0.625 | 0.536 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {A → B; B | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → F; F |
| banco_dados | 0.625 | 0.536 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {D → F; E | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {CE → D;  |
| banco_dados | 0.617 | 0.527 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {AE → C;  | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → C; E |
| banco_dados | 0.6 | 0.517 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {E → A; A | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {E → D; B |
| banco_dados | 0.6 | 0.517 | True | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {F → B; B | Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {BD → F;  |
| fisica | 0.643 | 0.512 | True | Dois resistores de 30 Ω e 10 Ω estão ligados em série a uma fonte de 90 V. Qual é a corren | Dois resistores de 10 Ω e 30 Ω estão ligados em série a uma fonte de 90 V. Qual é a corren |
| logica_programacao | 0.611 | 0.5 | False | Uma fila (FIFO) começa vazia e recebe as operações, em ordem: inserir 5, remover, inserir  | Uma pilha (LIFO) começa vazia e recebe as operações, em ordem: inserir 5, remover, inserir |
| fisica | 0.6 | 0.5 | False | A miopia é um defeito visual caracterizado pela dificuldade de: | A hipermetropia é um defeito visual caracterizado pela dificuldade de: |
| biologia | 1.0 | 0.429 | False | Um indivíduo com genótipo "aa" é classificado como: | Um indivíduo com genótipo "AA" é classificado como: |
| quimica | 0.667 | 0.405 | False | As bases, segundo a definição de Arrhenius, são substâncias que, em solução aquosa, libera | Os ácidos, segundo a definição de Arrhenius, são substâncias que, em solução aquosa, liber |
| fisica | 0.625 | 0.385 | False | As lentes convergentes são utilizadas, entre outras aplicações, na correção de qual proble | As lentes divergentes são utilizadas, entre outras aplicações, na correção de qual problem |
| quimica | 0.647 | 0.345 | False | A função orgânica aldeído é caracterizada pela presença do grupo carbonila (C=O) ligado a: | A função orgânica cetona é caracterizada pela presença do grupo carbonila (C=O) ligado a: |
| portugues | 0.929 | 0.341 | False | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo f | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo: |
| informatica | 0.714 | 0.331 | False | Uma empresa faz backup completo no domingo e backup incremental de segunda a sexta, sempre | Uma empresa faz backup completo no domingo e backup diferencial de segunda a sexta, sempre |
| espanhol | 0.6 | 0.321 | False | A palavra "oficina" em espanhol é um falso amigo do português. O que significa? | A palavra "exquisito" em espanhol é um falso amigo do português. O que significa? |
| espanhol | 0.6 | 0.29 | False | A palavra "largo" em espanhol é um falso amigo do português. O que significa? | A palavra "exquisito" em espanhol é um falso amigo do português. O que significa? |
| espanhol | 0.6 | 0.281 | False | A palavra "polvo" em espanhol é um falso amigo do português. O que significa? | A palavra "exquisito" em espanhol é um falso amigo do português. O que significa? |
| espanhol | 0.6 | 0.281 | False | A palavra "oficina" em espanhol é um falso amigo do português. O que significa? | A palavra "largo" em espanhol é um falso amigo do português. O que significa? |
| portugues | 0.692 | 0.27 | False | Assinale a alternativa em que o uso da crase é facultativo: | Assinale a alternativa em que o uso da crase é facultativo, na expressão com "até": |
| portugues | 0.688 | 0.268 | False | Assinale a alternativa em que o uso da crase é facultativo, diante de nome próprio feminin | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo: |
| fisica | 0.6 | 0.263 | False | A hipermetropia pode ser corrigida com o uso de lentes: | A miopia pode ser corrigida com o uso de lentes: |
| portugues | 0.636 | 0.259 | False | Assinale a alternativa em que todas as palavras estão corretamente acentuadas: | Assinale a alternativa em que todas as palavras estão grafadas corretamente. |
| matematica | 0.75 | 0.25 | False | Qual é a fórmula da área de um retângulo? | Qual é a fórmula da área de um círculo? |
| espanhol | 0.6 | 0.25 | False | A palavra "largo" em espanhol é um falso amigo do português. O que significa? | A palavra "polvo" em espanhol é um falso amigo do português. O que significa? |
| portugues | 0.647 | 0.25 | False | Assinale a alternativa em que o uso da crase é facultativo, diante de nome próprio feminin | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo f |
| portugues | 0.692 | 0.237 | False | Assinale a alternativa em que o uso da crase é facultativo: | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo: |
| portugues | 0.643 | 0.237 | False | Assinale a alternativa em que o uso da crase é facultativo: | Assinale a alternativa em que o uso da crase é facultativo, diante de nome próprio feminin |
| portugues | 0.643 | 0.22 | False | Assinale a alternativa em que o uso da crase é facultativo: | Assinale a alternativa em que o uso da crase é facultativo, diante de pronome possessivo f |
| portugues | 0.667 | 0.207 | False | Assinale a frase em que o uso da crase está de acordo com a norma-padrão. | Assinale a frase em que o emprego da crase está de acordo com a norma-padrão. |
| portugues | 0.778 | 0.167 | False | Assinale a alternativa em que "anexo" concorda corretamente com "comprovante": | Assinale a alternativa em que "anexo" concorda corretamente com "certidões": |
| portugues | 0.647 | 0.153 | False | Assinale a alternativa em que a regência verbal está de acordo com a norma-padrão: | Assinale a alternativa em que a concordância verbal está de acordo com a norma-padrão. |
| portugues | 0.647 | 0.134 | False | Assinale a alternativa em que a regência verbal está de acordo com a norma-padrão: | Assinale a alternativa em que a regência nominal está de acordo com a norma-padrão. |
| redacao | 0.647 | 0.128 | False | Assinale a frase em que a concordância verbal está de acordo com a norma-padrão. | Assinale a frase em que a forma verbal está de acordo com a norma-padrão. |
