# Lote T-matematica-01 — teoria de Matemática

Fundamentos (medidas, conjuntos numéricos, operações, frações, decimais, potências e raízes), divisibilidade (divisão euclidiana, critérios, primos, fatoração, MMC e MDC), razão, proporção e porcentagem, logaritmos, módulo, expressões algébricas, produtos notáveis, fatoração e equações (conceitos, 1º grau, 2º grau, fracionárias). 20 nós, 22 fichas.

- Fichas: 22 (planejadas: 22), locale pt-BR, contrato 1.1.0.
- Estado editorial de todas: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada foi publicado nem enviado ao Supabase.
- Categorias: copiadas do lote congelado do pacote de 12/12/2026 (sem categorias inventadas). UUIDs de nós: do catálogo real.
- Validação (`contratos/validate_batch.py`, pacote e repositório): 22 registros, 0 erros, 0 avisos. Relatório: `relatorios/T-matematica-01/relatorio_validacao.md`.
- Exemplos: todos conferidos com Python (sympy/fractions) em aritmética exata ou simbólica.
- Similaridade (Jaccard 4-gramas): máx. 0.016 entre as fichas de Matemática novas; máx. 0.036 contra as 250 fichas existentes.

## Fichas

| id | nó | título | palavras | refs |
|---|---|---|---|---|
| TM01-matematica-0001 | fundamentos | Fundamentos: unidades de medida, notação científica, arredondamento e estimativas | 791 | 2 |
| TM01-matematica-0002 | numeros | Números naturais, inteiros, racionais, irracionais e reais | 749 | 3 |
| TM01-matematica-0003 | operacoes | Operações básicas, regras de sinais e ordem das operações | 679 | 2 |
| TM01-matematica-0004 | fracoes | Frações: equivalência, simplificação e operações | 578 | 2 |
| TM01-matematica-0005 | decimais | Números decimais, operações e dízimas periódicas | 622 | 1 |
| TM01-matematica-0006 | potenciacao | Potenciação e radiciação: propriedades, expoente racional e racionalização | 651 | 2 |
| TM01-matematica-0007 | divisibilidade | Divisibilidade: divisão euclidiana, restos e problemas de ciclos | 728 | 2 |
| TM01-matematica-0008 | criterios | Critérios de divisibilidade | 732 | 1 |
| TM01-matematica-0009 | primos | Números primos e compostos | 732 | 1 |
| TM01-matematica-0010 | fatoracao_num | Fatoração em primos e número de divisores | 622 | 2 |
| TM01-matematica-0011 | mmc | MMC e MDC: cálculo e problemas | 691 | 1 |
| TM01-matematica-0012 | razao | Razão, proporção, grandezas proporcionais e regra de três | 751 | 2 |
| TM01-matematica-0013 | razao | Porcentagem: cálculo, aumentos, descontos e variação percentual | 630 | 2 |
| TM01-matematica-0014 | algebra | Logaritmos: definição, condições de existência, propriedades e equações | 816 | 3 |
| TM01-matematica-0015 | algebra | Módulo: definição, equações e inequações modulares | 830 | 1 |
| TM01-matematica-0016 | expressoes | Expressões algébricas: termos, valor numérico, operações e simplificação | 733 | 1 |
| TM01-matematica-0017 | produtos | Produtos notáveis | 615 | 2 |
| TM01-matematica-0018 | fatoracao_alg | Fatoração de expressões algébricas | 669 | 1 |
| TM01-matematica-0019 | equacoes | Equações: conjunto universo, equivalência, verificação e soluções estranhas | 773 | 2 |
| TM01-matematica-0020 | eq1 | Equação do 1º grau: resolução, casos especiais e problemas | 660 | 1 |
| TM01-matematica-0021 | eq2 | Equação do 2º grau: discriminante, fórmula resolutiva, soma e produto | 751 | 1 |
| TM01-matematica-0022 | fracionarias | Equações fracionárias: valores proibidos e verificação | 658 | 1 |

## Pendências

- Revisao humana de conteudo de todas as fichas (nenhuma revisao por IA equivale a aprovacao).
- Referencias marcadas como parcial: localizadas por busca, pagina nao aberta nesta sessao (ver itens).
- Portal OBMEP e IMPA nao citados: nao foi possivel verificar URLs estaveis de modulos especificos.
- Logaritmos e módulo foram associados ao nó raiz "Álgebra" porque o catálogo não tem nós próprios para eles; confirmar com a curadoria.
- Porcentagem (TM01-matematica-0013) toca o nó "Porcentagem e variação" de `matematica_financeira` (outra disciplina): conferir sobreposição futura.
- A ficha de equação do 2º grau não trata da função quadrática (gráfico, vértice), já coberta pela ficha existente L2-exatas_hum_ex-teo-01.
