# Validade e revisão de questões (Atualidades e demais com `expires_at`)

Migration `20261218000100_question_validity.sql` (rollback em `supabase/rollbacks/`; teste `supabase/tests/local/test_question_validity.sql`). Não apaga nem altera `questions`, progresso, favoritos, erros nem simulados já criados.

## Estados
Gravado em `question_provenance.review_state`: `vigente`, `renovada`, `em_revisao`, `aposentada`. O estado **efetivo** soma a data: `aposentada` > `em_revisao` > `expirada` (`expires_at < hoje`, UTC) > `renovada`/`vigente`. Expiração é calculada na leitura: não há cron. A questão vale até o fim do dia `expires_at`.

Servível = efetivo `vigente` ou `renovada`. Questão sem linha de proveniência (as 2.609 antigas) é sempre servível.

## Onde o filtro é aplicado (central)
View `servable_questions` (`questions` menos as não servíveis). As RPCs de estudo passaram a ler a view: `catalog_children`, `catalog_children_with_difficulty`, `get_catalog_questions`, `get_quick_practice_questions` (as duas sobrecargas), `content_category_subjects` (contagem da UI), `catalog_node_progress` (totais), `create_mock_exam` e `get_mock_exam_availability`.
Seguem lendo `questions` de propósito (histórico legível): `get_mock_exam_items`, `finish_mock_exam`, favoritos, `get_wrong_questions_for_node`/`list_pending_error_topics`, `my_subject_activity`, painéis admin e parceiro. Consequência: uma questão expirada que o aluno errou continua na lista de erros e pode ser revista ali; novos sorteios não a trazem.

## Fluxo de revisão (admin; `require_admin`, auditado em `admin_audit_log`)
1. Listar o que vence: `select admin_list_question_validity(30)` (vencendo em até 30 dias, incluindo já vencidas; `p_days => null` lista todas; filtros `p_state` e `p_subject`; paginação). Retorna `total` e `items` (id, matéria, enunciado, `expires_at`, `days_left`, estados, nota).
2. Decidir por questão, com `admin_review_questions(p_ids uuid[], p_action, p_new_expires, p_note)`:
   - `em_revisao`: retira de circulação enquanto alguém confere;
   - `renovar` (exige `p_new_expires` futura, no máximo 400 dias): conferida e atual, volta a servir com nova validade (`renovada`);
   - `aposentar`: retira em definitivo (reversível: `renovar` reativa);
   - `vigente`: volta a `vigente` sem mudar a data (se a data já passou, continua expirada).
3. Cada questão gera um evento `question.review.<ação>` com antes/depois e a nota. `validation_state` acompanha (`em_revisao`, `desatualizada`, `publicavel`).
4. Ao renovar Atualidades, revisar o conteúdo contra os fatos atuais: renovar sem conferir esvazia o sentido da validade.

Chamadas de exemplo (como admin autenticado): `select admin_review_questions(array['<uuid>']::uuid[], 'renovar', '2027-11-30', 'conferida em 30/11/2026');`

## Atualidades (41 questões, validade 26–28/05/2027)
Na primeira janela, listar com `admin_list_question_validity(45, null, 'atualidades')` por volta de 10/04/2027 para dar tempo de revisão. Se nenhuma for renovada, em 29/05/2027 a matéria some sozinha da UI por falta de questões servíveis (a contagem vem da view).

## Limites conhecidos
- Não há tela de admin no portal ainda: o fluxo é por RPC (SQL/PostgREST autenticado como admin).
- A view roda com os direitos do dono (precisa ler `question_provenance`, fechada a anon/authenticated) e expõe as mesmas colunas de `questions`, que já é pública.
- Questões já dentro de um simulado em andamento continuam nele.
- A sobrecarga `get_quick_practice_questions(integer)` coexiste com a de 3 argumentos e a chamada SQL `f(10)` é ambígua; PostgREST chama por nome e não é afetado.
