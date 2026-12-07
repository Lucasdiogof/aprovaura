# Questões com 4 ou 5 alternativas

Suportado: 4 (A-D) ou 5 (A-E) alternativas. Rejeitado pelo banco: certo/errado, 2, 3 e 6+ alternativas.

## Banco (migration `20270107000100_five_options_support`, aplicada em produção; rollback em `supabase/rollbacks/`)
- `content_question_staging`: `cardinality(options) in (4,5)` e `0 <= correct_index < cardinality(options)`.
- `questions`: mesmas duas validações (antes não havia nenhuma). As 13.870 questões existentes (todas com 4 alternativas e gabarito válido) ficaram intactas (hash do acervo e das 27.560 traduções idêntico antes/depois).
- `question_translations`: trigger exige o mesmo número de alternativas da original (as RPCs já caíam no PT quando divergia).
- `content_promote_batch`, RPCs de catálogo/prática/simulado/favoritos/erros/histórico e `generate_series(0, cardinality-1)` do simulado já eram dinâmicos: sem mudança.

## Clientes antigos
Nenhum app publicado até hoje mostra a 5ª alternativa com segurança comprovada, então a questão de 5 alternativas só é servida a quem envia o cabeçalho `x-aura-options-max: 5` (este build em diante, `lib/main.dart`). Sem o cabeçalho (apps antigos, cabeçalho inválido ou < 5) a questão entra em `app_private.hidden_question_ids()`, o mesmo ponto central da quarentena/revisão que alimenta as policies de `questions`, `question_translations`, `question_categories` e a view `servable_questions`: some de prática, simulado, contadores, favoritos, erros e histórico de forma consistente. `service_role`/postgres (importação, tradução, admin) não são afetados. Histórico do aluno nunca é apagado.

**Antes de importar a primeira questão de 5 alternativas**: publicar uma versão do app/web com este build (senão ninguém a vê; nada quebra).

## App
`MultipleChoiceView`, `MultipleChoiceCubit` (embaralha índices e recalcula o gabarito), simulado e revisão já iteravam por `options.length` (letras A-F/H). Sem componente específico para a E. Testes: cubit (embaralhamento A/D/E, correção da E) e widget (5 alternativas longas em 360px).

## Importação
`tool/content/pipeline/autocheck.py` e `inventory.py` aceitam 4 ou 5; `integracao/importar.py` envia para staging e o banco valida. Geradores e pacotes externos (`pacote_*`) continuam produzindo 4.

## Testes
`supabase/tests/local/test_five_options.sql` (31 asserções: 4/5, gabaritos A/D/E, índice inválido, rejeição 2/3/6, tradução divergente, cliente antigo x novo, simulado misto, service_role). Falhas preexistentes e não relacionadas em `test_essay_ai_minors_reports`, `test_legacy_gate`, `test_study_sharing` (idênticas sem esta migration).
