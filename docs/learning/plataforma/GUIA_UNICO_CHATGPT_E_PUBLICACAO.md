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

## 5.1. Execução em produção (somente com autorização explícita do dono)

Regras: o ChatGPT/agente **nunca** aprova, publica nem marca revisão humana; as funções `content_upsert_*` só aceitam `rascunho`/`revisada_ia` (o banco recusa o resto) e ficam restritas a `service_role`/superusuário. Cada passo abaixo exige um "sim" do dono àquele lote, dado no chat; credenciais só pelo cofre, nunca em arquivo, commit, log ou mensagem. Sem GitHub Actions: nada roda no CI.

1. **GitHub:** o lote validado (`LOTE.json`) e os seeds gerados vão para uma branch/PR de conteúdo; o dono revisa o diff. Nada é executado por commit.
2. **Dry-run:** `batch_to_seed.py` + `apply_to_db.py` sem `--apply` (rollback) e conferência dos números (fichas, trilhas, referências ausentes) contra o banco de **homologação**.
3. **Produção, fichas/trilhas/traduções:** `apply_to_db.py` com `LEARN_DB_URL` de produção (injetado do cofre, sem imprimir), primeiro sem `--apply` e depois com `--apply`; reimportar é idempotente. Rodado pelo agente com acesso a shell, não pelo ChatGPT sozinho.
4. **Produção, flashcards:** `apply_flashcards_to_db.py` só aceita banco local (de propósito). Em produção, pelo conector Supabase (SQL), dentro de **um bloco `DO $$ ... $$`** (o editor SQL não é transacional): uma chamada `perform public.content_upsert_flashcard('<registro jsonb do seed>'::jsonb);` por cartão, traduções com `content_upsert_flashcard_translation(...)` e, por último, `perform public.content_register_flashcard_batch('<batch_id>','<digest>','<contagens jsonb>'::jsonb);`. `batch_id` e `digest` vêm do dry-run (`apply_flashcards_to_db.py SEED --batch-id ID --report r.json`, sem banco = `contract_only`). Cartões entram como `rascunho`; reenviar o mesmo lote é idempotente.
5. **Aprovação e publicação:** só o dono, pelo painel editorial/RPCs admin da seção 5 (exigem sessão de admin verificado; SQL do conector não passa por elas de propósito).
6. **Conferir no app instalado** (seção 6) e registrar o lote (`content_batches`/`content_register_flashcard_batch`).
Rollback de conteúdo: despublicar (seção 5); nada é apagado.

## 6. Como e quando o app instalado enxerga a mudança (medido em homologação)

Homologação: Postgres+Auth+PostgREST locais descartáveis, app debug no emulador, conta Premium, **sem rebuild nem reinstalação entre as fases**.

| Fase | Ação | Resultado no app instalado |
|---|---|---|
| p1 | Ficha nova em matéria sem teoria (Português) | Aba **Teoria** aparece na matéria; imediatamente após importar a aba ainda não existia (cópia de ≤30 s); ~45 s depois, ao reentrar na matéria, apareceu |
| p2 | Flashcards novos em Português | Hub passou de 10 para 15 cartões novos e a matéria Português apareceu no app instalado (reabrir o hub; confirmado também após novo início); a sessão abre o cartão novo |
| p3 | Trilha nova (Português) | Aba **Trilhas** aparece na matéria após reabrir o app |
| p4 | Tradução EN/ES de ficha existente | Título e corpo em EN ao reabrir a ficha (idioma do aparelho); sem tradução, mostra PT com aviso "ainda não disponível no seu idioma" |
| p5 | Ficha existente sobe para versão 2 | Reabrir a ficha mostra o texto novo em português; a tradução antiga **não é mais servida**: o app mostra o português vigente com o aviso "ainda não disponível no seu idioma" (confirmado no aparelho) até a tradução da nova versão ser publicada |
| p6 | Despublicar ficha, cartão e aposentar trilha | Itens somem da lista ao reabrir a tela; `get_learning_availability` deixa de listar a matéria (trilha de Português some) |
| p7 | Tópico novo (`filosofia`) com 14 questões | Matéria **Philosophy** aparece na grade de Praticar após novo início do app (cache da grade: 10 min na sessão) |

Mecanismo: o app revalida a disponibilidade (`get_learning_availability`, `get_flashcard_node_availability`) ao entrar nas telas, com intervalo mínimo de 30 s; listas de teoria e trilhas são consultadas a cada abertura; a grade de matérias tem cache de 10 min na sessão (`SubjectCatalogRepository._otherTtl`) e é atualizada em novo início. `content_version` e `clearProtectedContent()` só limpam o cache offline quando a versão de conteúdo muda. Features vazias não aparecem: sem fichas/trilhas na matéria a aba não é exibida (confirmado em Português antes da p1 e após a p6).

**Tradução desatualizada (corrigido na 1.6.0):** quando `source_version` da tradução é menor que a versão da ficha, `get_theory_sheet`, `list_theory_sheets` e o "continuar lendo" deixam de servir a tradução e devolvem o português vigente (`requested_locale_served = false`, que o app já traduz no aviso); `translation_stale = true` continua informando o motivo. Ao subir a versão de uma ficha, envie as traduções com o novo `source_version` no mesmo lote (ou por `content_upsert_theory_translation`); até lá, o usuário EN/ES lê o português com o aviso. A correção está na própria migration `20270110000100` (ainda não aplicada em produção), sem mudança no app.

## 7. Critérios reais de conclusão (provados no aparelho)

Uma etapa nunca conclui por abrir a tela: "Marcar teoria como estudada" é recusada até a leitura (`theory_not_read`); prática exige o número de respostas; flashcards exigem cartões estudados por tópico (`study_step_status`); revisão de erros exige zero pendentes. Trilha completa: 5/5 etapas, progresso e histórico de avaliações persistem após encerrar o app.

## 8. Segurança comprovada

Sem Premium: 402 `premium_required` em todas as RPCs de teoria, trilhas e flashcards; com Premium expirado o app mostra a assinatura; dados por usuário isolados por RLS. Diário de flashcards na Web: com IndexedDB indisponível numa sessão e de volta na seguinte, **nenhuma avaliação some** (provado em Chrome real, abaixo). Limites desta homologação: o *grant* offline RSA não existe no stack local (expiração offline só nos testes unitários); iOS não foi executado (ambiente Windows).

### Prova no Chrome real (IndexedDB indisponível com eventos pendentes)
Sonda `tool/device_probe/web_probe_idb_down.dart`, três cargas na mesma origem: (1) IndexedDB ok: 3 avaliações; (2) `indexedDB` removido: o diário cai no armazenamento antigo, as 3 pendentes ficam intactas (só invisíveis) e 2 novas são gravadas; (3) IndexedDB de volta: as **5** aparecem, a gravação consolida no IndexedDB e a chave antiga é removida. Antes da correção, a leitura preferia o IndexedDB e escondia as 2 avaliações do passo 2 (perda silenciosa); agora `MigratingJournalBackend.read` devolve a união por id. Teste unitário equivalente em `flashcard_journal_backend_test.dart`. Se o IndexedDB existir mas falhar ao abrir (ex.: modo privado de alguns navegadores), gravar lança erro visível, sem perda silenciosa.

## 9. Ordem segura de implantação em produção (nada foi aplicado)

1. Backup lógico; `migration-rls-check`; suíte SQL completa em Postgres 17 descartável.
2. Migrations em ordem de nome, à mão (produção não tem `schema_migrations`; nunca `db push`): `20270110000100_learning_theory_tracks` (ainda não aplicada) → `20270111000100_catalog_question_stats` e `20270111000200_practice_navigation_rpcs` (já em produção sob nomes do histórico real; só reaplicar se faltar) → `20270112000300_flashcards_srs`.
   Prefixo duplicado `20261208000100` (`auto_share_study_stats` e `schedule_payments_reconcile`): preexistente na main, objetos independentes entre si e das migrations de aprendizado; **não renumerar**. Só impediria `supabase db push` (versão repetida), que este plano nunca usa. `schedule_payments_reconcile` já está ativa em produção (08/12/2026); `auto_share_study_stats` tem aviso jurídico no cabeçalho (menores de 18, política/termos/lojas) e **não faz parte** desta implantação: não aplicar junto.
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
