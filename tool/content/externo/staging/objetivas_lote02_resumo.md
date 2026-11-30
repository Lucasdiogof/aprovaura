# Lote externo objetivas_lote02 - resumo do processamento

Fonte: OpenStax (CC BY 4.0), origem externa, 100 itens objetivos em inglês (biologia 60, física 40). Saída: `objetivas_lote02_processado.jsonl` (campo `original` intacto, gabarito e ordem/ids das alternativas inalterados, embaralhamento desabilitado, ES = null). Resolução independente feita antes de ver o gabarito; cálculos de física conferidos em Python.

## Estados
| Estado | Itens |
|---|---|
| candidata_aprovada_ia | 69 |
| retida_para_revisao | 8 |
| descartada_relevancia (não traduzida) | 23 |

## Por matéria
| Matéria | Total | Aprovada | Retida | Descartada | Relev. alta/média/baixa |
|---|---|---|---|---|---|
| biologia | 60 | 36 | 4 | 20 | 24 / 16 / 20 (baixa = descartadas) |
| fisica | 40 | 33 | 4 | 3 | 13 / 24 / 3 (baixa = descartadas) |

## Descartadas por relevância (23, sem tradução; motivo em `motivo`)
- Triviais/elementares, de um só termo: #0, #2, #14, #18, #21, #25, #34, #37, #38, #42, #47, #50, #68 (também contaminado por "questões 25-27"), #83.
- Específicas dos EUA: #23 (legislação americana), #43 (endemia do Novo México), #69 (transformador de isolamento).
- Baixa relevância/taxonomia fina: #19, #20, #29, #45, #53. Triviais e ambíguas: #27.
Nenhuma foi descartada por figura ausente: nenhum item tem imagem ou texto de apoio.

## Retidas (8) - gabarito NÃO alterado
Discordâncias com o gabarito oficial:
- #74 (campo elétrico de carga negativa): resolução própria C (para dentro p/ cargas positivas, para fora p/ negativas); gabarito A. Redação confusa do original.
- #3 (cianobactérias): própria B (fotoautotróficas); gabarito A (fotolitotróficas). Ambas defensáveis.
Inconclusivas/ambíguas (resolução própria não unívoca):
- #52 (estômatos): antóceros (C, gabarito) e musgos (D) são ambos verdadeiros.
- #62: depende de enunciado compartilhado ausente (partículas definidas em questões anteriores).
- #76: "duas lentes côncavas" em telescópio é incoerente (provável "convexas", 25x = gabarito).
Concordam com o gabarito, mas com ressalva:
- #16 (tamanho procarioto x eucarioto: "fator 100", escala questionável), #28 (briófitas na seca: gametófito x esporos), #98 (energia potencial com y negativo ambíguo).

## Observações
- Mapeamento: matéria e tópicos conferidos contra `curriculum/curriculum.json` (biologia e fisica existem) e iguais aos usados no lote01; subtópico mantido da fonte em inglês.
- #82 mantém alternativas em MathML original (neutras de idioma). #41: nota de que a sequência não tem códon de parada (4 aminoácidos), gabarito D concorda.
- #79 ainda cita "questões 31-32" no enunciado (resolvível isoladamente; remover referência na revisão humana).
- Todas as 69 aprovadas: resolução própria coincide com o gabarito.

## Estimativa de tokens (honesta)
Leitura dos 100 itens + modelo: ~35k tokens de entrada; saída (77 traduções + 77 explicações/notas, mais código): ~35-40k tokens. Total desta rodada ~75k. Descartar antes de traduzir poupou ~23 itens (~8k tokens de saída).
