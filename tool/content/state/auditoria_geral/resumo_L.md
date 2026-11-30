# Resumo auditoria grupo L (legado em producao, n=60) - 30/11/2026

Metodo: primeiro li so enunciado+alternativas (visao sem gabarito), resolvi os 60 e anotei minhas respostas; depois comparei com `gabarito`/`explicacao`. `resolveu_antes=true` em todos. Concordancia com o gabarito: 60/60 (nenhum erro de gabarito; nenhum erro factual encontrado). Fatos/dispositivos citados (Lei 11.340, art. 6 CF, CF 1934, municipios da RMG, obras de Evaristo/Pessoa) vao como "nao conferido" (nao consultei fonte). Item 45 (obedecer os pais): divergencia normativa possivel entre gramaticos, nao tratada como erro.

## Classes
| classe | n |
|---|---|
| boa | 4 (19 falacias, 39 espelho concavo, 40 Vargas 1934, 49 2a Lei Mendel) |
| aceitavel | 26 |
| superficial | 18 |
| obvia | 9 |
| artificial | 3 (15, 17, 59) |
| ridicula / erro | 0 |

Recomendacao: manter 30 (50%), corrigir 25 (42%), descartar 5 (8%: 2, 3, 17, 46, 59). So 30/60 (50%) boa+aceitavel; so 4 (7%) realmente boas.

## Por materia (n pequeno: 3-6 por materia, indicativo apenas)
| materia | n | boa+aceit. | rotulo inflado | media notas |
|---|---|---|---|---|
| espanhol | 5 | 0 | 3 | 1,53 (pior; 2 artificiais, 2 obvias) |
| artes | 5 | 2 | 4 | 2,53 |
| educacao_fisica | 4 | 1 | 2 | 2,75 |
| sociologia | 4 | 1 | 3 | 2,71 |
| quimica | 4 | 1 | 2 | 2,54 |
| historia | 3 | 1 | 2 | 3,17 |
| ingles | 4 | 2 | 2 | 2,46 |
| matematica | 6 | 4 | 4 | 2,33 (itens triviais, 1 passo) |
| filosofia | 5 | 2 | 2 | 3,07 |
| geografia | 4 | 3 | 2 | 2,46 (1 artificial) |
| literatura | 3 | 2 | 1 | 2,94 |
| portugues | 4 | 3 | 2 | 2,58 |
| biologia | 5 | 4 | 3 | 2,93 |
| fisica | 4 | 4 | 2 | 3,04 (melhor) |

Lote: todos `legado_producao` / origem legado (nenhum gerado por codigo), sem `referencias` em nenhum item.

## Padroes sistematicos
- Dificuldade rotulada inflada: 34/60 (57%) com rotulo acima da dificuldade real; 2 abaixo (17, 40). Real: 46 faceis, 14 medias, 0 dificeis. Rotulo "dificil" (18 itens): 18/18 inflados (nenhum e dificil de fato; 3 boas, medias reais). Rotulo "medio" (21): 16 inflados (viram faceis). Rotulo "facil" (21): 0 inflados.
- Distratores caricatos/absurdos: 30/60 com nota de distratores <=2; 29 com distratores claramente absurdos (ex.: "roupa usada por religiosos", "culinaria como linguagem de ruptura", "vida no campo"). So ~1 distrator por item vem de erro real de aluno, e em 12 itens nenhum.
- Comprimento da correta: e a mais longa em 40/60 (67%; acaso = 25%); 36/60 com >=1,25x a media (cinco chegam a 1,8x-2,6x: itens 1, 21, 23, 28, 35, 53).
- Absolutos nos distratores (sempre/apenas/exclusivamente/nenhum/total): 21/60.
- Enunciado que entrega a resposta ou correta que repete texto: ~12 (3, 4, 9, 22, 29, 34, 44, 46, 51, 59 e outros).
- Explicacao de uma linha: 53/60 tem uma frase <=130 caracteres; nota media da explicacao 2,75/5. Varias so repetem a correta (14, 33, 54) ou nao justificam o gabarito (31, 12).
- Raciocinio de 1 passo / recall: 46/60 faceis reais; so 39 (espelho), 25 (calculo em 3 etapas) e 49 exigem mais de um passo.
- Artefatos de gerador: "tirinha"/"trecho" inexistente em espanhol e ingles (17, 18, 59); item com topico incoerente (25, "informacoes explicitas" exige calculo); pergunta de causa com resposta descritiva (15).
- Itens de "Quiz" de recall com enunciado terminado em "?" (31).
- Nivel ENEM/vestibular: so 3-4 itens tem formato de prova real; o resto e questao de definicao/fato isolado, sem texto-base, sem contextualizacao.

## Recomendacao de triagem em massa do legado (nao alterar producao; ordem de revisao)
1. Espanhol (e leitura de texto curto em outras linguas): 0/5 aceitaveis, textos de 1 linha, "tirinhas"/trechos artificiais, correta copiada do texto. Revisar/descartar primeiro.
2. Qualquer item rotulado "dificil": 18/18 inflados; reclassificar rotulo em massa (heuristica: um passo/recall => facil) antes de usa-lo em modo adaptativo/simulado.
3. Itens "obvios": correta 1,5x+ mais longa E distratores com absolutos/absurdos. Um filtro automatico (razao de comprimento >=1,5 e regex de absolutos) captura a maioria dos 9 obvios + varios superficiais; sugiro varre-lo em todo o legado.
4. Artes, sociologia, educacao fisica, quimica, ingles: so 1-2 aceitaveis em cada amostra; conteudo relevante mas distratores fracos; reescrever distratores (item continua util).
5. Matematica: itens triviais (4!, 5^0, (x+2)^2) com rotulo medio/dificil; reclassificar ou substituir por contextualizados.
6. Menor prioridade: fisica, biologia, portugues, literatura, historia (itens com distratores plausiveis e explicacoes uteis; precisam principalmente de ajuste de rotulo).

## Limites
- n=60 em 14 materias (3-6 cada): contagens por materia sao indicativas, nao estimativas confiaveis do legado inteiro.
- Julgamentos de dificuldade real e naturalidade sao subjetivos (um unico avaliador).
- Referencias/fatos nao conferidos em fonte oficial (sem internet, por protocolo).
- Nao verifiquei duplicatas entre itens do legado fora da amostra.
