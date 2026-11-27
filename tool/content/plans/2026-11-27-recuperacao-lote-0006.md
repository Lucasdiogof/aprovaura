# Plano de lote — recuperação das rejeições + lote-0006 + teoria (2026-11-27)

Coordenação: sessão principal. Nada executado; nada em produção; nenhuma chamada de API. Auditoria: `docs/content/AUDITORIA_REJEICOES.md`, `AUDITORIA_TEORIA.md`. Estimativa por grupo: `2026-11-27-recuperacao-lote-0006-estimativa.md`.

## Escopo e metas (previstas ≠ concluídas)
| Frente | Meta | Tarefas na fila | Prioridade |
|---|---|---|---|
| Ingerir verificações web já existentes (erro de pipeline) | 134 questões → `revisao_especializada_pendente` (proposta em `state/proposta_ingest_fontes_*.json`, `--aplicar` só pela fila) | `rc0002/rc0005-ingfontes` (locais) | 0 |
| Verificar fontes por WebFetch (as 219+31 sem consulta + 46 reabertas) | ~250 questões em 44 tarefas ≤40 | `rc*-<mat>-fontes<n>` + `rc*-ingfontes2` | 1 |
| Recuperar por reescrita mínima (ia_especializada + deterministico) | 511 itens em 71 tarefas ≤25 (`<mat>_rec<n>`) | `rc*-<mat>_rec<n>` → ingest → dedupe → herdar → blind → cega → rev → ingest-review | 2 |
| Reabrir sem regenerar | Redação 40 + dir_empresarial 6 (matriz/fonte corrigidas, já feito localmente) e 2 reparos do lote-0002 (tópicos corrigidos) | mesma cadeia (cega/rev por grupo ≤50 itens) | 2 |
| Dossiês de fontes oficiais | dir_ambiental, direitos_humanos, dir_consumidor | `0006-<mat>-dossie` | 4 |
| lote-0006 | 15 matérias × 60 = **900 previstas** (2 partes de 30 por metade dos tópicos), cadeia completa | `0006-*` | 5 |
| Teoria | revisão das 117 fichas sem revisão; 3 fichas + complementos por matéria do lote-0006 | `T-rev*`, `0006-<mat>-teoria`, `T-<mat>-compl` | 6–8 |
| Trilhas | 15 | `T-<mat>-trilha` | 8 |

lote-0006 (cobertura real): economia, educacao_financeira, dir_ambiental, direitos_humanos, dir_consumidor (mistas E/V/C), artes, educacao_fisica, filosofia, sociologia, literatura (E/V), governanca_controle, gestao_pessoas, gestao_projetos, didatica, adm_publica (C). As 10 matérias 100% rejeitadas (Redação e 9 normativas) ficam na frente de recuperação, não de nova autoria, para não duplicar tópicos antes de verificar as fontes.

## Cadeia (agente ≠ autor) e critérios de aceite
`esp-<mat>` (autoria) → `ingest` → `dedupe` → (`herdar-resolucao` só se enunciado+alternativas+gabarito idênticos) → `blind-export` → `valida-gabaritos` (cega) → `ingest-resolution` → `auditor-legislacao` (fontes, WebFetch; matérias normativas) → `revisor-pedagogico` → `ingest-review` → `report`.
Aceite: nada vira `publicavel` sem resolução independente correta + revisão independente; normativas só chegam a `revisao_especializada_pendente` (humano obrigatório). Sem fonte verificada por consulta real, a questão permanece rejeitada.

## Humanos (38) e descartáveis (13)
Listados em `batches/lote-000{2,5}/recuperacao/humano.jsonl` (gabarito/ambiguidade, citação normativa incorreta). Não entram na fila.

## Custo e contexto
Estimativa calibrada US$ 81,31 (pior caso 188,24) contra US$ 59,89 disponíveis: a fila é priorizada, o que não couber fica pendente. lote-0002 e lote-0006 excedem os tetos de lote do `orcamento.json` (não alterados): decisão do dono. Cada tarefa ≤ 25–50 itens (contexto baixo e retomável).
