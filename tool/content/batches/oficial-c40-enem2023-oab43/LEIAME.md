# Lote oficial c40 — ENEM 2023 (caderno azul) + OAB 43º

- 74 questões oficiais **sem dependência de figura**, sem duplicata (conferido contra `questions` + `content_question_staging` em 14/12/2026) e fora as anuladas.
- Gabarito: gabarito oficial do INEP / FGV-OAB, conferido por extração.
- **Explicações escritas por IA, sem revisão humana** (`provenance.explanation_by_ai = true`, `human_review = false`).
- **Licença**: declarada liberada pelo responsável do projeto em 14/12/2026; **sem verificação independente** (`license_status`).
- Ficaram de fora: ENEM com figura (71) e 4 ENEM com tabela/fórmula mal extraída (Q123, Q127, Q141, Q152), ENADE (áreas fora do catálogo), OAB sem matéria equivalente no catálogo (ética profissional, filosofia do direito, ECA).
- Ordem de aplicação (SQL Editor do Supabase): `01_staging.sql` -> `02_promover.sql`. Reversão: `03_reverter.sql`.
- Mapeamento tópico->nó do catálogo em `topic_map.json` (feito por regra de palavra-chave sobre os nós raiz; vale conferir).

- **Status**: staging e promoção aplicados em produção em 14/12/2026 por autorização do responsável (74 questões; `questions` 17.021 -> 17.095).
