# Guia único: produção de conteúdo (ChatGPT) e publicação sem novo build

Versão 1.6.0 · branch `feat/learning-release-1.6.0`. Este é o documento de referência. Os contratos campo a campo continuam em `tool/content/learning/contratos/README_CONTRATOS.md` (gerado dos schemas); aqui estão o fluxo, as regras e o que foi provado em homologação.

## 1. Princípio

O app instalado não tem conteúdo pedagógico embutido: teoria, flashcards, trilhas, traduções e questões vêm do Supabase por RPC. Por isso **novo conteúdo, atualização, despublicação e tópicos novos não exigem build, APK, IPA nem atualização do app**. Só mudança de contrato (coluna, RPC, tipo de etapa) exige versão nova.

## 2. Papéis e o que cada um pode fazer

| Quem | Faz | Nunca faz |
|---|---|---|
| ChatGPT (produção) | Gera arquivos de lote no envelope abaixo, valida com `validate_batch.py`, devolve um arquivo por lote | Aprovar, publicar, marcar `reviewed_by_human`, inventar `catalog_node_id`, tocar produção |
| Importador (`apply_*_to_db.py`) | Grava como `rascunho`/`revisada_ia`, nunca publica | Publicar, aprovar |
| Revisor humano / admin | Aprova e publica via RPC admin (seção 5) | — |

Regras D1–D5 (impostas pelo banco): só `aprovada` por humano publica; trilha só publica se todas as etapas `mixed` têm ficha aprovada; ES usa vírgula decimal; IA não é revisão humana; despublicar é sempre possível.

## 3. Envelope e contratos (resumo)

Um arquivo por lote: `{contract_version, batch_id, frente, produced_by, produced_at, records[]}` (JSON ou JSONL). Tipos de `record_type`: `ficha`, `traducao`, `trilha`, `flashcard`.

| Contrato | Schema | Id | Pontos que mais reprovam |
|---|---|---|---|
| Ficha de teoria | `schema_ficha_teorica.json` | `^[A-Z][A-Z0-9]{0,7}-[a-z0-9_]+-[0-9]{4}$` | `catalog_node_id` inexistente, matéria ≠ matéria do nó, Markdown fora do permitido, referência sem https, texto interno (TODO) |
| Tradução (en/es) | `schema_traducao.json` | id da fonte + `locale` + `source_version` | `source_version` ≠ versão vigente da ficha (`TRAD_VERSAO_DESATUALIZADA`), ES sem vírgula decimal |
| Trilha | `schema_trilha.json` | slug | etapa `mixed` sem ficha; `sheet_source_ids` inexistente; etapas `flashcards`/`error_review` precisam de `node_ids` do catálogo |
| Flashcard | `schema_flashcard.json` | `FC-<matéria>-<node8>-<nnnn>` | `source_sheet_id` de ficha inexistente, frente/verso vazios, `kind` inválido |
| Referência | `schema_referencia.json` | — | URL obrigatória; `verificacao` opcional |

IDs curriculares: sempre o UUID real de `catalog_nodes` do pacote (`pacote/out/work/*`). Versionamento semver por registro; **mesma versão = idempotente (não duplica)**; mudar conteúdo exige subir `version`. Deduplicação: o validador compara com as fichas já existentes (mesmo nó + tipo) e com os `source_id` do lote.

Arquivos de exemplo válidos (sintéticos, passam no validador): `tool/content/learning/contratos/exemplos/` (`exemplo_ficha.json`, `exemplo_traducao.json`, `exemplo_trilha.json`, `exemplo_flashcard.json`, `exemplo_lote.jsonl`). Fixtures inválidas, uma por código de erro: `contratos/fixtures/invalidas/`. Os lotes reais usados na homologação 1.6.0 são gerados por `supabase/tests/local/hml_content.py`.

## 4. Fluxo de produção (comandos reais)

```
python tool/content/learning/contratos/validate_batch.py LOTE.json --relatorio-dir -   # exit 0 = ok
python tool/content/learning/contratos/batch_to_seed.py LOTE.json --saida SEED_DIR     # seeds determinísticos
LEARN_DB_URL=... python tool/content/learning/apply_to_db.py --sheets SEED_DIR/fichas_seed.json --tracks SEED_DIR/tracks_seed.json            # dry-run (padrão)
LEARN_DB_URL=... python tool/content/learning/apply_to_db.py ... --apply                                                                    # grava (autorização)
LEARN_DB_URL=... python tool/content/learning/apply_to_db.py --translations SEED_DIR/traducoes_fora_do_lote.json --apply                  # traduções
LEARN_DB_URL=... FC_CONFIRM_DISPOSABLE=1 python tool/content/learning/apply_flashcards_to_db.py SEED_DIR/flashcards_seed.json --batch-id ID --apply --confirm-disposable
```

(`--confirm-disposable` é só para banco descartável; em produção a importação de flashcards segue o procedimento autorizado do dono.) Trilhas com etapas `flashcards`/`error_review` agora entram em `tracks_seed.json` (antes iam para um arquivo "sem destino"). Dependências entre lotes (ficha de lote anterior): o validador lê os seeds existentes (`extra_existentes`).

## 5. Aprovar, publicar e despublicar (RPCs admin, JWT de admin verificado)

| Ação | RPC |
|---|---|
| Aprovar e publicar ficha | `admin_set_theory_review(p_ids, 'aprovada', p_note, true)` |
| Despublicar ficha | `admin_set_theory_review(p_ids, 'rascunho', p_note, false)` |
| Publicar / despublicar flashcard | `admin_review_flashcard(p_id, p_version, true|false)` |
| Publicar / aposentar trilha | `admin_set_learning_track_status(p_track_id, 'publicada'|'aposentada', p_note)` |
| Tradução avulsa | `content_upsert_theory_translation(p_source_id, p_locale, p_title, p_body_md, p_source_version)` |
| Tópico e questões novas | inserir em `catalog_nodes` / `questions` pelo fluxo de questões já existente |

## 6. Como e quando o app instalado enxerga a mudança (medido em homologação)

Homologação: Postgres+Auth+PostgREST locais descartáveis, app debug no emulador, conta Premium, **sem rebuild nem reinstalação entre as fases**.

| Fase | Ação | Resultado no app instalado |
|---|---|---|
| p1 | Ficha nova em matéria sem teoria (Português) | Aba **Teoria** aparece na matéria; imediatamente após importar a aba ainda não existia (cópia de ≤30 s); ~45 s depois, ao reentrar na matéria, apareceu |
| p2 | Flashcards novos em Português | Disponíveis por RPC; cartões entram nas sessões por nó |
| p3 | Trilha nova (Português) | Aba **Trilhas** aparece na matéria após reabrir o app |
| p4 | Tradução EN/ES de ficha existente | Título e corpo em EN ao reabrir a ficha (idioma do aparelho); sem tradução, mostra PT com aviso "ainda não disponível no seu idioma" |
| p5 | Ficha existente sobe para versão 2 | Reabrir a ficha mostra o texto novo; **a tradução antiga continua exibida** (ver regra abaixo) |
| p6 | Despublicar ficha, cartão e aposentar trilha | Itens somem da lista ao reabrir a tela; `get_learning_availability` deixa de listar a matéria (trilha de Português some) |
| p7 | Tópico novo (`filosofia`) com 14 questões | Matéria **Philosophy** aparece na grade de Praticar após novo início do app (cache da grade: 10 min na sessão) |

Mecanismo: o app revalida a disponibilidade (`get_learning_availability`, `get_flashcard_node_availability`) ao entrar nas telas, com intervalo mínimo de 30 s; listas de teoria e trilhas são consultadas a cada abertura; a grade de matérias tem cache de 10 min na sessão (`SubjectCatalogRepository._otherTtl`) e é atualizada em novo início. `content_version` e `clearProtectedContent()` só limpam o cache offline quando a versão de conteúdo muda. Features vazias não aparecem: sem fichas/trilhas na matéria a aba não é exibida (confirmado em Português antes da p1 e após a p6).

**Regra operacional (tradução desatualizada):** o servidor marca `translation_stale` quando `source_version` < versão da ficha, mas o app **não** usa esse sinal. Ao subir a versão de uma ficha, envie as traduções em/es com o novo `source_version` no **mesmo lote**; até lá o usuário EN/ES vê a tradução antiga. O importador não tem upsert avulso de tradução quando a fonte está só no banco (`LACUNAS_IMPORTADOR.md`): nesse caso use `content_upsert_theory_translation`.

## 7. Critérios reais de conclusão (provados no aparelho)

Uma etapa nunca conclui por abrir a tela: "Marcar teoria como estudada" é recusada até a leitura (`theory_not_read`); prática exige o número de respostas; flashcards exigem cartões estudados por tópico (`study_step_status`); revisão de erros exige zero pendentes. Trilha completa: 5/5 etapas, progresso e histórico de avaliações persistem após encerrar o app.

## 8. Segurança comprovada

Sem Premium: 402 `premium_required` em todas as RPCs de teoria, trilhas e flashcards; com Premium expirado o app mostra a assinatura; dados por usuário isolados por RLS. Limites desta homologação: o *grant* offline RSA não existe no stack local (expiração offline só nos testes unitários); iOS não foi executado (ambiente Windows).

## 9. Ordem segura de implantação em produção (nada foi aplicado)

1. Backup lógico; `migration-rls-check`; suíte SQL completa em Postgres 17 descartável.
2. Migrations em ordem de nome, à mão (produção não tem `schema_migrations`; nunca `db push`): `20270110000100_learning_theory_tracks` (ainda não aplicada) → `20270111000100_catalog_question_stats` e `20270111000200_practice_navigation_rpcs` (já em produção sob nomes do histórico real; só reaplicar se faltar) → `20270112000300_flashcards_srs`.
3. Conferir: `theory_sheets` = 0, RPCs existem, `anon` sem EXECUTE.
4. Só então publicar o app 1.6.0 (as telas se escondem sozinhas se a RPC faltar; recuar não exige nova versão). Rollbacks: `supabase/rollbacks/`.
5. Importar conteúdo por lotes aprovados (seção 4); aprovar e publicar (seção 5).

## 10. Checklist de preparação da 1.6.0

- [ ] Suítes Flutter, SQL e Python verdes na branch; Web build compila.
- [ ] Versão/build ainda 1.5.1+18 (não alterada nesta etapa).
- [ ] Migrations de produção aplicadas na ordem acima, com backup.
- [ ] QA logado do dono em aparelho físico (Android) e iOS no Mac.
- [ ] Revisão humana das fichas elegíveis antes de qualquer publicação.
- [ ] Merge na main e artefatos assinados só com autorização.
