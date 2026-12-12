# Propostas do lote R0

## G3 (TI, Exatas, Naturezas) — 2026-12-10

- **Precedência R0 x R5 no build (`L1-teo-008`)**: `R0/L1-teo-008.json` (IA rodada 2 sobre a versão fundida) e `R5/L1-teo-008.json` têm o mesmo `source_id`. `build_recovered_seed.py` e `validate_rec.py` carregam os lotes em ordem alfabética com `dict.update`, então o R5 sobrescreve o R0 e a rodada 2 se perde. Proposta: o orquestrador remover `R5/L1-teo-008.json/.md` após conferir (o R0 mantém `procedencia.fundidas = [L5-0005-arquitetura_computadores-prod-T01]`, então a coerência com a fundida do R5 continua) ou fazer o build preferir o registro de etapa mais avançada. O mesmo vale para todo alvo do R5 reaberto em R0/R4 por outros grupos.
- Validar `R0` sozinho dá erro em `L1-teo-008` ("fundida não aponta para este alvo"), porque a fundida está no R5; com `R0 R5` (R0 por cima) passa sem erro.
