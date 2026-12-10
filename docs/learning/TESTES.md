# Testes e validação — Teoria e Trilhas (10/12/2026)

| Camada | Resultado |
|---|---|
| `flutter test` completo | 1492 testes, todos passando (inclui `answer_progress_flow_test` estabilizado) |
| `flutter test test/features/learning` | 95 testes (repositório, cubits, UI de Teoria e Trilhas, Home "continuar", contrato RPC) |
| Contrato Flutter×Supabase | 10 RPCs comparadas com `pg_proc` por script; 33 respostas reais de PostgREST 12.2.3 em `test/fixtures/learning/rpc/`; 29 testes em `rpc_contract_test.dart`; 1 divergência (`record_track_step_progress` sem `p_locale`/`p_category`) corrigida |
| Banco (Docker Postgres 17) | 22 suítes locais, 732 asserções; `test_learning_theory_tracks.sql` 158, `test_learning_rollback.sql` 15 |
| Volume | 998 nós/82 matérias, 16.600 questões, 5.000 usuários, ~1 M respostas: RPCs 1–17 ms (ver PERFORMANCE.md) |
| Segurança | matriz de 20 itens (SEGURANCA.md); 1 falha de policy corrigida |
| Rollback | down arquiva em `learning_archive` (sem perda); reaplicar restaura; destroy separado com confirmação |
| Visual | 18 capturas reais (CAPTURAS.md); 2 defeitos corrigidos |
| `flutter analyze` | sem erros nos arquivos da feature; 1 aviso pré-existente (`homeCounts` não usado em `answer_progress_flow_test.dart`, já no commit original) |

## Teste instável `answer_progress_flow_test`
Causa: `MultipleChoiceCubit._withShuffledOptions` embaralha alternativas a cada carga (intencional, desde ago/2026); o teste tocava a *primeira* alternativa exibida, tornando acerto/erro aleatório (≈15% de chance de dar os 2 erros esperados). Correção: tocar a alternativa de texto "A". Asserções intactas. 20/20 execuções.

## Não validado
Supabase de produção (privilégios padrão, versão do PostgREST, gate comercial real); aparelhos Android/iOS reais; leitor de tela; traduções reais de fichas (inexistentes); contagem de prática com as questões reais (usadas sintéticas; 20 mil servíveis medidas em PERFORMANCE.md §20k).

## Achados abertos no banco (decisão do dono)
1. ~~Erros `P0060` = HTTP 500~~ **resolvido no banco**: PT409/PT422 (+PT402), conferido em PostgREST 12.2.3 (tabela em CONTRATOS.md). Pendente no app: mapear PT409/PT422 (hoje caem em `ServerFailure`) e regravar as fixtures `record_track_step_progress__locked/__practice_nao_atingida` e o teste `P0060 com HTTP 500`.
2. ~~"Trilha concluída" divergente~~ **resolvido no banco**: `completed`/`completed_steps`/`step_count`/`pending_new_steps` vêm do servidor (`app_private.track_completion`); o app deve usar esses campos e não derivar.
3. As RPCs de leitura dependem do `grant select` padrão do Supabase em `user_question_progress` (não conferido no remoto).
