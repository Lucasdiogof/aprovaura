# Conciliacao da revisao por agentes e quarentena (01/12/2026)

Producao `cesuqfgrtcitatxvokez`. Backup antes de escrever: `C:\dev\aura-backups\20261201_conciliacao\` (MANIFESTO.json com sha256; tabelas questions, question_provenance, question_categories, question_quality_flags, question_category_classification, content_review_registry, content_batches, content_question_staging, catalog_nodes + definicao da view). Progresso e favoritos: md5 das chaves identico antes/depois. Nenhum gabarito, texto, alternativa ou id alterado por esta rodada (conferido: 0 questoes mudaram fora de `explanation`; as alteracoes de `explanation` sao do lote `explicacoes_20261201`, de outro subagente).

## 1a. Letras dos pareceres x letras finais (embaralhamento)
- Os pareceres R1/R2/R3 citam letras da ordem REVISADA (antes de `embaralhar.aplicar`); o texto publicado esta embaralhado. Pareceres originais preservados.
- Gerada a correspondencia por questao (`tool/content/revisao_agentes/mapa_alternativas.py`, `state/revisao_agentes/mapa_alternativas.jsonl`): letra no parecer -> letra final + gabarito no parecer -> gabarito final; 1.242 itens (asserts: o embaralhamento recomputado reproduz exatamente alternativas e gabarito publicados). Em 107 itens o R1 alterou o texto das alternativas: a amostra mostra tambem a ordem ORIGINAL que o R1 viu.
- `docs/content/AMOSTRA_REVISAO_AGENTES.md` regenerada (`amostra.py`): cada item ganhou a tabela de correspondencia e a frase "gabarito no parecer X -> gabarito final Y"; o cabecalho do R2 passou a dizer "letra na ordem do parecer".
- Banco: coluna nova `content_review_registry.mapa_alternativas jsonb` (migration `20261224000200`, rollback em `supabase/rollbacks/`), preenchida para 1.242 registros (`mapa_alternativas.py sql`). Os pareceres em `revisores` nao foram tocados.

## 1b. Questoes muito semelhantes
Detalhe e tabelas: `CONCILIACAO_PARES_2026-12-01.md`. Producao: 10.715 pares unicos (MinHash >= 0,6 e TF-IDF >= 0,80). 9.855 sao variacoes de parametros/contexto (manter; inclui lote-0014-v10-090 x v10-094), 859 similaridade lexical sem equivalencia (manter), 1 reformulacao. Entre lotes/nos diferentes: 18 pares; entre materias diferentes: 4 (variantes ingles/espanhol da mesma tirinha, manter).
**8 aposentadorias claras aplicadas** (`question_provenance.review_state = 'aposentada'`, reversivel): 5 pares de trilheiros e 2 de navios (mesmos catetos/angulo com os dois comprimentos trocados, mesmas alternativas) e 1 par de ingles (tirinha, enunciado identico salvo um parentese). Nenhuma tinha progresso/favorito. Servidas: 10.501 -> 10.489 (antes da quarentena). Reverter: `update question_provenance set review_state='vigente', review_note=null where review_note like 'conciliacao 01/12/2026%'`. Pool local nao promovido: 47 pares dup/reformulados com questoes ja promovidas (nao promover; nao afetam producao).

## 1c. Lote 0022 / Etica Empresarial
O relatorio `LOTE_0022_TOPICOS_VAZIOS_2026-11-30.md` ("nada promovido") descreve o staging de 30/11, anterior a revisao por agentes. Verificado no banco e no registro: dos 56 itens da fila C, **55 estao em `questions`** (46 aprovadas + 9 corrigidas_aprovadas, todas vinculadas em `content_review_registry`) e 1 nao (etica_empresarial-prod-010, `revisao_humana`: R1 inconsistente no gabarito/ambiguidade; sem questao, sem vinculo). Etica Empresarial: 7 promovidas (001, 002, 004, 009, 017, 019, 026), 1 retida (010). A amostra estava correta; o relatorio estava desatualizado: corrigido com uma nota no inicio. Os 22 rejeitados e os demais do lote seguem fora de producao.

## 1d. A questao fora da promocao
`L2-humanas_ex-033` (geografia, Danubio): topico `geografia.Rios` ambiguo, ha 6 nos "Rios" (America do Norte/Sul, Europa, Africa, Asia, Goias). Resolvido por conteudo: no "Rios" filho de "Europa" (`f61b0f28-...`, folha sem questoes), sem criar no novo. Promovida no lote `acervo-20261201-r006` (`conciliacao/promover_residual.py`; embaralhada como as demais; categorias enem+vestibular; registro vinculado). `questions` 10.500 -> **10.501**; promovidas pela revisao por agentes = **1.242** (858 + 384). Atencao: `promocao.json` e o relatorio (`relatorio.py`) continuam em 1.241; o lote r006 nao entra no `reverter` de `revisao_agentes_promocao.py` (remover manualmente com `content_unpromote_batch('acervo-20261201-r006')`).

## 2. Quarentena
- Migration `20261224000100_quarentena_servable_questions.sql`: `servable_questions` passa a excluir questoes com `question_quality_flags.estado = 'quarentena'` (alem de validade/revisao). Rollback: `supabase/rollbacks/20261224000100_quarentena_servable_questions.down.sql`. Indice parcial em flags de quarentena. Sair da quarentena = mudar o estado da flag (a questao volta sozinha).
- Teste em Docker proprio (`pg_conciliacao`, postgres 17, `PGTEST_CONTAINER=pg_conciliacao python supabase/tests/local/run_migrations.py` aplica todas as migrations sem erro) e `supabase/tests/local/test_quarentena.sql` (get_catalog_questions, content_category_subjects, catalog_node_progress, get_quick_practice_questions, get_mock_exam_availability, historico preservado, anon le a view, volta ao sair da quarentena): passou. Rollback e reaplicacao testados.
- Producao (apos backup): aplicada. As flags em quarentena eram 5 linhas em **4 questoes** (D28736AB tem duas flags: dependente_de_texto e enunciado_truncado; as outras tres sao as demais "No mesmo texto" de Espanhol): as 4 sairam de sorteios/listagens (conferido por `get_catalog_questions`: 0 aparecem; nos com 7 questoes passam a mostrar 4, o de 10 mostra 9). Historico/favoritos/erros leem `questions` e ficam legiveis.
- Quarentena adicional por esta rodada (3 questoes, flags com detector `manual`): 8d2d15ab e faa30945 (duas alternativas corretas, ver 4) e 86b9e901 (hu06-046, trecho truncado). Total em quarentena: 7 questoes; servidas **10.486** de 10.501.
- Flag aberta (nao quarentena) a6931bc5: "No mesmo texto sobre exercicio e saude..." sem o texto (o texto esta na irma e4c6c759); a conjuncao "aunque" pode ser respondida isoladamente, mantida em circulacao para revisao.

## 3. Sete classificacoes pendentes (metodo `revisao_agente`, `review_state = 'revisado'`)
| Questao | Categorias aplicadas | Motivo |
|---|---|---|
| Coliseu | enem, vestibular | patrimonio historico-cultural mundial |
| Sagrada Familia | enem, vestibular | arte/patrimonio mundial |
| Torre Eiffel | enem, vestibular | localizacao/patrimonio |
| Big Ben | enem, vestibular | cultura geral geografica |
| Torre de Pisa | enem, vestibular | localizacao e geologia (solo instavel) |
| Caldas Novas | vestibular, concurso | turismo/aguas termais de Goias; as irmas do no Municipios ja estao em concurso; fora do ENEM |
| Rio das Almas (povoamento) | vestibular | historia regional obscura (confianca baixa); a irma do no ja era vestibular; concurso nao se justifica |
Pendentes 7 -> 0; questoes sem categoria 7 -> 0. Aviso: classificacao por IA, nao humana.

## 4. Conferencia por codigo do gabarito (matematica, estatistica, fisica, quimica, raciocinio logico, financas, contabilidade, economia, logica de programacao)
Escopo lido: 3.559 questoes de 12 materias. Scripts: `tool/content/conciliacao/confere_exatas.py` + `solvers2.py` (74 familias; o enunciado e lido por regex e a conta refeita com math/fractions SEM ver gabarito nem explicacao; compara com a alternativa marcada considerando as casas decimais exibidas).
- **Cobertas por solver: 1.505 questoes (42%); divergencias reais: 0.** Por materia (cobertas): estatistica 434/482, matematica 406/891, logica_programacao 166/239, contabilidade_geral 129/160, matematica_financeira 90/223, fisica 74/559, educacao_financeira 63/129, economia 57/156, raciocinio_logico 38/104, quimica 33/479, contabilidade_publica 15/27, contabilidade_custos 0/110. Teste de sensibilidade: trocando o gabarito de cada questao coberta por outra alternativa, o conferidor acusou 1.503 de 1.505 (os 2 restantes coincidem numericamente).
- A primeira rodada de solvers acusou 8 "divergencias" na familia divida/cartao: eram erro do meu solver (perguntava os juros, a conta devolvia o total); corrigido, nenhuma real.
- **Duas alternativas corretas (confirmado por `Fraction`)**: `8d2d15ab` (2/3 x 3/4 = 1/2; alternativas '1/2' e '2/4') e `faa30945` (3/4 - 1/4 = 1/2; '1/2' e '2/4'), ex06-034 e ex08-022 do subagente de explicacoes. Tratadas com flag `ambiguidade_possivel` (alta) + quarentena; correcao sugerida na flag (trocar 2/4 por distrator errado), NAO aplicada: exige confirmacao independente. Gabarito intacto.
- Nenhum `gabarito_suspeito` novo: o codigo nao encontrou gabarito errado nas questoes cobertas.
- Camadas genericas: A1 (alternativas numericamente iguais) isolou so essas duas apos filtro; A2 ("O valor correto e X" da explicacao x alternativa marcada): 0 divergencias em 2.096 explicacoes com a frase; A3 (aritmetica da explicacao) produziu ruido de parsing (expressoes encadeadas truncadas) e foi descartada como evidencia.
- Nao cobertas (58%): conceituais/qualitativas (maioria de fisica e quimica, contabilidade_custos de variacoes/padroes, raciocinio logico verbal), pseudocodigos nao parseaveis e familias pequenas sem solver. Risco residual: ai podem existir gabaritos errados nao detectados; proxima etapa: solvers para custos-padrao (variacoes de MOD/MP), FD/fecho (banco_dados fora do escopo) e familias de fisica (cinematica/dinamica).

## Outros achados do subagente de explicacoes
hu12-020 (`dce38aa1`, Oceano Austral): gabarito National Geographic coerente com o fato (a NatGeo adotou o 5o oceano em 2021; ONU/UNESCO/NASA nao); mantida, flag de explicacao superficial aberta. hu14-040 (`0bbb6a13`) e hu12-001 (`ceb61090`, Rio das Almas): conteudo coerente; flags de explicacao superficial abertas (baixa). 

## Riscos
- Revisao por IA em tudo; classificacao e mapa de alternativas sao deterministicos, o resto (categorias dos 7, escolha das aposentadas) e julgamento de agente.
- Quarentena e aposentadoria ocultam questoes de novos sorteios: contagens da UI caem de 10.500 para 10.486 servidas.
- `supabase_migrations.schema_migrations` nao foi atualizada (padrao das migrations anteriores aplicadas direto); registrar ao usar `supabase db push` em ambiente novo.
- Commit local apenas; sem push.
