# Propostas do G4 (Linguagens + Humanas) — não executadas

Data: 2026-12-10. Registradas aqui por regra do BRIEF_AREA (não refazer o R5 sozinho).

## 1. Fundir `L6-T-educacao_fisica-compl-06` (R2) em `L6-0006-educacao_fisica-teoria-T03` (R4)

- Mesmo nó: Esportes coletivos > Voleibol (`56b18e30-7553-5533-a586-0126cae0fa3a`).
- A compl-06 (erros comuns, 167 palavras no seed) ficou fora do R5 só porque passava 7 palavras do limite de 160 da regra F3.
- Nesta rodada as duas foram escritas para se complementar, sem frases repetidas. O validador não acusa similaridade.
- Proposta: `acao: "fundir"`, alvo T03, `secao_destino: "Erros comuns"`. A T03 receberia os erros "manchete x toque", "levantador x atacante" e "rodízio a cada ponto". A compl-06 seria aposentada.

## 2. Ordem do build (afeta 4 alvos do R5 que o G4 revisou)

`build_recovered_seed.py` e `validate_rec.py` sem argumento leem os lotes em ordem alfabética: R0, R2, R3, R4, R5. Como o R5 vem por último, as versões dele sobrescrevem as revisões de rodada 2 feitas agora em:

- `R4/L6-0006-artes-teoria-T01`
- `R4/L6-0006-artes-teoria-T02`
- `R4/L6-0006-educacao_fisica-teoria-T01`
- `R0/L6-0006-literatura-teoria-T02`

As quatro repetem em `procedencia.fundidas` a lista do R5, então a coerência das fundidas se mantém. Para corrigir, uma de duas:

- carregar o R5 antes dos demais lotes;
- ou dar precedência ao lote de `ia_rodada_2`.

## 3. Vínculos sem duplicidade (só sinalização)

- Barroco: `R3/L6-T-artes-compl-05` (artes visuais) e `L6-0006-literatura-teoria-T02` (literatura) tratam do mesmo período em matérias diferentes. Os textos são distintos e a de artes tem um erro comum que separa os dois recortes.
- `R3/L6-T-artes-compl-04` (Vanguardas) e `R4/L6-0006-artes-teoria-T01` (Modernismo) remetem uma à outra. Não há duplicação.
- `R3/L5-0005-redacao-prod-T03` (Argumentação) toca a competência 3 do ENEM, que também aparece em `L5-0005-redacao-prod-T01` (R5). Os recortes são diferentes.
