# Lote externo objetivas_lote03 - resumo do processamento

Fonte: OpenStax (CC BY 4.0), origem externa, 95 itens objetivos em inglês (biologia 55, física 40). Saída: `objetivas_lote03_processado.jsonl` (mesmo esquema do lote 02; `original` verificado idêntico à entrada, gabarito e ordem/ids das alternativas inalterados, embaralhamento desabilitado, ES = null). Resolução independente feita antes de ver o gabarito; cálculos de física conferidos em Python (Terra-Lua, hf do raio gama, etc.). Nenhum item tem imagem ou texto de apoio ausente.

## Estados
| Estado | Itens |
|---|---|
| candidata_aprovada_ia | 57 |
| retida_para_revisao | 8 |
| descartada_relevancia (não traduzida) | 30 |

## Por matéria
| Matéria | Total | Aprovada | Retida | Descartada | Relev. alta/média/baixa |
|---|---|---|---|---|---|
| biologia | 55 | 25 | 4 | 26 | 9 / 18 / 28 (baixa inclui 26 descartadas + 2 retidas) |
| fisica | 40 | 32 | 4 | 4 | 15 / 20 / 5 (baixa inclui 4 descartadas + 1 retida) |

## Descartadas por relevância (30, sem tradução; motivo em `motivo`)
- Triviais/de um só termo: bio #0, #2, #4, #5, #9, #12, #13, #17, #22, #28, #35, #36, #50, #53, #54; fís #84, #94.
- Baixa relevância/detalhe fino ou ambíguas: bio #18, #19, #20, #23, #25, #26, #34, #37, #45, #47, #49; fís #85, #88 (física de partículas fora do currículo).
- Nenhuma por figura ausente nem por especificidade dos EUA.

## Retidas (8) - gabarito NÃO alterado
Discordâncias com o gabarito oficial:
- #40 (musgos e nitrogênio): própria B/C; gabarito D (decompõem rochas) pouco plausível.
- #51 (método para tamanho e densidade): própria A (marcação e recaptura); gabarito C (quadrat); ambos defensáveis.
- #71 (dardo, 30 J - atrito 10 N x 0,10 m): própria B = 29 J; gabarito C = 28 J; provável erro do gabarito.
Inconclusivas/ambíguas (resolução coincide ou é não unívoca):
- #8 (megáfilos: evolução paralela x analogia), #21 (Meselson-Stahl: A x C), #72 (seis linhas = cinco intervalos; 75 V/m só por eliminação), #75 ("campo médio" entre 3 placas), #73 (fissão: B também verdadeira por unidade de massa).

## Observações
- Mapeamento: matéria/tópicos mantidos da fonte e conferidos contra `curriculum/curriculum.json` (mesmos usados no lote 01/02); subtópico em inglês.
- Aprovadas (57): resolução própria coincide com o gabarito. Ressalvas sem retenção: #80 e #89 (peso desprezado no impacto; 120 N e 1,6 m são aproximações), #68 (g = 10 m/s²), #31 (citoesqueleto existe de forma simples em procariontes; DNA é a resposta mais segura), #65 (diferença de 5 J depende de ler "contornando" como 3 m + 4 m).
- Alternativas em notação (`+v2`) do #93 foram lidas como v/2 e traduzidas como "+v/2"; isótopos do #70 escritos com sobrescrito/subscrito.
- #82 relevância baixa, mas aprovada (item bem resolvido, conta exige massa da Terra e da Lua).

## Estimativa de tokens (honesta)
Leitura dos 95 itens: ~30k de entrada; saída (65 traduções + 65 explicações/notas + código): ~35k. Total ~65k. Descartar antes de traduzir poupou 30 itens (~10k de saída).
