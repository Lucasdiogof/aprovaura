# Lote externo objetivas_lote01 - resumo do processamento

Fonte: OpenStax (CC BY 4.0), origem externa, 97 itens objetivos em inglês. Saída: `objetivas_lote01_processado.jsonl` (campo `original` intacto, atribuição preservada, gabarito e ordem das alternativas inalterados, embaralhamento desabilitado). Tradução ES: não feita (null) em todos os itens.

## Estados
| Estado | Itens |
|---|---|
| candidata_aprovada_ia | 71 |
| retida_para_revisao | 26 |
| rejeitada | 0 |

Nenhum item foi rejeitado: os 9 sem dados/figura são recuperáveis com o texto do módulo-fonte, então ficaram retidos.

## Relevância curricular (ENEM/vestibular/concursos BR)
alta 35, media 36, baixa 26. Estatística: 12 itens, todos baixa (testes de hipótese e IC raramente caem no ENEM; aparecem em concursos específicos).

## Por matéria
| Matéria | Total | Aprovada | Retida | Alta/Média/Baixa |
|---|---|---|---|---|
| biologia | 50 | 43 | 7 | 23 / 20 / 7 |
| fisica | 35 | 24 | 11 | 12 / 16 / 7 |
| estatistica | 12 | 4 | 8 | 0 / 0 / 12 |

## Discordâncias com o gabarito oficial (retidas, gabarito NÃO alterado)
- #0 (m45526): gabarito Polychaeta; só Bivalvia (molusco) tem manto e cavidade do manto. Provável erro do gabarito.
- #63 (m42208, Bernoulli com êmbolo): resolução independente ~19 m/s; gabarito 12 m/s.
- #68 (m42474, espelho): m = 2 dá f = 20 cm; gabarito 10 cm (com f = 10 cm o objeto estaria no foco, sem imagem).
- Inconclusivos, com gabarito discutível: #22 (haplôntico, opção D usa "esporófito haploide"), #36 ("teoria" -> "fato"), #47 (nutrição fetal nas primeiras semanas), #72 (pulso refletido: 2A ou 4A conforme convenção).

## Outros motivos de retenção
- Dependem de figura/contexto/dados ausentes (9): #73, #80, #85, #86, #87, #88, #93, #94, #96.
- Enunciado incoerente ou contaminado: #61 (pergunta comprimento de onda, opções em GHz), #74 (parágrafo de outro exercício), #91 (pergunta final não respondida pelas opções), #79 (figura "acima" ausente).
- Ambíguos: #51 (duas opções verdadeiras), #70 (duas defensáveis), #71 (opção refere letras (b)(c)).
- Trivial demais: #21, #42. Específico dos EUA: #44.

## Observações
- Itens com alternativas em MathML (#57, #83) mantêm as fórmulas originais (neutras de idioma).
- Aprovadas com ressalva anotada em `nota_revisao`: #9 (distrator "comunismo"), #14, #17, #29, #41, #78, #90 (a = 0.05 corrigido para alfa), #95.
- Mapeamento: matéria/tópico/subtópico copiados do campo original da fonte (correspondência por capítulo); não conferi item a item contra `curriculum/`.
- Resolução independente feita antes de ver o gabarito (extraído só depois); concordância total nas 71 aprovadas e nos retidos não listados como discordância/inconclusivos.

## Estimativa de esforço (honesta)
Uma passada de um único agente, sem API nem scripts de pipeline. Leitura dos 97 itens ~15 mil tokens de entrada; escrita de traduções, explicações e metadados ~35 a 40 mil tokens de saída; mais um script de montagem. Total ordem de 60 a 70 mil tokens. A tradução ES foi omitida (adicionaria ~15 mil). Itens aprovados ainda precisam de revisão humana amostral, sobretudo cálculos de física e terminologia de zoologia/botânica.
