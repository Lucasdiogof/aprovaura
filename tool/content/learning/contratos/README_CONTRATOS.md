# Contratos de importação de lotes (v1.1.0)

> **Gerado** por `python gerar_docs_contratos.py` a partir de `schema_*.json`, `exemplos/` e `validate_batch.CODIGOS`. Não editar à mão.

Contratos versionados dos lotes de conteúdo educacional (fichas, traduções, trilhas, flashcards) produzidos por IA externa. Reaproveitam o importador existente (`import_theory.py` / `apply_to_db.py`): `validate_batch.py` valida, `batch_to_seed.py` converte para o seed que o importador já consome. Nada aqui grava no banco.

## Fluxo

```
lote .json/.jsonl --> validate_batch.py --(0 erros)--> batch_to_seed.py --> fichas_seed.json + tracks_seed.json --> apply_to_db.py (dry-run, depois --apply autorizado)
```

```powershell
cd tool/content/learning/contratos
python validate_batch.py <arquivo|pasta>... [--catalogo ...] [--existentes seed.json] [--relatorio-dir DIR|-] [--permitir-exemplos] [--permitir-atualizacao]
python batch_to_seed.py <arquivo|pasta>... --saida DIR
python test_validate_batch.py
python gerar_fixtures.py; python gerar_docs_contratos.py
```

## Formato do envelope e dos arquivos

JSON: um objeto com `records[]`. JSONL (UTF-8, uma linha por objeto): 1ª linha = cabeçalho (envelope sem `records`), demais linhas = um registro cada. Cada registro tem `record_type` (ficha|traducao|trilha|flashcard) e é validado pelo schema correspondente.

- Codificação **UTF-8**; JSON (`.json`) ou JSONL (`.jsonl`). Registros ficam em `records[]`, cada um com `record_type` ∈ `ficha|traducao|trilha|flashcard`.
- JSONL: 1ª linha = cabeçalho do envelope (sem `record_type`), demais linhas = um registro.

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `contract_version` | sim | string | padrão `^1\.\d+\.\d+$`; erro → `CONTRATO_VERSAO_INCOMPATIVEL` | Semver do contrato. Suportado: 1.x.y com minor <= 1 (1.0.0 ou 1.1.0). Campos/kinds `since 1.1` exigem >= 1.1.0. |
| `batch_id` | sim | string | padrão `^[A-Za-z0-9][A-Za-z0-9._-]{2,63}$`; erro → `ID_FORMATO_INVALIDO` | Id único do lote; vira `lote`/origin `seed:<batch_id>`. |
| `frente` | sim | string | min 2; max 80 | Frente de trabalho (ex.: fichas-matematica). |
| `produced_by` | sim | string | min 2; max 80 | Produtor (ex.: chatgpt). |
| `produced_at` | sim | string | padrão `^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z\|[+-]\d{2}:\d{2})$`; erro → `DATA_FORMATO_INVALIDO` | ISO 8601 com fuso. Não entra nas saídas do adaptador (determinismo). |
| `records` | sim | lista de object (min 1) | erro → `LOTE_VAZIO` |  |

## Estados editoriais

Em lotes novos: `rascunho` ou `revisada_ia` + `requires_human_review` (booleano). **Proibidos** (erro `ESTADO_PROIBIDO`): `aprovada`, `revisao_humana_pendente`, `aposentada`, `published=true`, `reviewed_by_human=true`, `human_reviewed_at` preenchido, trilha `publicada`. O importador nunca publica nem aprova; só o admin humano (`admin_set_theory_review`, `admin_set_learning_track_status`).

## Política de versionamento (semver)

- `contract_version` = `MAJOR.MINOR.PATCH` obrigatório no envelope. Este validador suporta `1.0.x` e `1.1.x`.
- **PATCH**: correção de texto/documentação/regra de aviso; sem efeito em lotes válidos.
- **MINOR** (compatível): campo/valor opcional novo. Lotes 1.0 continuam válidos; recursos novos só valem se o lote declarar a versão (`EXTENSAO_REQUER_1_1`). 1.1: kinds `flashcards`/`error_review`, `sheet_ids[]`, `flashcard_ids[]`.
- **MAJOR** (quebra): remover/renomear campo, tornar opcional em obrigatório, mudar padrão de id, mudar semântica de estado. Lote de MAJOR diferente é recusado (`CONTRATO_VERSAO_INCOMPATIVEL`). Mudança de contrato exige atualizar schemas, fixtures, este documento e `LACUNAS_IMPORTADOR.md`.
- Ids estáveis (`source_id`, `slug`, `id` de flashcard, posição da etapa) **nunca** mudam entre versões do conteúdo; o conteúdo muda subindo `version`.

## Ficha teórica (`schema_ficha_teorica.json`)

Espelha o seed de `import_theory.py`/`apply_to_db.py` (`out/theory_seed_recuperado.json`). Vira linha de `theory_sheets` via `content_upsert_theory_sheet`.

- **Identificadores:** `source_id` = `<PREFIXO>-<materia>-<nnnn>` (ex. `N7-matematica-0001`), único no lote e no conteúdo existente, **nunca mudar** depois de importado; `slug` único (`[a-z0-9-]`); `catalog_node_id` = UUID real do catálogo (`pacote/out/catalogo_snapshot.json`), e `subject` deve ser a matéria do nó.
- **Estados editoriais:** só `rascunho` e `revisada_ia`, com `requires_human_review` booleano obrigatório. `aprovada`, `revisao_humana_pendente`, `published=true`, `reviewed_by_human=true` e `human_reviewed_at` preenchido são **proibidos** (`ESTADO_PROIBIDO`): só o fluxo humano existente (`admin_set_theory_review`) os define. `expires_at` preenchido (normativa) exige `requires_human_review=true`.
- **Relacionamentos:** ficha → nó do catálogo (`catalog_node_id`); ficha → traduções (registros `traducao` com `target_type=ficha`, `target_id=source_id`); ficha ← etapas (`sheet_source_ids`) e ← flashcards (`source_sheet_id`).
- **Restrições:** Markdown restrito (só `##`/`###`, listas, tabelas, https); LaTeX balanceado; sem HTML, placeholders, notas internas, ids/arquivos de trabalho, marcadores de IA nem as palavras de processo que `import_theory.py` recusa (`ficha`, `rascunho`, `webfetch`, ...); 1+ referência, com `url` https quando `type` é legislação/norma/site oficial/artigo. `version` (extensão) serve só para detectar traduções desatualizadas; o banco calcula `content_version` sozinho.

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `record_type` | sim | constante `"ficha"` | erro → `TIPO_REGISTRO_DESCONHECIDO` |  |
| `source_id` | sim | string | padrão `^[A-Z][A-Z0-9]{0,7}-[a-z0-9_]+-[0-9]{4}$`; erro → `ID_FORMATO_INVALIDO` | Id estável e imutável: `<PREFIXO_DO_LOTE>-<materia>-<nnnn>`, ex. N7-matematica-0001. Único no lote e no conteúdo existente. |
| `slug` | sim | string | max 120; padrão `^[a-z0-9]+(-[a-z0-9]+)*$`; erro → `SLUG_FORMATO_INVALIDO` |  |
| `subject` | sim | string | padrão `^[a-z0-9_]+$` | Matéria (chave do catálogo); deve ser a matéria do nó. |
| `kind` | sim | enum: `ficha`, `resumo`, `erros_comuns`, `exemplo_resolvido` |  |  |
| `level` | sim | enum: `fundamental`, `intermediario`, `avancado` |  |  |
| `title` | sim | string | min 3; max 200 |  |
| `body_md` | sim | string | min 20; max 60000 | Markdown restrito (##/###, listas, tabelas, **negrito**, `código`, https) + LaTeX `$..$`/`$$..$$`. Seções mínimas: Ideia central, Explicação, Exemplo resolvido, Erros comuns, Em resumo. |
| `locale` | sim | constante `"pt-BR"` |  |  |
| `categories` | sim | lista de enum: `enem`, `vestibular`, `concurso` (min 1) | sem repetição |  |
| `references` | sim | lista de objeto (schema_referencia.json) (min 1) | erro → `REF_AUSENTE` |  |
| `reference_date` | não | string | padrão `^\d{4}-\d{2}-\d{2}$`; erro → `DATA_FORMATO_INVALIDO` | Opcional: conteudo atemporal pode omitir; obrigatorio quando houver expires_at. |
| `expires_at` | não | string ou null | padrão `^\d{4}-\d{2}-\d{2}$`; erro → `DATA_FORMATO_INVALIDO` | Validade (legislação). Se preenchida, requires_human_review deve ser true. |
| `expiry_policy` | não | string ou null | max 300 |  |
| `read_minutes` | sim | integer | min 1; max 120 |  |
| `catalog_node_id` | sim | string | padrão `^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`; erro → `ID_FORMATO_INVALIDO` | Id real do nó no catálogo (`catalogo_snapshot.json`). |
| `topic_key` | não | string | max 120; padrão `^[a-z0-9_]+(\.[a-z0-9_]+)*$` |  |
| `order_index` | não | integer | min 0 |  |
| `version` | não | integer | min 1 | Extensão do contrato: versão do conteúdo para checar traduções desatualizadas. Padrão 1. O banco calcula `content_version` sozinho. |
| `lote` | não | string | max 64 | Preenchido pelo adaptador com o batch_id; ignorado se vier. |
| `review_state` | sim | enum: `rascunho`, `revisada_ia` | erro → `ESTADO_PROIBIDO` | Só rascunho e revisada_ia em lotes novos. aprovada/revisao_humana_pendente/aposentada são setadas pelo fluxo humano existente. |
| `requires_human_review` | sim | boolean |  |  |
| `published` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Sempre false: só o admin publica (admin_set_theory_review). |
| `reviewed_by_human` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Proibido true em lote de produção. |
| `human_reviewed_at` | não | constante `null` | erro → `ESTADO_PROIBIDO` | Proibido preencher em lote de produção. |

Exemplo mínimo válido (`exemplos/exemplo_ficha.json`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):

```json
{
 "contract_version": "1.1.0",
 "batch_id": "EXEMPLO-ficha",
 "frente": "EXEMPLO_SINTETICO",
 "produced_by": "teste",
 "produced_at": "2026-12-11T10:00:00Z",
 "records": [
  {
   "record_type": "ficha",
   "source_id": "EXEMPLO-matematica-0001",
   "slug": "exemplo-sintetico-topico",
   "subject": "matematica",
   "kind": "ficha",
   "level": "intermediario",
   "title": "EXEMPLO_SINTETICO Tópico de teste",
   "body_md": "## Ideia central\n\nTópico de teste exemplo. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Explicação\n\nSeja $a_{exemplo}=1$ e $b=2$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Erros comuns\n\n- Erro de teste exemplo.\n\n## Em resumo\n\n- Resumo de teste exemplo.",
   "locale": "pt-BR",
   "categories": [
    "enem"
   ],
   "references": [
    {
     "source": "Fonte de teste",
     "citation": "Capítulo 1, página 10",
     "url": "https://example.org/teste",
     "type": "site_oficial",
     "verified": "nao_verificada"
    }
   ],
   "reference_date": "2026-12-01",
   "read_minutes": 3,
   "catalog_node_id": "9751f8f3-54ba-466d-9ff2-1369e393ee4f",
   "topic_key": "matematica.teste",
   "version": 1,
   "review_state": "rascunho",
   "requires_human_review": true,
   "published": false
  }
 ]
}
```

## Tradução (`schema_traducao.json`)

Chave: `target_type` + `target_id` + `locale`. `source_version` = versão do conteúdo-fonte traduzido (ficha/flashcard: campo `version`; trilha: `version`). Banco hoje: `theory_sheet_translations` (title+body_md juntos), `learning_track_translations`, `learning_track_step_translations`.

- **Chave:** (`target_type`, `target_id`, `locale`) única no lote. `target_id`: ficha = `source_id`; trilha = `slug`; etapa = `<slug>#<posição>`; flashcard = `id`.
- **Obrigatórios por alvo:** ficha `title`+`body_md`; trilha `title`+`description`+`objectives` (mesmo número do original); etapa `title`+`objective`; flashcard `front_md`+`back_md`. Faltando → `TRAD_INCOMPLETA`.
- **Paridade com o original:** mesmo número de fórmulas `$..$`, de blocos de código e de cabeçalhos `##/###` (ficha e flashcard). `source_version` deve igualar a `version` da fonte (`TRAD_VERSAO_DESATUALIZADA`). EN usa ponto decimal, ES vírgula (D5), conferência editorial humana.
- **Relacionamentos:** a fonte precisa estar no lote (ou, com aviso `TRAD_FONTE_FORA_DO_LOTE`, no conteúdo existente; o importador atual não faz upsert avulso de tradução).
- **Estados:** mesmos limites da ficha (`review_state` só `rascunho|revisada_ia`; `published`/`reviewed_by_human` proibidos). Traduções de flashcard também podem vir embutidas em `flashcard.translations`.

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `record_type` | sim | constante `"traducao"` | erro → `TIPO_REGISTRO_DESCONHECIDO` |  |
| `target_type` | sim | enum: `ficha`, `trilha`, `etapa`, `flashcard` |  |  |
| `target_id` | sim | string | min 3; max 160 | ficha: source_id; trilha: slug; etapa: `<slug_da_trilha>#<posicao>`; flashcard: id FC-... |
| `locale` | sim | enum: `en`, `es` |  |  |
| `source_version` | sim | integer | min 1 |  |
| `title` | não | string | max 200 | ficha, trilha, etapa. Obrigatório nesses alvos. |
| `body_md` | não | string | max 60000 | ficha. Obrigatório. |
| `description` | não | string | max 1000 | trilha. |
| `objectives` | não | lista de string |  | trilha: mesma quantidade que o original. |
| `objective` | não | string | max 300 | etapa. |
| `front_md` | não | string | max 600 | flashcard. Obrigatório. |
| `back_md` | não | string | max 2000 | flashcard. Obrigatório. |
| `hint_md` | não | string | max 600 | flashcard, opcional. |
| `review_state` | não | enum: `rascunho`, `revisada_ia` | erro → `ESTADO_PROIBIDO` | Só rascunho e revisada_ia em lotes novos. aprovada/revisao_humana_pendente/aposentada são setadas pelo fluxo humano existente. |
| `published` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Sempre false: só o admin publica (admin_set_theory_review). |
| `reviewed_by_human` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Proibido true em lote de produção. |

Exemplo mínimo válido (`exemplos/exemplo_traducao.json`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):

```json
{
 "contract_version": "1.1.0",
 "batch_id": "EXEMPLO-traducao",
 "frente": "EXEMPLO_SINTETICO",
 "produced_by": "teste",
 "produced_at": "2026-12-11T10:00:00Z",
 "records": [
  {
   "record_type": "ficha",
   "source_id": "EXEMPLO-matematica-0001",
   "slug": "exemplo-sintetico-topico",
   "subject": "matematica",
   "kind": "ficha",
   "level": "intermediario",
   "title": "EXEMPLO_SINTETICO Tópico de teste",
   "body_md": "## Ideia central\n\nTópico de teste exemplo. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Explicação\n\nSeja $a_{exemplo}=1$ e $b=2$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Erros comuns\n\n- Erro de teste exemplo.\n\n## Em resumo\n\n- Resumo de teste exemplo.",
   "locale": "pt-BR",
   "categories": [
    "enem"
   ],
   "references": [
    {
     "source": "Fonte de teste",
     "citation": "Capítulo 1, página 10",
     "url": "https://example.org/teste",
     "type": "site_oficial",
     "verified": "nao_verificada"
    }
   ],
   "reference_date": "2026-12-01",
   "read_minutes": 3,
   "catalog_node_id": "9751f8f3-54ba-466d-9ff2-1369e393ee4f",
   "topic_key": "matematica.teste",
   "version": 1,
   "review_state": "rascunho",
   "requires_human_review": true,
   "published": false
  },
  {
   "record_type": "traducao",
   "target_type": "ficha",
   "target_id": "EXEMPLO-matematica-0001",
   "locale": "en",
   "source_version": 1,
   "title": "Test topic exemplo (en)",
   "body_md": "## Ideia central\n\nTópico de teste exemploen. exemploenx0 exemploenx1 exemploenx2 exemploenx3 exemploenx4 exemploenx5 exemploenx6 exemploenx7 exemploenx8 exemploenx9 exemploenx10 exemploenx11 exemploenx12 exemploenx13 exemploenx14 exemploenx15 exemploenx16 exemploenx17 exemploenx18 exemploenx19 exemploenx20 exemploenx21 exemploenx22 exemploenx23 exemploenx24 exemploenx25 exemploenx26 exemploenx27 exemploenx28 exemploenx29 exemploenx30 exemploenx31 exemploenx32 exemploenx33 exemploenx34 exemploenx35 exemploenx36 exemploenx37 exemploenx38 exemploenx39\n\n## Explicação\n\nSeja $a_{exemploen}=1$ e $b=2$. exemploenx0 exemploenx1 exemploenx2 exemploenx3 exemploenx4 exemploenx5 exemploenx6 exemploenx7 exemploenx8 exemploenx9 exemploenx10 exemploenx11 exemploenx12 exemploenx13 exemploenx14 exemploenx15 exemploenx16 exemploenx17 exemploenx18 exemploenx19 exemploenx20 exemploenx21 exemploenx22 exemploenx23 exemploenx24 exemploenx25 exemploenx26 exemploenx27 exemploenx28 exemploenx29 exemploenx30 exemploenx31 exemploenx32 exemploenx33 exemploenx34 exemploenx35 exemploenx36 exemploenx37 exemploenx38 exemploenx39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemploenx0 exemploenx1 exemploenx2 exemploenx3 exemploenx4 exemploenx5 exemploenx6 exemploenx7 exemploenx8 exemploenx9 exemploenx10 exemploenx11 exemploenx12 exemploenx13 exemploenx14 exemploenx15 exemploenx16 exemploenx17 exemploenx18 exemploenx19 exemploenx20 exemploenx21 exemploenx22 exemploenx23 exemploenx24 exemploenx25 exemploenx26 exemploenx27 exemploenx28 exemploenx29 exemploenx30 exemploenx31 exemploenx32 exemploenx33 exemploenx34 exemploenx35 exemploenx36 exemploenx37 exemploenx38 exemploenx39\n\n## Erros comuns\n\n- Erro de teste exemploen.\n\n## Em resumo\n\n- Resumo de teste exemploen."
  },
  {
   "record_type": "traducao",
   "target_type": "ficha",
   "target_id": "EXEMPLO-matematica-0001",
   "locale": "es",
   "source_version": 1,
   "title": "Test topic exemplo (es)",
   "body_md": "## Ideia central\n\nTópico de teste exemploes. exemploesx0 exemploesx1 exemploesx2 exemploesx3 exemploesx4 exemploesx5 exemploesx6 exemploesx7 exemploesx8 exemploesx9 exemploesx10 exemploesx11 exemploesx12 exemploesx13 exemploesx14 exemploesx15 exemploesx16 exemploesx17 exemploesx18 exemploesx19 exemploesx20 exemploesx21 exemploesx22 exemploesx23 exemploesx24 exemploesx25 exemploesx26 exemploesx27 exemploesx28 exemploesx29 exemploesx30 exemploesx31 exemploesx32 exemploesx33 exemploesx34 exemploesx35 exemploesx36 exemploesx37 exemploesx38 exemploesx39\n\n## Explicação\n\nSeja $a_{exemploes}=1$ e $b=2$. exemploesx0 exemploesx1 exemploesx2 exemploesx3 exemploesx4 exemploesx5 exemploesx6 exemploesx7 exemploesx8 exemploesx9 exemploesx10 exemploesx11 exemploesx12 exemploesx13 exemploesx14 exemploesx15 exemploesx16 exemploesx17 exemploesx18 exemploesx19 exemploesx20 exemploesx21 exemploesx22 exemploesx23 exemploesx24 exemploesx25 exemploesx26 exemploesx27 exemploesx28 exemploesx29 exemploesx30 exemploesx31 exemploesx32 exemploesx33 exemploesx34 exemploesx35 exemploesx36 exemploesx37 exemploesx38 exemploesx39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemploesx0 exemploesx1 exemploesx2 exemploesx3 exemploesx4 exemploesx5 exemploesx6 exemploesx7 exemploesx8 exemploesx9 exemploesx10 exemploesx11 exemploesx12 exemploesx13 exemploesx14 exemploesx15 exemploesx16 exemploesx17 exemploesx18 exemploesx19 exemploesx20 exemploesx21 exemploesx22 exemploesx23 exemploesx24 exemploesx25 exemploesx26 exemploesx27 exemploesx28 exemploesx29 exemploesx30 exemploesx31 exemploesx32 exemploesx33 exemploesx34 exemploesx35 exemploesx36 exemploesx37 exemploesx38 exemploesx39\n\n## Erros comuns\n\n- Erro de teste exemploes.\n\n## Em resumo\n\n- Resumo de teste exemploes."
  }
 ]
}
```

## Trilha (com etapas) (`schema_trilha.json`)

Espelha `trails/out/tracks_seed.json` / `content_upsert_learning_track`. Etapas aninhadas em `steps`.

- **Identificadores:** `slug` único. A **posição** identifica a etapa (1..n contíguas): manter a posição preserva ids e progresso dos alunos. Ficha da etapa por `source_id` (nunca slug), nó por UUID do catálogo.
- **Estados:** `status` só `rascunho|revisada_ia`; `published=false`; `requires_human_review` obrigatório. Publicar é ato admin (regra D3: etapa `mixed` precisa de ficha aprovada e publicada).
- **Kinds:** `theory|practice|mixed|review|assessment|mock` (1.0); `flashcards` e `error_review` são **since 1.1** e o banco atual recusa (check de `learning_track_steps.kind`): o adaptador os separa em `tracks_extensao_sem_destino.json`.
- **Restrições:** ≥ 1 etapa; posições 1..n sem repetição; pré-requisito = posição **anterior** existente, sem ciclo; `mixed|practice|theory` com ≥ 1 nó existente; `practice_target` 0..100; `est_minutes` ≥ 0; `config.positions`/`review_of_positions` apontam para posições anteriores; fichas citadas existem (aviso se fora dos nós da etapa); `mixed` sem ficha gera aviso.
- **Extensões since 1.1 (opcionais):** `sheet_ids[]` (alias de `sheet_source_ids`, convertido pelo adaptador), `flashcard_ids[]` (sem destino no banco) e os kinds acima; usar com `contract_version` < 1.1.0 → `EXTENSAO_REQUER_1_1`. `practice_target`, `practice_difficulty`, `est_minutes`, `prerequisite_positions`, `node_ids`, `sheet_source_ids` **já existem** no importador atual (1.0).

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `record_type` | sim | constante `"trilha"` | erro → `TIPO_REGISTRO_DESCONHECIDO` |  |
| `slug` | sim | string | max 120; padrão `^[a-z0-9]+(-[a-z0-9]+)*$`; erro → `SLUG_FORMATO_INVALIDO` |  |
| `title` | sim | string | min 3; max 200 |  |
| `description` | sim | string | min 3; max 1000 |  |
| `objectives` | sim | lista de string (min 1) |  |  |
| `subjects` | sim | lista de string (min 1) | sem repetição |  |
| `category` | sim | enum: `enem`, `vestibular`, `concurso` |  |  |
| `est_minutes` | sim | integer | min 0; max 6000; erro → `EST_MINUTOS_INVALIDO` |  |
| `status` | sim | enum: `rascunho`, `revisada_ia` | erro → `ESTADO_PROIBIDO` | Só rascunho e revisada_ia em lotes novos. aprovada/revisao_humana_pendente/aposentada são setadas pelo fluxo humano existente. |
| `published` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Sempre false: só o admin publica (admin_set_theory_review). |
| `reviewed_by_human` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Proibido true em lote de produção. |
| `requires_human_review` | sim | boolean |  |  |
| `version` | sim | integer | min 1 |  |
| `order_index` | não | integer | min 0 |  |
| `steps` | sim | lista de object (min 1) | erro → `TRILHA_SEM_ETAPAS` |  |

Campos de cada etapa (`steps[]`):

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `position` | sim | integer | min 1 | 1..n contíguo. A posição identifica a etapa (preserva id/progresso). |
| `kind` | sim | enum: `theory`, `practice`, `mixed`, `review`, `assessment`, `mock`, `flashcards`, `error_review` | erro → `ETAPA_KIND_INVALIDO` | theory\|practice\|mixed\|review\|assessment\|mock (1.0). `flashcards` e `error_review` são since 1.1 e o banco atual recusa (check de kind). |
| `title` | sim | string | min 3; max 200 |  |
| `objective` | sim | string | min 3; max 300 |  |
| `node_ids` | não | lista de string | sem repetição |  |
| `sheet_source_ids` | não | lista de string | sem repetição | Fichas por source_id (nunca por slug). |
| `practice_target` | não | integer | min 0; max 100; erro → `PRACTICE_TARGET_INVALIDO` |  |
| `practice_difficulty` | não | enum: `facil`, `medio`, `dificil` |  |  |
| `est_minutes` | não | integer | min 0; max 600; erro → `EST_MINUTOS_INVALIDO` |  |
| `prerequisite_positions` | não | lista de integer | sem repetição | Posições anteriores (< position). |
| `config` | não | object |  | Livre; chaves usadas: only_practice, reason, positions, review_of_positions, question_count, pass_pct. |
| `sheet_ids` | não | lista de string | sem repetição | Extensão 1.1: alias de sheet_source_ids (o importador só entende sheet_source_ids; o adaptador converte). *(since 1.1)* |
| `flashcard_ids` | não | lista de string | sem repetição | Extensão 1.1: flashcards da etapa. Sem destino no banco. *(since 1.1)* |

Exemplo mínimo válido (`exemplos/exemplo_trilha.json`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):

```json
{
 "contract_version": "1.1.0",
 "batch_id": "EXEMPLO-trilha",
 "frente": "EXEMPLO_SINTETICO",
 "produced_by": "teste",
 "produced_at": "2026-12-11T10:00:00Z",
 "records": [
  {
   "record_type": "ficha",
   "source_id": "EXEMPLO-matematica-0001",
   "slug": "exemplo-sintetico-topico",
   "subject": "matematica",
   "kind": "ficha",
   "level": "intermediario",
   "title": "EXEMPLO_SINTETICO Tópico de teste",
   "body_md": "## Ideia central\n\nTópico de teste exemplo. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Explicação\n\nSeja $a_{exemplo}=1$ e $b=2$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Erros comuns\n\n- Erro de teste exemplo.\n\n## Em resumo\n\n- Resumo de teste exemplo.",
   "locale": "pt-BR",
   "categories": [
    "enem"
   ],
   "references": [
    {
     "source": "Fonte de teste",
     "citation": "Capítulo 1, página 10",
     "url": "https://example.org/teste",
     "type": "site_oficial",
     "verified": "nao_verificada"
    }
   ],
   "reference_date": "2026-12-01",
   "read_minutes": 3,
   "catalog_node_id": "9751f8f3-54ba-466d-9ff2-1369e393ee4f",
   "topic_key": "matematica.teste",
   "version": 1,
   "review_state": "rascunho",
   "requires_human_review": true,
   "published": false
  },
  {
   "record_type": "trilha",
   "slug": "exemplo-sintetico-trilha",
   "title": "EXEMPLO_SINTETICO Trilha de teste",
   "description": "Descrição de teste da trilha.",
   "objectives": [
    "Objetivo A de teste",
    "Objetivo B de teste"
   ],
   "subjects": [
    "matematica"
   ],
   "category": "enem",
   "est_minutes": 60,
   "status": "rascunho",
   "published": false,
   "version": 1,
   "requires_human_review": true,
   "steps": [
    {
     "position": 1,
     "kind": "mixed",
     "title": "Etapa de teste 1",
     "objective": "Objetivo de teste 1",
     "node_ids": [
      "9751f8f3-54ba-466d-9ff2-1369e393ee4f"
     ],
     "sheet_source_ids": [
      "EXEMPLO-matematica-0001"
     ],
     "practice_target": 5,
     "est_minutes": 10,
     "prerequisite_positions": [],
     "config": {}
    },
    {
     "position": 2,
     "kind": "practice",
     "title": "Etapa de teste 2",
     "objective": "Objetivo de teste 2",
     "node_ids": [
      "9751f8f3-54ba-466d-9ff2-1369e393ee4f"
     ],
     "sheet_source_ids": [],
     "practice_target": 5,
     "est_minutes": 10,
     "prerequisite_positions": [
      1
     ],
     "config": {
      "only_practice": true
     }
    },
    {
     "position": 3,
     "kind": "review",
     "title": "Etapa de teste 3",
     "objective": "Objetivo de teste 3",
     "node_ids": [
      "9751f8f3-54ba-466d-9ff2-1369e393ee4f"
     ],
     "sheet_source_ids": [],
     "practice_target": 5,
     "est_minutes": 10,
     "prerequisite_positions": [],
     "config": {
      "review_of_positions": [
       1,
       2
      ]
     }
    },
    {
     "position": 4,
     "kind": "assessment",
     "title": "Etapa de teste 4",
     "objective": "Objetivo de teste 4",
     "node_ids": [
      "9751f8f3-54ba-466d-9ff2-1369e393ee4f"
     ],
     "sheet_source_ids": [],
     "practice_target": 5,
     "est_minutes": 10,
     "prerequisite_positions": [],
     "config": {
      "positions": [
       1,
       2
      ],
      "question_count": 10,
      "pass_pct": 70
     }
    }
   ]
  }
 ]
}
```

## Flashcard (novo) (`schema_flashcard.json`)

Sem implementação anterior: as tabelas ainda não existem. O adaptador só gera `flashcards_seed.json` validado.

- **Identificador:** `FC-<subject>-<node8>-<nnnn>` com `node8` = 8 primeiros hex do `catalog_node_id` e `subject` = matéria do nó (`FLASHCARD_ID_DIVERGENTE`); único no lote e no existente.
- **Estados:** como a ficha (`rascunho|revisada_ia`; `published=false`).
- **Relacionamentos:** flashcard → nó (obrigatório, mesmo UUID do catálogo); → ficha de origem (`source_sheet_id`, opcional; precisa existir; aviso se em outro ramo do catálogo); ← etapas (`flashcard_ids`, since 1.1).
- **Restrições:** `front_md` ≤ 600 e `back_md` ≤ 2000 caracteres; Markdown restrito **sem cabeçalhos**; LaTeX balanceado; frente+verso repetidos = `CONTEUDO_DUPLICADO_LOTE`; traduções embutidas en/es com frente e verso, mesma contagem de fórmulas.
- **Destino:** as tabelas de flashcards **ainda não existem**: o adaptador só gera `flashcards_seed.json` validado, marcado "sem destino de banco ainda".

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `record_type` | sim | constante `"flashcard"` | erro → `TIPO_REGISTRO_DESCONHECIDO` |  |
| `id` | sim | string | padrão `^FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}$`; erro → `ID_FORMATO_INVALIDO` | `FC-<subject>-<node8>-<nnnn>`; node8 = 8 primeiros hex do catalog_node_id; subject = matéria do nó. |
| `catalog_node_id` | sim | string | padrão `^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`; erro → `ID_FORMATO_INVALIDO` | Mesmo UUID do catálogo. |
| `subject` | sim | string | padrão `^[a-z0-9_]+$` | Matéria (chave do catálogo); deve ser a matéria do nó. |
| `kind` | sim | enum: `conceito`, `pergunta_resposta`, `formula`, `vocabulario`, `data`, `comparacao`, `regra`, `erro_frequente` |  |  |
| `front_md` | sim | string | min 1; max 600 | Frente. Markdown restrito + LaTeX. |
| `back_md` | sim | string | min 1; max 2000 | Verso. Markdown restrito + LaTeX. |
| `hint_md` | não | string | max 600 |  |
| `level` | sim | enum: `fundamental`, `intermediario`, `avancado` |  |  |
| `categories` | sim | lista de enum: `enem`, `vestibular`, `concurso` (min 1) | sem repetição |  |
| `tags` | não | lista de string | sem repetição |  |
| `source_sheet_id` | não | string | padrão `^[A-Z][A-Z0-9]{0,7}-[a-z0-9_]+-[0-9]{4}$\|^[A-Za-z0-9_-]+$` | source_id da ficha de origem (opcional). |
| `references` | não | lista de objeto (schema_referencia.json) |  |  |
| `review_state` | sim | enum: `rascunho`, `revisada_ia` | erro → `ESTADO_PROIBIDO` | Só rascunho e revisada_ia em lotes novos. aprovada/revisao_humana_pendente/aposentada são setadas pelo fluxo humano existente. |
| `requires_human_review` | sim | boolean |  |  |
| `published` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Sempre false: só o admin publica (admin_set_theory_review). |
| `reviewed_by_human` | não | constante `false` | erro → `ESTADO_PROIBIDO` | Proibido true em lote de produção. |
| `human_reviewed_at` | não | constante `null` | erro → `ESTADO_PROIBIDO` | Proibido preencher em lote de produção. |
| `version` | sim | integer | min 1 |  |
| `translations` | não | object |  |  |

Item de `translations.en|es`:

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `front_md` | sim | string | max 600 |  |
| `back_md` | sim | string | max 2000 |  |
| `hint_md` | não | string | max 600 |  |

Exemplo mínimo válido (`exemplos/exemplo_flashcard.json`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):

```json
{
 "contract_version": "1.1.0",
 "batch_id": "EXEMPLO-flashcard",
 "frente": "EXEMPLO_SINTETICO",
 "produced_by": "teste",
 "produced_at": "2026-12-11T10:00:00Z",
 "records": [
  {
   "record_type": "ficha",
   "source_id": "EXEMPLO-matematica-0001",
   "slug": "exemplo-sintetico-topico",
   "subject": "matematica",
   "kind": "ficha",
   "level": "intermediario",
   "title": "EXEMPLO_SINTETICO Tópico de teste",
   "body_md": "## Ideia central\n\nTópico de teste exemplo. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Explicação\n\nSeja $a_{exemplo}=1$ e $b=2$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n$$a+b=3$$\n\n## Exemplo resolvido\n\nSomando, $a+b=3$. exemplox0 exemplox1 exemplox2 exemplox3 exemplox4 exemplox5 exemplox6 exemplox7 exemplox8 exemplox9 exemplox10 exemplox11 exemplox12 exemplox13 exemplox14 exemplox15 exemplox16 exemplox17 exemplox18 exemplox19 exemplox20 exemplox21 exemplox22 exemplox23 exemplox24 exemplox25 exemplox26 exemplox27 exemplox28 exemplox29 exemplox30 exemplox31 exemplox32 exemplox33 exemplox34 exemplox35 exemplox36 exemplox37 exemplox38 exemplox39\n\n## Erros comuns\n\n- Erro de teste exemplo.\n\n## Em resumo\n\n- Resumo de teste exemplo.",
   "locale": "pt-BR",
   "categories": [
    "enem"
   ],
   "references": [
    {
     "source": "Fonte de teste",
     "citation": "Capítulo 1, página 10",
     "url": "https://example.org/teste",
     "type": "site_oficial",
     "verified": "nao_verificada"
    }
   ],
   "reference_date": "2026-12-01",
   "read_minutes": 3,
   "catalog_node_id": "9751f8f3-54ba-466d-9ff2-1369e393ee4f",
   "topic_key": "matematica.teste",
   "version": 1,
   "review_state": "rascunho",
   "requires_human_review": true,
   "published": false
  },
  {
   "record_type": "flashcard",
   "id": "FC-matematica-9751f8f3-0001",
   "catalog_node_id": "9751f8f3-54ba-466d-9ff2-1369e393ee4f",
   "subject": "matematica",
   "kind": "pergunta_resposta",
   "front_md": "EXEMPLO_SINTETICO: quanto vale $2+2$?",
   "back_md": "Vale $4$ (flashcard de teste).",
   "level": "fundamental",
   "categories": [
    "enem"
   ],
   "tags": [
    "teste"
   ],
   "source_sheet_id": "EXEMPLO-matematica-0001",
   "references": [],
   "review_state": "rascunho",
   "requires_human_review": true,
   "published": false,
   "version": 1,
   "translations": {
    "en": {
     "front_md": "EXEMPLO_SINTETICO: how much is $2+2$?",
     "back_md": "It is $4$ (test flashcard)."
    },
    "es": {
     "front_md": "EXEMPLO_SINTETICO: ¿cuánto vale $2+2$?",
     "back_md": "Vale $4$ (tarjeta de prueba)."
    }
   }
  }
 ]
}
```

## Referência (`schema_referencia.json`)

Objeto usado em `references[]` de fichas e flashcards. Espelha o que o importador grava (`source`, `citation`, `url`); `isbn`, `type`, `verified` e `verificacao` são preservados no jsonb `refs` pelo importador.

- Objeto usado em `references[]` (ficha, flashcard); não é registro avulso. `source`+`citation` obrigatórios; `url` https obrigatória para `type` = `legislacao|norma_oficial|site_oficial|artigo` (`REF_URL_AUSENTE`), opcional para livro/curricular/outro. O importador grava só `source`, `citation`, `url`; `type`/`verified`/`verificacao` são extensões do contrato (ainda sem coluna).
- `verified` não substitui revisão humana: a ficha nunca vira `aprovada` pelo lote.

| Campo | Obrig. | Tipo | Limites / código | Descrição |
|---|---|---|---|---|
| `source` | sim | string | min 3; max 600 | Nome da obra/norma/órgão. |
| `citation` | sim | string | min 3; max 600 | Citação precisa (artigo, página, capítulo). |
| `url` | não | string | max 600; padrão `^https://[^\s]+$`; erro → `REF_URL_NAO_HTTPS` | URL https. Obrigatória para type legislacao\|norma_oficial\|site_oficial\|artigo. |
| `type` | não | enum: `legislacao`, `norma_oficial`, `site_oficial`, `artigo`, `livro`, `curricular`, `outro` |  | Tipo da fonte; define se `url` é obrigatória. Padrão: outro. *(since 1.0)* |
| `verified` | não | enum: `nao_verificada`, `verificada`, `parcial` |  | Se a fonte foi conferida (não substitui revisão humana). |
| `verificacao` | não | object |  | Registro da conferencia (formato real dos seeds): data (AAAA-MM-DD), metodo (websearch\|webfetch\|...), situacao (verificada\|parcial\|...), nota e evidencia[] (URLs). Preservado integralmente pelo importador em theory_sheets.refs. |
| `isbn` | não | string | max 40 | ISBN quando a fonte e livro (aceito como alternativa a URL, como no importador). |

Exemplo mínimo válido (`exemplos/exemplo_referencia.fragmento`; todos têm `EXEMPLO_SINTETICO` e são recusados sem `--permitir-exemplos`):

```json
{
 "source": "EXEMPLO_SINTETICO Fonte de teste",
 "citation": "Capítulo 1, página 10",
 "url": "https://example.org/teste",
 "type": "site_oficial",
 "verified": "nao_verificada"
}
```

## Códigos de validação

Cada problema traz `arquivo`, `registro` (id ou `#índice`), `campo` (json-path), `codigo`, `severidade` e `motivo`. Exit code 0 só sem erros; avisos não reprovam.

| Código | Severidade | Significado |
|---|---|---|
| `ARQUIVO_TRABALHO_NO_TEXTO` | erro | nome de arquivo de trabalho no texto |
| `CAMPO_DESCONHECIDO` | erro | campo que o contrato nao define |
| `CAMPO_OBRIGATORIO_AUSENTE` | erro | campo obrigatorio ausente |
| `CARACTER_CONTROLE` | erro | caractere de controle ou invisivel |
| `CONFIG_POSICAO_INVALIDA` | erro | config.positions/review_of_positions com posicao inexistente ou nao anterior |
| `CONTEUDO_DUPLICADO_EXISTENTE` | erro | corpo identico ao de ficha existente |
| `CONTEUDO_DUPLICADO_LOTE` | erro | corpo identico (normalizado) a outro registro do lote |
| `CONTEUDO_SIMILAR_EXISTENTE` | erro|aviso | idem contra fichas existentes da mesma materia |
| `CONTEUDO_SIMILAR_LOTE` | erro|aviso | similaridade de 4-gramas >= 0.85 (erro) ou >= 0.60 (aviso) no lote; flashcard com mesma frente (aviso) |
| `CONTRATO_VERSAO_INCOMPATIVEL` | erro | contract_version ausente do padrao 1.x.y ou maior que o suportado |
| `DATA_FORMATO_INVALIDO` | erro | data fora de AAAA-MM-DD / ISO 8601 |
| `ENCODING_INVALIDO` | erro | arquivo fora de UTF-8 |
| `ENVELOPE_INVALIDO` | erro | raiz nao e objeto, ou JSONL sem cabecalho na 1a linha |
| `ESTADO_INCOMPATIVEL` | erro | expires_at (normativa) com requires_human_review=false |
| `ESTADO_PROIBIDO` | erro | aprovada/revisao_humana_pendente/published=true/reviewed_by_human=true em lote de producao |
| `EST_MINUTOS_INVALIDO` | erro | est_minutes negativo ou acima do limite |
| `ETAPA_FICHA_INEXISTENTE` | erro | etapa cita ficha ausente do lote e do existente |
| `ETAPA_FLASHCARD_INEXISTENTE` | erro | etapa cita flashcard inexistente |
| `ETAPA_KIND_INVALIDO` | erro | kind fora de theory|practice|mixed|review|assessment|mock|flashcards|error_review |
| `ETAPA_MIXED_SEM_FICHA` | aviso | etapa mixed sem ficha (nao passa na D3) |
| `ETAPA_MIXED_SEM_NO` | erro | etapa mixed/practice/theory sem no |
| `ETAPA_POSICAO_DUPLICADA` | erro | posicao repetida |
| `ETAPA_POSICAO_NAO_CONTIGUA` | erro | posicoes diferentes de 1..n |
| `EXEMPLO_SINTETICO` | erro | registro/lote de exemplo (so com --permitir-exemplos) |
| `EXTENSAO_REQUER_1_1` | erro | recurso since 1.1 em lote que declara contrato 1.0.x |
| `FICHA_FORA_DOS_NOS_DA_ETAPA` | aviso | ficha da etapa esta fora dos nos da etapa (e descendentes) |
| `FLASHCARD_FICHA_INEXISTENTE` | erro | source_sheet_id inexistente |
| `FLASHCARD_FICHA_NO_DIVERGENTE` | aviso | ficha de origem em outro ramo do catalogo |
| `FLASHCARD_ID_DIVERGENTE` | erro | id FC-<subject>-<node8>-<nnnn> nao bate com subject/no |
| `FORMATACAO_ESPACOS` | aviso | espacos no fim de linha, linhas em branco em excesso, tabs |
| `FORMATO_INVALIDO` | erro | texto nao casa com o padrao |
| `ID_DUPLICADO_EXISTENTE` | erro|aviso | id ja existe no conteudo existente (aviso com --permitir-atualizacao) |
| `ID_DUPLICADO_LOTE` | erro | id/slug/chave repetido no lote (e entre arquivos) |
| `ID_FORMATO_INVALIDO` | erro | id/UUID fora do formato |
| `ID_INTERNO_NO_TEXTO` | erro | id interno de trabalho dentro do texto |
| `ITEM_DUPLICADO` | erro | itens repetidos em lista unica |
| `JSONL_INVALIDO` | erro | linha de .jsonl que nao parseia |
| `JSON_INVALIDO` | erro | arquivo .json que nao parseia |
| `LATEX_CHAVES_DESBALANCEADAS` | erro | chaves { } desbalanceadas em formula |
| `LATEX_COMANDO_PROIBIDO` | erro | \input/\write/\def etc. |
| `LATEX_DELIMITADOR_DESBALANCEADO` | erro | $ ou $$ sem par |
| `LATEX_ENV_NAO_FECHADO` | erro | \begin sem \end |
| `LATEX_ESPACO_DELIMITADOR` | aviso | espaco junto ao $: provavel cifrao de dinheiro |
| `LIMITE_VIOLADO` | erro | tamanho/quantidade/valor fora dos limites |
| `LOTE_VAZIO` | erro | records ausente ou vazio |
| `MARCADOR_IA` | erro | marcador de resposta de IA (Claro!, ChatGPT, ...) |
| `MATERIA_INCORRETA` | erro | subject diferente da materia do no |
| `MD_CERCA_NAO_FECHADA` | erro | cerca ``` sem fechamento |
| `MD_HTML_CRU` | erro | HTML cru |
| `MD_IMAGEM_NAO_HTTPS` | erro | imagem nao https |
| `MD_LINK_NAO_HTTPS` | erro | link nao https |
| `MD_TABELA_COLUNAS` | erro | linhas de tabela com numero de colunas diferente |
| `MD_TITULO_FORA_PADRAO` | erro | cabecalho que nao e ##/### (flashcard: nenhum cabecalho) |
| `META_TEXTO_PROCESSO` | erro | meta-texto de processo que import_theory.py recusa (webfetch, a conferir, rascunho desta ficha...) |
| `MOJIBAKE` | erro | texto corrompido tipo 'Ã©' |
| `NOTA_INTERNA` | erro | nota interna de producao (revisao humana, conferir antes, verificar_fonte) |
| `NO_INEXISTENTE` | erro | catalog_node_id/node_ids ausente do catalogo |
| `PLACEHOLDER` | erro | TODO/TBD/FIXME/XXX/lorem/[...] |
| `PRACTICE_TARGET_INVALIDO` | erro | practice_target fora de 0..100 |
| `PREREQ_CICLO` | erro | ciclo de pre-requisitos |
| `PREREQ_FUTURO` | erro | pre-requisito aponta para a propria posicao ou posterior |
| `PREREQ_INEXISTENTE` | erro | pre-requisito aponta para posicao que nao existe |
| `REF_AUSENTE` | erro | ficha sem referencias |
| `REF_URL_AUSENTE` | erro | referencia de tipo que exige url |
| `REF_URL_NAO_HTTPS` | erro | url que nao e https |
| `REGISTRO_NAO_OBJETO` | erro | registro que nao e objeto |
| `SLUG_DUPLICADO_EXISTENTE` | erro | slug ja usado por outra ficha existente |
| `SLUG_DUPLICADO_LOTE` | erro | slug de ficha repetido no lote |
| `SLUG_FORMATO_INVALIDO` | erro | slug fora de [a-z0-9-] |
| `TIPO_INVALIDO` | erro | tipo JSON errado |
| `TIPO_REGISTRO_DESCONHECIDO` | erro | record_type fora de ficha|traducao|trilha|flashcard |
| `TRAD_BLOCOS_CODIGO_DIFERENTES` | erro | numero de blocos de codigo difere |
| `TRAD_CABECALHOS_DIFERENTES` | erro | numero de cabecalhos ##/### difere |
| `TRAD_FONTE_FORA_DO_LOTE` | aviso | fonte so existe no conteudo existente |
| `TRAD_FONTE_INEXISTENTE` | erro | id da fonte da traducao nao existe |
| `TRAD_FORMULAS_DIFERENTES` | erro | numero de formulas $..$ difere do original |
| `TRAD_INCOMPLETA` | erro | traducao sem campo obrigatorio do alvo (title/body, front/back...) ou objetivos em numero diferente |
| `TRAD_LOCALE_FALTANTE` | aviso | so uma das traducoes en/es foi enviada |
| `TRAD_VERSAO_DESATUALIZADA` | erro | source_version diferente da versao da fonte |
| `TRILHA_SEM_ETAPAS` | erro | trilha com 0 etapas |
| `VALOR_FORA_DO_ENUM` | erro | valor fora da lista permitida |

Os schemas anotam `x-codigo` (código emitido quando o nó falha) e `x-codigo-ausente` (campo obrigatório ausente); sem anotação valem os códigos genéricos (`CAMPO_OBRIGATORIO_AUSENTE`, `TIPO_INVALIDO`, `VALOR_FORA_DO_ENUM`, `FORMATO_INVALIDO`, `LIMITE_VIOLADO`, `CAMPO_DESCONHECIDO`, `ITEM_DUPLICADO`).

