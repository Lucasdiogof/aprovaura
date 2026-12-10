# Guia de produção de conteúdo — Teoria e Trilhas

Para quem produz, recupera, revisa e traduz conteúdo (ChatGPT/Work/humanos). Parte do commit `c6585c09`. Este guia é técnico; decisões editoriais ficam fora dele.

## 1. Regras fixas
- **D1** ficha agrupada em nó-pai aparece na aba Teoria da matéria e nas trilhas, não no ícone de livro da folha (comportamento atual mantido).
- **D2** só `aprovada` (revisão **humana**) publica. Revisão por IA (`revisada_ia`) nunca equivale a humana e **não publica**. O banco recusa (`theory_sheets_publishable`; `admin_set_theory_review` → PT409 `sheet_not_publishable`).
- **D3** trilha só publica com todas as etapas `mixed` tendo ≥ 1 ficha `aprovada` e publicada (`admin_set_learning_track_status` → PT409 `track_incomplete`).
- **D4** trilhas compactas de 4 a 5 etapas são válidas (`trails/validate.py` exige ≥ 4).
- **D5** espanhol usa **vírgula** decimal (como o original); inglês usa ponto (converter e conferir os valores).
- O importador **nunca publica** e nunca marca `aprovada`.

## 2. Caminhos
| O quê | Onde |
|---|---|
| Inventário original (260 fichas) | `tool/content/learning/out/theory_seed.json` |
| **Seed recuperado (223 fichas) — fonte do import** | `tool/content/learning/out/theory_seed_recuperado.json` |
| Fichas aposentadas → alvo | `out/rec_aposentadas.json` |
| Recuperações por lote | `tool/content/learning/recuperacao/<R0..R5>/<source_id>.json` (+ `.md` legível) |
| Trilhas (14) | `tool/content/learning/trails/out/tracks_seed.json` (gerado por `trails/build.py`; especificação em `trails/trails_spec.py`, `trails_meta.py`, `traducoes.py`) |
| Catálogo (998 nós, 82 matérias) | `tool/content/learning/out/catalog_nodes_cache.json` |
| Modelos válidos | `tool/content/learning/modelos/modelo_ficha.json`, `modelo_trilha.json` |
| Seeds antigos (não usar) | `theory_seed_final.json`, `theory_seed_publicavel.json` |

## 3. Ficha (JSON)
Ver `modelos/modelo_ficha.json`. Campos principais: `source_id` (estável, **nunca mudar**), `slug` (único), `subject`, `kind` (`ficha|resumo|erros_comuns|exemplo_resolvido`), `level`, `title`, `body_md` (Markdown + LaTeX `$…$`/`$$…$$`; seções mínimas: Ideia central, Explicação, Exemplo resolvido, Erros comuns, Em resumo), `locale` (`pt-BR`), `categories` (`enem|vestibular|concurso`), `references[]` (`source`, `citation`, `url`, `verified`), `reference_date`, `expires_at` (legislação), `catalog_node_id` (**id real** do catálogo), `topic_key`, `review_state`, `requires_human_review`, `published` (sempre `false` no seed). Traduções: `translations.en|es = {title, body_md}` (ficha só conta como traduzida com os dois campos).
Validações automáticas (`import_theory.py`): sem HTML, `$` balanceado, sem meta-texto de processo (ex.: "ficha", "rascunho", "revisão humana" no título/corpo), nó existente.

## 4. Trilha (JSON)
Ver `modelos/modelo_trilha.json`: `slug`, `title`, `description`, `objectives[]`, `subjects[]`, `category`, `est_minutes`, `status` (`rascunho` no seed), `published=false`, `version`, `steps[]` (`position` 1..n, `kind` `mixed|practice|review|assessment`, `node_ids[]`, `sheet_source_ids[]`, `practice_target`, `est_minutes`, `prerequisite_positions[]`, `config`), `translations.en|es` (`title`, `description`, `objectives`, `steps{pos:{title,objective}}`). **A posição identifica a etapa**: manter a posição preserva o id e o progresso dos alunos.

## 5. Vínculos e IDs
- Ficha → nó: `catalog_node_id`. Etapa → nós: `node_ids`; etapa → fichas: `sheet_source_ids` (por `source_id`, nunca por slug).
- Fichas aposentadas (fundidas) são religadas ao alvo por `trails/build.py` via `rec_aposentadas.json`; o que não tem alvo vivo aparece em `DEPENDENCIAS_TRILHAS.md`.

## 6. Estados editoriais
`rascunho` → `revisada_ia` (IA, referências checadas) → `revisao_humana_pendente` (exige revisor, normativas/jurídicas) → `aprovada` (**humano**; única que publica) ; `aposentada` (fundida/duplicada). Registrar quem/quando em `review` (`reviewed_by_human`, `human_reviewed_at`). A publicação é um ato admin no banco (`admin_set_theory_review`), nunca do importador.

## 7. Comandos (a partir de `tool/content/learning`)
```powershell
python recuperacao/validate_rec.py            # valida todos os lotes (R5 carrega primeiro; lotes seguintes prevalecem)
python recuperacao/test_nova_ficha.py         # teste do lote aditivo (ficha inédita)
python recuperacao/build_recovered_seed.py    # gera out/theory_seed_recuperado.json + rec_aposentadas.json (idempotente)
python trails/inventario.py; python trails/build.py; python trails/validate.py   # trilhas (religa aposentadas)
python import_theory.py [--input <seed.json>]   # validação (padrão: seed recuperado)
python apply_to_db.py                          # dry-run (LEARN_DB_URL só em banco DESCARTÁVEL; produção só com autorização)
python apply_to_db.py --apply [--allow-missing-refs]
python apply_to_db.py --report                 # DEPENDENCIAS_TRILHAS.md
python report_retencao.py; python report_cobertura.py; python expansao/painel.py   # relatórios
```
`apply_to_db.py --apply` **falha (exit 3)** se uma trilha cita ficha inexistente; `--allow-missing-refs` só registra. Use `127.0.0.1` (não `localhost`) no Docker/Windows.

## 8. Lotes: recuperar fichas existentes e adicionar fichas inéditas (testado)
Cada ficha é um par `recuperacao/<lote>/<source_id>.json` (formato `rec/1`) + `<source_id>.md` (corpo). **Nunca edite o seed gerado nem `theory_seed.json`**; o `build_recovered_seed.py` produz `out/theory_seed_recuperado.json` a partir do inventário original + lotes.
- Ordem de carga: **R5 primeiro**, depois as demais pastas `R*` em ordem alfabética (R0…R4, R6, R7, …). Para o mesmo `source_id`, o último prevalece (precedência existente preservada).
- **Recuperar ficha existente** (`acao`: `recuperar|reclassificar|mapear|receber_fusao|fundir|descartar`): o `source_id` precisa existir no inventário original.
- **Ficha inédita** (`acao: "nova"`): use uma pasta de lote **nova** (`R6`, `R7`, …; `R0`–`R5` são reservados). Campos obrigatórios em `ficha`: `slug` (minúsculas e hífens, único em todo o seed e entre as novas), `subject`, `title`, `kind`, `level`, `categories` (`enem|vestibular|concurso`), `catalog_node_id` (id real em `out/catalog_nodes_cache.json`, e a `subject` tem de ser a do nó), `body_md_arquivo`, `references[]` com `verificacao` (`data`, `situacao`) além do restante de `rec/1` (`procedencia`, `revisao`, `log`; estado máximo `revisao_humana_pendente`, nunca `aprovada`). O `source_id` tem de ser inédito (use prefixo do lote, ex. `N6-matematica-0001`) e declarado em um único arquivo. O build acrescenta as novas ao final do seed (ordenadas por `source_id`), com `published=false` e `requires_human_review=true`; o inventário original não é alterado.
- Validações automáticas (`validate_rec.py`): unicidade de `source_id` e de `slug`, vínculo com o nó e a matéria, categorias, referências verificáveis, Markdown/LaTeX balanceado, termos suspeitos, similaridade, estados editoriais.
- Procedimento: criar os arquivos → `python recuperacao/validate_rec.py` (0 erros) → `python recuperacao/build_recovered_seed.py` → `python import_theory.py` → `trails/build.py` (se a ficha entrar em etapa, cite o `source_id` em `sheet_source_ids`) → relatórios.
- Teste automatizado do fluxo: `python recuperacao/test_nova_ficha.py` (ficha inédita aparece no seed gerado; 8 recusas; idempotência; inventário intacto). Teste do importador em banco descartável: `test_apply_to_db.py` (exige `LEARN_DB_URL` local, ver docstring).

## 9. Traduções EN/ES (depois do original consolidado)
Preencha `translations.en|es` com `title` e `body_md` completos; mesmas seções e mesmo LaTeX; legislação brasileira identificada como brasileira (nome oficial em PT entre parênteses); EN: decimal com ponto (conferir valores), ES: vírgula (D5). Validar: `import_theory.py` (HTML, `$`, meta-texto) e conferir `trad()` do `painel.py` (só conta ficha com título **e** corpo). Trilhas: traduzir título, descrição, objetivos e cada etapa.

## 10. Preservar IDs e progresso
- Reimportação é idempotente: não avança `updated_at`/`content_version` sem mudança de conteúdo.
- Nunca troque `source_id`/`slug` de ficha publicada; mantenha a **posição** das etapas; não remova etapa com progresso (remover apaga os marcos da etapa).
- Ficha que sai do seed **não** é apagada nem despublicada pelo importador; para tirar do ar use `admin_set_theory_review` (`rascunho`). `delete` manual apaga o progresso (FK em cascata).
- Conteúdo alterado sobe `content_version`; o progresso do aluno é mantido.

## 11. Fora do alcance do importador
Aplicar a migration `20270110000100` em produção, publicar fichas/trilhas e aprovar revisão são atos separados que exigem autorização do dono.
