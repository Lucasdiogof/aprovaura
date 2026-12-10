# Importação de fichas e trilhas (ensaio em Postgres descartável)

Ensaio feito em 10/12 com a migration atual `20270110000100_learning_theory_tracks.sql` (PT409/PT422, `track_completion`, `get_learning_availability`),
container exclusivo `pgtest_import3` (postgres:17-alpine, porta 54413, removido ao fim), 998 `catalog_nodes` do cache. Nada remoto foi tocado.

## Comandos

```
cd supabase/tests/local
docker run -d --name pgtest_import3 -e POSTGRES_PASSWORD=pg -p 54413:5432 postgres:17-alpine
PGTEST_CONTAINER=pgtest_import3 python run_migrations.py          # esqueleto + todas as migrations (93 OK)
# catalog_nodes: INSERT dos 998 nos de tool/content/learning/out/catalog_nodes_cache.json (o mesmo que perf_learning_seed.py --seed usa)
cd ../../../tool/content/learning
export LEARN_DB_URL=postgresql://postgres:pg@127.0.0.1:54413/postgres   # so local; a URL nunca e impressa (use 127.0.0.1: 'localhost' tenta ::1 primeiro e trava ~2 min por conexao no Windows quando a porta do Docker so escuta em IPv4)
python import_theory.py --input out/theory_seed_final.json        # validacao do seed, sem banco
python apply_to_db.py                                              # dry-run contra o banco (executa tudo e faz ROLLBACK)
python apply_to_db.py --apply                                      # COMMIT; FALHA (exit 3, nada gravado) se alguma etapa cita ficha ausente
python apply_to_db.py --apply --allow-missing-refs                 # grava mesmo assim; as ausentes ficam listadas na saida
python apply_to_db.py --report                                     # gera docs/learning/DEPENDENCIAS_TRILHAS.md + out/dependencias_trilhas.json (com LEARN_DB_URL: estado do banco, so leitura)
LEARN_DB_URL=... python test_apply_to_db.py                        # teste automatizado (banco recem-montado)
docker rm -f pgtest_import3
```

Entradas: `out/theory_seed_final.json` (fichas) e `trails/out/tracks_seed.json` (trilhas); `--sheets X.json` / `--tracks Y.json` substituem.

## Resultados

| Verificação | Resultado |
|---|---|
| `import_theory.py` no seed final | 70 fichas, 36 matérias, 122 min de leitura, 0 erros |
| Dry-run no banco | 70 fichas novas, 14 trilhas novas, 187 etapas; rollback (nada gravado) |
| `--apply` | 70 fichas, 14 trilhas, 187 etapas, 35 vínculos etapa-ficha, 409 etapa-nó, 374 traduções de etapa, 28 de trilha, 49 categorias |
| Estado após importar | 0 fichas publicadas, todas `revisada_ia`, `requires_human_review=false`, `content_version=1`; 14 trilhas `rascunho`, 0 publicadas; nenhuma `aprovada` |
| Reaplicar 2x | contagens e hashes (ids de ficha, conteúdo, etapas, vínculos, nós) idênticos; sem duplicatas |

Idempotência (corrigido em 10/12): reimportação idêntica **não grava nenhuma linha** (`on conflict ... do update ... where (...) is distinct from (...)` em ficha, tradução de ficha,
trilha, tradução de trilha, etapa e tradução de etapa; vínculos etapa-ficha e categorias por diferença). `updated_at`, `content_version` e `xmin` ficam iguais
(provado em `test_learning_theory_tracks.sql` e em `test_apply_to_db.py`, que compara `xmin`/`updated_at` de todas as linhas antes e depois). Alteração real grava e avança
`updated_at`; `content_version` só sobe quando o `body_md` muda (inclusive ao reverter o texto: 1 -> 2 -> 3). Não afeta ids nem progresso.

## Preservação de progresso (usuário de teste)

Usuário com ficha lida, favorito, matrícula, etapa com teoria concluída e outra etapa concluída, em trilha e fichas publicadas pelo "admin":
- Reimportar o mesmo seed: progresso (leitura, favoritos, matrícula, etapas) e `get_learning_track` idênticos; publicação e status mantidos.
- Reimportar com uma ficha alterada e outra removida do seed: a alterada sobe `content_version` (1 -> 2) e mantém o progresso do aluno
  (a linha de progresso continua com `content_version=1`; o app/RPC não a invalida); a removida **permanece no banco, publicada, ligada à etapa e com progresso**.
- `review_state`, `requires_human_review`, `published` e `status` da trilha só são enviados em registro novo: `aprovada`/publicada definida pelo admin sobrevive à reimportação (verificado).

## Fichas removidas do seed

O importador **nunca apaga nem despublica**. Fichas/trilhas fora do seed são apenas listadas ao fim da execução ("fora do seed ..."); para tirar do ar
use o admin (`admin_set_theory_review(ids, 'rascunho')` despublica; trilha: `admin_set_learning_track_status(id, 'aposentada')`). Apagar só sem progresso/favoritos
(as FKs de progresso são `on delete cascade`, então um `delete` manual apagaria o progresso dos alunos).

## Trilha que cita ficha fora do seed final

O seed de trilhas cita 107 fichas distintas: 34 estão no seed final (35 vínculos), 73 só no seed completo (`out/theory_seed.json`, 260 fichas) e 0 em lugar nenhum.
- **Não é mais silencioso (10/12):** o importador confere cada referência etapa→ficha antes de gravar e lista uma a uma as ausentes (`trilha X etapa N: source_id (retida|inexistente)`).
  `--apply` com ausentes falha (exit 3, rollback, nada gravado); só grava com `--allow-missing-refs`. Hoje o seed tem 111 referências, **76 ausentes** (todas `retida`: fichas do
  inventário fora do seed final), então o ensaio usa `--allow-missing-refs`. Relatório trilha→etapa→ficha com estado (`publicada`, `aprovada`, `revisada_ia`, `rascunho`,
  `revisao_humana_pendente`, `retida`, `inexistente`) e conformidade D3: `docs/learning/DEPENDENCIAS_TRILHAS.md` + `tool/content/learning/out/dependencias_trilhas.json`
  (`apply_to_db.py --report`). Pelo seed: 1 de 14 trilhas passaria na D3 (`direito-administrativo-fundamentos`, que não tem etapa `mixed`); nenhuma etapa `mixed` tem ficha aprovada.
- A RPC continua sem criar vínculo para slug inexistente (o banco não falha por isso), mas a trilha não pode ser publicada enquanto alguma etapa `mixed` ficar sem ficha aprovada publicada (D3, PT409 `track_incomplete`, CONTRATOS.md).
- Resultado coerente: a etapa fica sem teoria (`sheet_slugs=[]`, `sheets_total=0`) e a teoria é dispensada e só a prática conta; `get_learning_track` não quebra, o progresso do usuário
  na etapa é preservado (testado com `INEXISTENTE-999`). Cada reimportação refaz os vínculos da etapa, então importar a ficha depois a liga sozinha.
- Correção feita: ficha que já está no banco mas saiu do seed final (e do seed completo) não perde mais o vínculo; o importador resolve `source_id -> slug` também pelo banco.
- Etapa sem fichas publicadas (ou sem ficha vinculada): `record_track_step_progress('theory_done')` passa sem leitura (exige ler só as publicadas); decidir se as 73 fichas pendentes entram antes de publicar as trilhas.

## Riscos

- Rodar no banco real só com aprovação do dono; fazer dry-run antes (`LEARN_DB_URL` de produção nunca neste ensaio).
- Alterar `body_md` de ficha publicada sobe a versão e muda o texto na hora, sem nova revisão.
- Remoção de posição de etapa no seed apaga a etapa e seu progresso (marco de matrícula já gravado é preservado); reordenar posições troca o significado dos ids.
