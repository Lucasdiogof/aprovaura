# Resumo auditoria geral — Grupo B (64 itens gerados por código/famílias)

Lotes: 0008, 0009, 0013–0018 (8 itens cada). Saída item a item: `resultado_B.jsonl`.

## Contagens
- Por classe: boa 19, aceitavel 28, superficial 11, obvia 4, artificial 2, ridicula 0, erro 0.
- Recomendação: manter 51, corrigir 11, descartar 2 (itens 16 `L9-gerador_a-2367` e 43 `L9-gerador_a-2043`).
- Gabarito: 64/64 conferem. Nenhum erro factual encontrado (valores reconferidos em Python). Os 8 itens com dispositivo/dado normativo ficaram "sim, não conferido" (Lei 8.159, LGPD art. 33, art. 27 da Carta ONU, GBF Kunming-Montreal, tabela regressiva IR, PERT, modelo de risco de auditoria).
- Dificuldade: 23 itens rotulados `medio` são na prática `facil`; 4 `dificil` são `medio`; 2 `dificil` são `facil` (itens combinatórios 9 e 62). Só 4 de 10 `dificil` merecem o rótulo (itens 2, 22, 35, 51).

## Por lote
| Lote | boa | aceitavel | superficial | obvia | artificial |
|---|---|---|---|---|---|
| 0008 | 1 | 1 | 5 | 1 | 0 |
| 0009 | 0 | 3 | 2 | 3 | 0 |
| 0013 | 6 | 2 | 0 | 0 | 0 |
| 0014 | 4 | 2 | 0 | 0 | 2 |
| 0015 (prod) | 2 | 5 | 1 | 0 | 0 |
| 0016 | 2 | 5 | 1 | 0 | 0 |
| 0017 | 4 | 2 | 2 | 0 | 0 |
| 0018 | 0 | 8 | 0 | 0 | 0 |

Lotes 0008/0009 (gerador_a antigo) são os mais fracos: 11 de 16 itens são superficiais/óbvios (MC unitária, planilha, poupança, sub-rede, Aa×Aa, tabela-verdade). Lote 0013 (v11) é o melhor (recursão, fecho D⁺, SJF, store-and-forward, PERT, SYD).

## Por matéria (n pequeno, indicativo)
Geografia 10 aceitáveis (todas do molde "microrregião"/"crescimento vegetativo"); matemática 2 artificiais + 2 boas + 1 aceitável; contabilidade_custos 2 óbvias + 1 superficial; informática 1 óbvia + 1 superficial; educação_financeira 1 óbvia. Demais matérias com n ≤ 4: sem conclusão estatística.

## Padrões sistemáticos (o que merece ampliar)
1. **Lote 0018 inteiro é 2 moldes**: os 8 itens da amostra são "Dois municípios vizinhos formam uma microrregião… densidade" (6 itens) e "taxa de crescimento vegetativo" (2). Cálculos corretos e conteúdo útil, mas banco sem diversidade; sugiro limitar a 1–2 itens por molde. **Ampliar auditoria de dedup em geografia.Geografia humana (lote-0018).**
2. **Clones de molde entre lotes**: H₂SO₄/KOH (itens 14, 27; lote-0016, quimica.Soluções); dinâmica populacional "indivíduos que chegaram de fora" (18, 30; lote-0016, biologia.Relações ecológicas — tópico mal classificado); cinética A+B (31, 44; lote-0014); combinatória "pessoa do segundo tipo" (9, 62; lote-0014); MC unitária (50, 61; L8/L9, contabilidade_custos.custeio_absorcao_variavel). **Famílias suspeitas: quimica.Soluções, quimica.Físico-Química (cinética), matematica.Análise combinatória (lote-0014), biologia.Relações ecológicas, contabilidade_custos.custeio_absorcao_variavel, geografia.Geografia humana.**
3. **Artefatos de gerador**: "pessoa do segundo tipo (arquitetos)" (artificial); "indivíduos que chegaram de fora"; "Considere que o H₂SO₄ libera seus 2 H⁺ totalmente" redundante; "aluno do ensino médio em aula de Educação Física, de 15 anos"; "voo com conexão" como enchimento; explicações dos 56 itens de gerador terminam com o mesmo fecho ("Os demais valores vêm de erros comuns de raciocínio… Conferir qual conceito se aplica ao enunciado antes de operar evita esses desvios") — inútil pedagogicamente e denuncia o gerador.
4. **Dificuldade inflada / cálculo trivial**: `medio` rotulado que é uma operação (sub-rede /24→/25, C1V1=C2V2, MÉDIA, mediana, colisão com massas iguais, 2×2 de matrizes). Combinatória "pelo menos um" (10−1, 21−1) rotulada `dificil`. Quando o enunciado dá a raiz (taxa equivalente 1,0117), some o raciocínio.
5. **Defeito de gerador (item 43)**: `CONT.SE(A1:A5;">10")` com todas as células >10 — resposta = nº de células, distrator "6" impossível. **Ampliar auditoria em informatica.planilhas (L9)** para conferir se o limiar discrimina; também 23 (MÉDIA) é trivial.
6. **Distratores**: nos numéricos são majoritariamente erros reais (bom); caricaturas ocorrem nos triviais (R$ 510, /31, 66,67, "dividiu por 2 municípios") e a explicação do distrator 10 mL nos itens 14/27 é imprecisa (ignora estequiometria, não só "inverteu concentrações"). Nos itens autorais lote-0015 (arquivologia, pedagogia, LGPD) a correta é a única "construtiva" e os distratores têm absolutos/caricaturas (itens 8, 11, 37, 38, 55): aceitáveis, fáceis de eliminar, rotulados `medio`.
7. **Pistas**: comprimento da correta como maior alternativa só em 2 itens; posição do gabarito sem viés (A 16, B 19, C 14, D 15). Pistas dominantes: absolutos nos distratores e correta que reproduz o texto legal.

## Itens fortes (referência)
2 (recursão), 22 (art. 27 ONU), 29 (verdade/mentira), 35 (OEE), 36 (fecho D⁺), 46 (ABC), 49 (lei dos cossenos), 51 (SJF), 56 (store-and-forward), 58 (ponto–reta).

## Limites e honestidade
- **`resolveu_antes: false` em todos**: o arquivo foi lido já com gabarito/explicação junto do enunciado; não houve resolução cega. A concordância foi verificada por recálculo (mental + Python) depois; risco residual de viés de confirmação em itens conceituais.
- Não consultei fontes (norma, atualidade) — itens normativos/atuais ficam como "não conferido".
- n = 8 por lote e ≤ 4 por matéria: percentuais não são extrapoláveis; os padrões 1–5 são fortes porque repetem molde na própria amostra.
