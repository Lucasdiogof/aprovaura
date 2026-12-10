# Testes e validação — Teoria e Trilhas (10/12/2026)

| Camada | Resultado |
|---|---|
| `flutter test` completo | 1492 testes, todos passando (inclui `answer_progress_flow_test` estabilizado) |
| `flutter test test/features/learning` | 95 testes (repositório, cubits, UI de Teoria e Trilhas, Home "continuar", contrato RPC) |
| Contrato Flutter×Supabase | 39 fixtures em `test/fixtures/learning/rpc/`, **todas** recapturadas em 10/12 do PostgREST **14.18** real (versão do remoto), inclusive as antes escritas à mão; 2 divergências do escrito à mão corrigidas no teste (CONTRATOS.md, "Recaptura"); `flutter test test/features/learning`: 152 testes passando (inclui `rpc_contract_test.dart`). Mesmo banco em 12.2.3 × 14.18: 10 casos de erro idênticos |
| Banco (Docker Postgres 17) | `run_all_tests.py` em 10/12: 22 suítes, 707 asserções, todas passando; `test_learning_theory_tracks.sql` 174 (+16: D3 por serviço e admin, `admin_set_learning_track_status`, reimportação idêntica sem regravar linhas/`updated_at`, alteração real), `test_learning_rollback.sql` 15 (down também remove as 2 funções novas). Migration reaplicada 2x sobre banco com dados: sem erro |
| Importador | `test_apply_to_db.py` passando: dry-run não grava; `--apply` com referência ausente → exit 3 sem gravar; `--allow-missing-refs` grava; reimportação idêntica não muda `xmin`/`updated_at`/`content_version` de nenhuma linha; trilha publicada completa (D3) e progresso preservados. Relatório: `DEPENDENCIAS_TRILHAS.md` (gerado) |
| Volume | 998 nós/82 matérias, 16.600 questões, 5.000 usuários, ~1 M respostas: RPCs 1–17 ms (ver PERFORMANCE.md) |
| Segurança | matriz de 20 itens (SEGURANCA.md); 1 falha de policy corrigida |
| Rollback | down arquiva em `learning_archive` (sem perda); reaplicar restaura; destroy separado com confirmação |
| Visual | 41 capturas reais (CAPTURAS.md): 18 em 10/12 + 23 em 11/12; 2 + 4 defeitos corrigidos |
| `flutter analyze` | sem erros nos arquivos da feature; 1 aviso pré-existente (`homeCounts` não usado em `answer_progress_flow_test.dart`, já no commit original) |

## Disponibilidade compartilhada e abas sem salto (11/12)

`LearningAvailabilityStore` (em `learning_availability_cubit.dart`): uma
consulta `get_learning_availability` por conta+objetivo, compartilhada por
matéria, botão de teoria do tópico e Home; chamadas simultâneas viram uma;
voltar à tela revalida no máximo 1x a cada 30 s; escopo
`availabilityScope()` = `uid|categoria` (troca de conta, sair ou trocar de
objetivo nunca reaproveitam a resposta). Primeiro frame usa
`cachedAvailability()` (cópia do `OfflineCache`, síncrona); sem cópia, a barra
de abas vira esqueleto da mesma altura e o conteúdo só aparece já na posição
final; resposta lenta (> 2 s) vira "só Questões" para não segurar a tela.

| Teste | Arquivo | Prova |
|---|---|---|
| cópia salva: abas no 1º frame e nada se move | `test/features/catalog/.../catalog_list_page_test.dart` | `getTopLeft` do conteúdo e `getRect` da barra iguais antes/depois da revalidação |
| sem cópia → com abas | idem | esqueleto com o mesmo `Rect` da barra real; conteúdo nasce na posição final |
| sem cópia → só Questões / falha | idem | conteúdo ausente durante a espera e, depois, na mesma posição do cenário de referência |
| fonte 2.0: esqueleto, 3 e 2 abas na mesma altura | idem | alturas iguais; `maxLines: 1` |
| uma consulta compartilhada (matéria + tópico 3x + Home) | idem | `verify(availability()).called(1)`; após 30 s, +1 |
| outra conta não herda | idem | escopo novo → nova consulta, abas da conta nova |
| store: simultâneas, throttle, escopos, limite de 2 s | `test/features/learning/presentation/cubit/learning_cubits_test.dart` | contagem de chamadas ao repositório fake |
| Home fonte 2.0 | `learning_home_section_test.dart` | título com 4 linhas |

## Teste instável `answer_progress_flow_test`
Causa: `MultipleChoiceCubit._withShuffledOptions` embaralha alternativas a cada carga (intencional, desde ago/2026); o teste tocava a *primeira* alternativa exibida, tornando acerto/erro aleatório (≈15% de chance de dar os 2 erros esperados). Correção: tocar a alternativa de texto "A". Asserções intactas. 20/20 execuções.

## Não validado
Supabase de produção (privilégios padrão, gate comercial real; versão do PostgREST conferida = 14.18, REMOTO_CONFERENCIA.md); aparelhos Android/iOS reais; leitor de tela; traduções reais de fichas (inexistentes); contagem de prática com as questões reais (usadas sintéticas; 20 mil servíveis medidas em PERFORMANCE.md §20k).

## Achados abertos no banco (decisão do dono)
1. ~~Erros `P0060` = HTTP 500~~ **resolvido**: PT409/PT422 (+PT402), conferido em PostgREST 14.18 e 12.2.3 (tabela em CONTRATOS.md); fixtures de erro regravadas do servidor real.
2. ~~"Trilha concluída" divergente~~ **resolvido no banco**: `completed`/`completed_steps`/`step_count`/`pending_new_steps` vêm do servidor (`app_private.track_completion`); o app deve usar esses campos e não derivar.
3. As RPCs de leitura dependem do `grant select` padrão do Supabase em `user_question_progress` (não conferido no remoto).
