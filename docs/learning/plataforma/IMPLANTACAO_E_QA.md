# Teoria e Trilhas: implantação, rollback e roteiro de QA logado

Branch: `feat/learning-platform-infra` (nada aplicado em produção; sem merge na main).

## 1. Ordem de implantação (manual, nunca `db push`)

Produção não tem `schema_migrations`; cada migration é aplicada à mão, em ordem de nome.

| Ordem | Arquivo | Dono | Observação |
|---|---|---|---|
| 1 | `20270110000100_learning_theory_tracks.sql` | teoria/trilhas | idempotente; ainda não aplicada em produção (por isso foi editada) |
| 2 | `20270111000100_catalog_question_stats.sql`, `20270111000200_practice_navigation_rpcs.sql` | performance | já aplicadas em produção; reaplicar só se faltar |
| 3 | `20270112000300_flashcards_srs.sql` | sessão de flashcards | **única** migration de flashcards; depende só de `catalog_nodes`, `content_categories`, `content_access_ok()` e `auth.users`; não depende das tabelas de teoria |

Não existe segunda migration de flashcards nesta frente. Teoria/trilhas não referenciam tabelas de flashcards e vice-versa; a numeração acima é a definitiva.

Ferramental: `supabase/tests/local/run_migrations.py` agora também recria o schema `app_private`. Sem isso a migration de flashcards (`create function` simples) falha ao remontar o banco de teste reutilizado.

Avisos para a sessão de flashcards (observados ao testar o merge das duas branches, que é textualmente limpo; `offline_cache.dart` combina sozinho):
- `test_flashcards_*.sql` não imprimem a linha `PASSARAM` que o `run_all_tests.py` exige; aparecem como FALHOU com 0 assertivas, sem erro de SQL.
- Em `ffdf95c7`, `flashcard_session_cubit.dart:173` não compila (`FlashcardOfflineStore?` possivelmente nulo) e derruba `flutter test` no merge.

Antes de aplicar: backup lógico, `migration-rls-check`, `supabase/tests/local/run_all_tests.py` num Postgres 17 descartável.
Depois de aplicar: `select count(*) from theory_sheets` = 0 (a migration não importa conteúdo); funções `list_theory_sheets`, `next_practice_node` e `content_upsert_theory_translation` existem; `anon` sem EXECUTE nelas.
Conteúdo entra depois, por `apply_to_db.py` (dry-run por padrão, `--apply` só com autorização) e traduções por `apply_to_db.py --translations`.

## 2. Rollback

1. Dados: `supabase/rollbacks/20270110000100_learning_theory_tracks.down.sql` move fichas e trilhas para `learning_archive` (nada é apagado) e remove as funções, incluindo `next_practice_node` e `content_upsert_theory_translation`. Reaplicar a migration restaura tudo (`test_learning_rollback.sql`).
2. App: as telas escondem Teoria/Trilhas quando `get_learning_availability` falha ou vem vazio; o rodízio de prática funciona sem `next_practice_node`. Recuar não exige nova versão do app.
3. Cache do aparelho: fichas ficam em `offline.v1.pub.theory.*` e somem na saída da conta ou perda de acesso.

## 3. O que cada limpeza de cache apaga

- `clearProtectedContent()` (sair, excluir conta, acesso perdido, versão de conteúdo mudou): `questions.*`, `qpages.*` e **`theory.*`** públicos. Não toca nas chaves de usuário (`offline.v1.usr.<uid>.*`: progresso, trilhas, favoritos, rodízio `practice.rr.*`).
- `clearUserData()` (sair): todas as chaves de usuário.
- Progresso não sincronizado: teoria e trilhas gravam **só online** (`touch/mark/record/start` não têm fila local). Não há progresso pendente de teoria que a limpeza possa descartar; falha offline devolve erro e a UI avisa. O diário de flashcards é da outra sessão e sobrevive à saída por desenho.

## 4. Roteiro de QA logado (exige login do dono; uma conta Premium de teste e outra sem Premium)

Pré-requisito: migration aplicada em ambiente de teste, conteúdo importado e uma trilha publicada com etapa de 2+ tópicos.

A. Troca de conta
1. Conta A Premium: abrir 2 fichas e uma trilha (ficam em cache); favoritar uma ficha.
2. Sair. Esperado: Teoria/Trilhas somem até novo login; sem rede, nenhuma ficha abre.
3. Entrar na conta B: nenhum favorito, progresso ou "continuar" da conta A.
4. Voltar à conta A: favoritos e progresso vêm do servidor.

B. Perda de Premium
1. Conta A com fichas em cache, online.
2. Remover o Premium no servidor e abrir uma ficha.
3. Esperado: paywall; a ficha em cache não abre nem em modo avião.

C. Etapa com vários tópicos
1. Praticar 3 vezes seguidas: online, os tópicos alternam pelo menor % respondido.
2. Modo avião, 3 toques em "Praticar": o rodízio local passa por todos os tópicos.
3. Voltar online: o servidor retoma a escolha.

D. Idiomas e temas
1. pt/en/es × claro/escuro: aviso de ficha indisponível no idioma (en/es com só pt), fórmulas em linha e em bloco, tabela, citação, link https.
2. Fonte do sistema em 150%: sem corte; leitor de tela lê o estado das etapas.

E. Limpeza sem perder progresso
1. Concluir uma etapa online, sair, entrar de novo: a etapa continua concluída.

## 5. Já validado sem login

- Goldens temporários (descartados) do leitor e do detalhe de trilha em pt/en/es × claro/escuro, 390 px: Markdown, tabela, citação, aviso de tradução e estados da trilha corretos. Fórmulas apareceram como blocos só por falta da fonte KaTeX no teste.
- `flutter test`: contraste WCAG nos dois temas, semântica por etapa, movimento reduzido, larguras 360/800/1200, fonte 1,5×, rodízio offline.
- SQL: 23 grupos (inclui `test_learning_importer_infra.sql`) e `test_apply_to_db.py` no Docker (idempotência, rollback, traduções).
- Não executado: emulador com o app real (exige login) e iOS.
