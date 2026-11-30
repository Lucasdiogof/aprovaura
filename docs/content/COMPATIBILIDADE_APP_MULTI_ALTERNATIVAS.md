# Compatibilidade do app, backend e pipeline com questões multi-formato

Mapeamento LOCAL (somente leitura do código; nada foi alterado, aplicado, publicado ou testado em QA/produção). Data: 30/11/2026.
Cobre: 2, 3, 4 e 5 alternativas; certo/errado; alternativas com imagem; texto-base compartilhado; fórmulas (MathML/LaTeX); gráficos/tabelas/imagens; créditos por componente; ano/aplicação/caderno/número original; competência/habilidade; ordem original fixa (sem embaralhar); explicação autoral separada; IDs estáveis de alternativas; estados de liberação (`tool/content/liberacao/liberacao.py`).
Contrato de entrada analisado como dado não confiável: `tool/content/externo/pacote_enem/aprovaura-enem-preparacao/schemas/IMPORTACAO_ENEM.schema.json` (lido; nenhum script do pacote foi executado).

## 0. Resumo executivo

1. O modelo atual é **texto puro + `options text[]` + `correct_index int`** em todas as camadas (tabelas, RPCs, entidade Dart, UI, cache offline, pipeline). Não existe ID de alternativa, nem imagem, nem texto-base, nem créditos, nem tipo de questão.
2. O app **já aceita N alternativas na renderização** (loops em `options.length`, letras até F/H) mas **sempre embaralha no cliente** (`multiple_choice_cubit.dart:89`) e o simulado **sempre embaralha no servidor** (`mock_exams.sql:337-348`). Ambos violam "ordem original preservada" para itens oficiais.
3. O Flutter **não tem nenhuma dependência** para imagem de rede, SVG, LaTeX/MathML ou HTML (`pubspec.yaml`: só `supabase_flutter` e `shared_preferences` relevantes). Qualquer conteúdo rico exige dependências novas e decisão de licença/tamanho.
4. O pipeline é **rígido em 4** (`qc.py:102-105`, `SCHEMA.md`, `traduzir.py`, `controles.py`, `autocheck.py`, `gabaritos.py`, `vies_alternativas.py`, staging SQL `cardinality(options)=4`) e **proíbe** enunciados com figura/gráfico (`qc.py:25`). `embaralhar.py` já trata 3–5 e não embaralha 2.
5. **Risco crítico de segurança de conteúdo:** `questions` tem RLS `using (true)` (`questions_schema.sql:17-19`): tudo que entra em `questions` fica público. Itens externos/oficiais só podem entrar após `publicavel` (liberacao.py) — o desenho abaixo adiciona a trava no banco, não só no Python.
6. Estratégia: **aditiva e retrocompatível**. `questions.options/correct_index` continuam sendo a "projeção em texto" (legado intacto, IDs de questão intactos); tabelas novas opcionais carregam o conteúdo rico. RPCs v2 novas; as v1 passam a devolver **apenas** questões simples (para apps já instalados).

Estimativa total: **~28–40 dias úteis de uma pessoa** (detalhe na seção 9), dos quais ~8 dias são decisões/licenças de dependências e QA visual.

---

## 1. Inventário de pontos de acoplamento (arquivo:linha)

Convenção: **[4]** = assume 4 alternativas; **[A-D]** = letras fixas; **[ORD]** = ordem/embaralhamento; **[TXT]** = só texto; **[IDX]** = identifica alternativa por índice, não por ID.

### 1.1 Banco (supabase/)

| Local | Acoplamento |
|---|---|
| `supabase/questions_schema.sql:4-5` | `options text[] not null`, `correct_index int not null` — [IDX][TXT]; sem limite de tamanho (aceita 2–5 hoje). |
| `questions_schema.sql:17-19` | policy `using (true)`: leitura pública de TUDO em `questions`. Sem coluna de visibilidade/estado. |
| `supabase/migrations/20261209000100_content_classification.sql:81-82` | staging: `cardinality(options) = 4` e `correct_index between 0 and 3` — [4]. |
| mesma migration `:149` | `content_promote_batch` insere só `(id, catalog_node_id, prompt, options, correct_index, explanation, difficulty, order_index)`; id = `md5('aura-content:'||lote||':'||source_key)::uuid` (determinístico — manter). Sem checagem de liberação. |
| mesma migration, `question_provenance` (≈`:55-75`) | `exam_year/institution/banca` só com `origin='oficial_autorizada'`; falta caderno, aplicação, número original, competência, habilidade, créditos por componente. `validation_state` ≠ estados de `liberacao.py`. |
| mesma migration, `content_unpromote_batch` | confere vínculos de usuário em 4 tabelas (progress, favorites, mock_exam_items, reports) — nova tabela com FK à questão deve entrar nessa lista. |
| `supabase/mock_exams.sql:99-101` | `option_order integer[]`: permutação dos índices ORIGINAIS de `questions.options` — [IDX][ORD]. |
| `mock_exams.sql:337-348` | sorteio `order by random()` das alternativas para toda questão — [ORD]; e sorteio independente de questões (`:339-355`) quebra grupos de texto-base. |
| `mock_exams.sql:469-471, 484-490` | `get_mock_exam_items` devolve `options text[]`, `selected_index`, `correct_index` já remapeados por `array_position(option_order, …)` — [IDX]. |
| `mock_exams.sql:515-556` | `answer_mock_exam_item(p_selected_index)`: converte posição mostrada → índice original via `option_order`, valida `< cardinality(option_order)` (OK para N variável). |
| `mock_exams.sql:626` | correção `selected_option = q.correct_index` — [IDX]. |
| `supabase/check_mock_exams.sql:162,167` | checagens `cardinality(option_order) <> cardinality(q.options)` e `generate_series` (OK para N, mas replicam o sorteio aleatório). |
| `supabase/i18n_catalog_questions_rpcs.sql:145-176` | `get_catalog_questions` (retorna `options text[]`, `correct_index`, sem metadados); `:163-173` tradução "atômica" só se `array_length(qt.options)=array_length(q.options)` — [IDX]. |
| mesmo arquivo `:183-240` | `get_quick_practice_questions` (mesmo contrato). |
| mesmo arquivo `:282-320` | `get_wrong_questions_for_node` (revisão de erros). |
| mesmo arquivo `:363-400` | `get_favorite_questions_for_node`. |
| `supabase/i18n_mock_exam_rpcs.sql:35-37,50,56,69` | versão localizada de `get_mock_exam_items`; comentário `:8-17` registra o contrato "tradução preserva ordem/contagem". |
| `supabase/i18n_translations_schema.sql:45-52` | `question_translations(prompt, options text[], explanation)`: sem ID de alternativa; não representa "tradução proibida". |
| `supabase/error_review_by_source.sql:71-92` | `register_question_answered(p_question_id, p_is_correct)`: **o cliente informa se acertou** (confia no app) — sem alternativa escolhida. `lib/core/sync/pending_sync_queue.dart:209-224` repete isso na fila offline. |
| `supabase/progress_schema.sql` (`user_question_progress`) | guarda só `is_correct`; não guarda alternativa marcada (nem ID). |
| `supabase/question_reports.sql:13-20` | guarda snapshot do `prompt`; sem componente/alternativa reportada. |
| `supabase/dossier_questions_schema.sql:5-6` | tabela separada de Atualidades, também `options`/`correct_index`. **Fora de escopo** (manter 4). |
| `supabase/check_*.sql` (artes, espanhol, filosofia, ingles, literatura, sociologia, educacao_fisica) | `cardinality(q.options) <> 4 or correct_index not between 0 and 3` — [4]; passam a acusar falso positivo se o conjunto incluir itens 5-alt. Restringir a `schema_version=1`. |
| `supabase/audit_questions_duplicates.sql:63-71` | usa `array_length(q.options,1)` (OK). |
| Edge Functions (`supabase/functions/*`) | **Nenhuma** referencia `questions/options/correct_index` (busca por grep). `delete-account` só apaga progresso por cascata. Sem mudança. |

### 1.2 Flutter (lib/)

| Local | Acoplamento |
|---|---|
| `lib/features/questions/domain/entities/question.dart:8-9,17-18,30-31` | `List<String> options`, `int correctIndex` — [IDX][TXT]; sem tipo, ID de alternativa, imagem, texto-base, crédito, referência de prova. |
| `.../questions/data/question_repository_impl.dart:78-79` | parse `options`/`correct_index`; cache offline de **linhas JSON brutas** (`:55-60`) — campos novos entram no cache sem custo, mas imagens não. |
| `.../questions/data/quick_practice_question_repository_impl.dart:64,106-107` | `all.shuffle()` (ordem das QUESTÕES; quebra grupos de texto-base) e parse. |
| `.../questions/data/review_question_repository_impl.dart:47-48` | parse. |
| `lib/features/favorites/data/favorites_repository_impl.dart:185-186` | parse. |
| `lib/features/mock_exam/data/mock_exam_repository_impl.dart:112-114,126-133` | parse e `answerItem(selectedIndex)` por posição. |
| `lib/features/mock_exam/domain/entities/mock_exam_item.dart:16,31-37,57-59` | `options`, `selectedIndex`, `correctIndex` — [IDX][TXT]. |
| `lib/features/atualidades/data/dossier_question_repository_impl.dart:44-45` | dossiê (fora de escopo). |
| `lib/features/questions/presentation/cubit/multiple_choice_cubit.dart:86-99` | **`_withShuffledOptions`**: embaralha SEMPRE; recalcula `correctIndex` por `order.indexOf` — [ORD][IDX]. Chamado em `:58`. |
| `multiple_choice_cubit.dart:115` | acerto = `index == correctIndex`; `registerQuestionAnswered(isCorrect)` — [IDX]. |
| `.../questions/presentation/widgets/multiple_choice_view.dart:183` | `_letters = ['A'..'F']` — [A-D] (cobre até 6; `_letters[i]` em `:301` estoura RangeError com 7+). Para certo/errado a letra não faz sentido. |
| `multiple_choice_view.dart:192-195,226,299-310` | status por índice; `Text(question.prompt)` único bloco de texto simples (`:289-297`) — [TXT]; sem lugar para texto-base, imagem, fórmula, crédito. |
| `.../questions/presentation/widgets/quiz_answer_option.dart:17-24,71-130` | `letter` + `text` (String) com `_LetterBadge`; `minHeight: 76`; sem imagem/fórmula na alternativa — [TXT]. |
| `.../questions/presentation/cubit/multiple_choice_state.dart:62-63` | `answers: Map<int,int>` posição→índice; `selectedIndex` — [IDX]. |
| `lib/features/mock_exam/presentation/pages/mock_exam_session_page.dart:30,409-418` | `_letters` A–H, fallback numérico; `item.options[i]`. |
| `lib/features/mock_exam/presentation/pages/mock_exam_review_page.dart:125,190-194,217-218` | `_letters` A–F; status por índice. |
| `lib/features/mock_exam/presentation/cubit/mock_exam_runner_cubit.dart:85,135-136,178` | respostas por posição/índice. |
| `lib/features/questions/presentation/widgets/quiz_feedback.dart` | explicação única (`String? explanation`); sem separar "explicação autoral" de "gabarito oficial". |
| `lib/features/questions/data/question_report_repository_impl.dart:19` | insere `question_id` + `question_prompt`. |
| `pubspec.yaml:47-48` | sem pacotes de imagem de rede/SVG/LaTeX/MathML/HTML; `shared_preferences` é o único armazenamento local relevante. |
| Testes existentes a manter verdes | `test/features/questions/presentation/cubit/multiple_choice_cubit_test.dart`, `.../widgets/multiple_choice_view_test.dart`, `question_meta_label_test.dart`, `test/features/favorites/.../favorite_questions_cubit_test.dart`, `test/features/mock_exam/**`. |

### 1.3 Pipeline de conteúdo (tool/content/)

| Local | Acoplamento |
|---|---|
| `pipeline/SCHEMA.md` (tabela de campos) | "exatamente 4 strings (A–D)", `gabarito` 0–3, "sem imagem/figura/gráfico", `verificacao.valores` "lista de 4". |
| `pipeline/qc.py:24-25` | `PROIBIDOS` rejeita "na figura/imagem/charge/tirinha/foto", "no gráfico abaixo", tags `<img>`, `<a>`… — incompatível com itens com recurso visual. |
| `qc.py:85-86` | campos obrigatórios fixos (sem `tipo_questao`, `texto_base`, `recursos`, `creditos`). |
| `qc.py:101-105` | `len(alts) != 4`, duplicidade `!= 4`, `gabarito < 4` — [4]. |
| `qc.py:107` | `explicacao >= 200` caracteres: obrigatória; itens oficiais têm `explicacao_autoral = null` (schema ENEM) → regra precisa ser condicional. |
| `qc.py:126` | regex `[A-Da-d]\)` / "alternativa A–D" para exigir citação das alternativas — [A-D]. |
| `qc.py:130-132` | `gabarito_mais_longa` (genérico em N; correto). |
| `pipeline/run.py:121` | `blind-export` só copia `enunciado, alternativas` (resolvedor cego não vê imagem/texto-base). |
| `run.py:135-136` | resolução usa `n = len(alternativas)` (já N-aware, bom); `:165` compara `resposta != gabarito` por índice. |
| `run.py:216-224` | `cmd_export_sql`: aplica `embaralhar.aplicar` a TODO publicável e grava `options`/`correct_index` no staging com `provenance.ordem_original` — [ORD]; **não** respeita `embaralhamento_permitido`. |
| `pipeline/embaralhar.py:12` | `LETRAS = "ABCDE"`. |
| `embaralhar.py:35-37` | `permutacao`: `n<3 or n>5` → sem embaralhar (certo/errado fica como está — correto); sem flag por questão (falta `embaralhamento_permitido`). |
| `embaralhar.py:50-56` | `aplicar`: grava `ordem_original` (é o único "ID estável" de alternativa hoje; é índice, não ID). |
| `pipeline/traduzir.py:97,122` | `range(4)`, `len(...) != 4` — [4]; também precisa pular itens com `traducao_permitida=false`. |
| `pipeline/controles.py:38` | pool de controles só com 4 alternativas; `:93` `range(4)`. |
| `pipeline/autocheck.py:22,47` | `len(a) != 4` — [4]. |
| `pipeline/gabaritos.py:20-29,94-96` | tabela A–D; docs dizem "só 4 alternativas entram". |
| `pipeline/vies_alternativas.py:32,124` | "(4 alternativas)", ranking 0–3. |
| `pipeline/revisao_humana.py:83` | `'ABCD'[i]` / `'ABCD'[gabarito]` — IndexError com 5 alternativas. |
| `pipeline/dedupe.py:25-33` | usa `options` genérico (OK), mas não considera imagem/texto-base (duas questões com o mesmo texto-base e enunciado curto viram falso-duplicado). |
| `importadores/importar.py:11,39` | `CAMPOS_STAGING` já tem `n_alternativas`, `imagens`, `licenca`, `proveniencia`, `anulada`, mas **não** tem texto-base, créditos por componente, caderno, aplicação, competência, habilidade, IDs de alternativa. |
| `liberacao/liberacao.py:11-14` | `CHAVES = fonte, instituicao, edicao, aplicacao, questao_id`; estados `AUT/PED/DIR` e `PADRAO` (tudo bloqueado). Existe só como arquivo (`regras.json`); **não há espelho no banco nem checagem na promoção**. |
| `pipeline/test_embaralhar.py` | cobre 3/4/5 alternativas; não cobre flag "não embaralhar" nem certo/errado. |
| `externo/pacote_chatgpt/.../SCHEMA.json`, `externo/pacote_v2/.../SCHEMA.json` | contratos anteriores (v2 já tem `classificacao_pedagogica`, `embaralhamento_permitido`); precisam convergir com o contrato ENEM. |

### 1.4 Lacunas do contrato `IMPORTACAO_ENEM.schema.json` (versão atual)

- `alternativas`: `minItems/maxItems = 5`, `rotulo_original` ∈ A–E, `posicao_original` 1–5; `tipo_questao` const `multipla_escolha` → **não admite 2/3/4 alternativas nem certo/errado**.
- `alternativas[].id` já é estável (bom) e `somente_visual` existe, mas **não há campo para a imagem da alternativa** (o vínculo é só via `imagens[]` global com `papel = fragmento_fiel_do_item`).
- `formato_texto` const `imagem_fiel` e `precisa_imagem` const `true`: o contrato atual descreve o item como **fragmentos de imagem fiéis** (texto extraído em `enunciado`/`alternativas[].texto` serve para busca/acessibilidade). Não há campos para MathML/LaTeX, tabela estruturada ou gráfico estruturado.
- `texto_apoio` é string por item: **não há identificador de texto-base compartilhado** entre questões (texto repetido em N itens; precisa de hash/ID para deduplicar).
- `ocorrencias[]` (aplicação, caderno, cor, dia, número original, página do gabarito, `letra`, `ordem_alternativas`) — **a ordem/letra da mesma questão varia por caderno**; é a razão técnica dos IDs estáveis.
- `evidencia_permissao.componentes[]` (tipo, estado, titular, crédito, condições, `permissao{…}`, `sinais_cobertos`) = **créditos/permissões por componente**; sem chave que ligue o componente a um recurso/alternativa específico.
- `competencia`/`habilidade`/`area_enem` são strings livres; `explicacao_autoral` const `null`; `publicavel` const `false`; `estado_integracao` const `aguardando_revisao_aprovaura`; `embaralhamento_permitido`, `adaptacao_permitida`, `traducao_permitida` const `false` (hoje sempre).

---

## 2. Mudanças necessárias por camada

### 2.1 Backend (SQL / RLS / RPCs)

1. **Modelo de conteúdo rico** (tabelas novas, seção 3): alternativas com ID estável, textos-base, recursos (imagem/SVG/MathML/LaTeX/tabela/gráfico), créditos por componente, ocorrências de prova, competências, liberação.
2. **Trava de visibilidade em `questions`**: coluna `visibility` com default `'published'` + policy `select using (visibility = 'published')`. Legado nasce publicado (sem mudança de comportamento); itens externos entram `'hidden'` até `publicavel`. Hoje a única barreira é "não inserir em `questions`".
3. **RPCs de leitura v2** (`get_catalog_questions_v2`, `get_quick_practice_questions_v2`, `get_wrong_questions_for_node_v2`, `get_favorite_questions_for_node_v2`, `get_mock_exam_items_v2`): devolvem `options` (compat) + `option_ids`, `question_type`, `shuffle_allowed`, `stem` (jsonb), `assets` (jsonb), `credits`, `exam_ref`, `competencies`, `explanation_authorial`, `official_answer_note`. Mudar o `returns table` de função existente exige `drop function` + recriar (quebra a assinatura); por isso **v2 ao lado**, sem tocar nas v1.
4. **RPCs v1 viram "somente legado/simples"**: acrescentar `and q.schema_version = 1` (ou `q.shuffle_allowed and not q.has_rich_content`). Apps já instalados continuam funcionando com o mesmo contrato e **nunca recebem** item oficial (que seria embaralhado e sem imagem).
5. **Simulado**: `option_order` continua índice→posição; para `shuffle_allowed = false` gravar `array(select g from generate_series(0, n-1) g)` (identidade) em vez de `order by random()` (`mock_exams.sql:342-346`). Itens com `stem_id` devem ser sorteados **por grupo** (todas as questões do texto-base juntas e em ordem) ou o simulado deve excluí-los até o suporte de grupos existir.
6. **Correção por ID de alternativa**: novo RPC `answer_question(p_question_id, p_option_id)` (SECURITY DEFINER) grava `selected_option_id` em `user_question_progress` e calcula `is_correct` no servidor. `register_question_answered` fica para o legado (ainda confia no cliente — risco já existente; ver seção 6). Para o simulado, `selected_option` (índice) continua válido porque `options[idx]` ↔ `question_options.position = idx+1`.
7. **Tradução**: `question_translations` ganha `translation_allowed` implícito via `questions.translation_allowed boolean default true`; RPCs v2 só juntam tradução se permitido. Para itens com N≠4 manter a regra atômica de mesma contagem (`array_length` igual) já existente.
8. **Promoção** (`content_promote_batch`): ler novos campos do staging; **recusar** itens cujo estado de liberação não seja `publicavel` (espelho SQL de `liberacao.resolver`); relaxar CHECKs de 4/0–3 do staging; gravar `question_options` com ID determinístico `md5(question_id||':'||alt_id)::uuid`.
9. **`content_unpromote_batch`**: incluir novas tabelas dependentes (`user_question_progress.selected_option_id` já cobre) e conferência de `question_reports`.
10. **Storage**: bucket público somente-leitura `question-assets` (ou privado com URL assinada) para imagens; paths por `sha256` (o schema ENEM já usa `imagens/<sha256>.png`). Política de upload só service_role.
11. **RLS** das tabelas novas: leitura pública apenas via views/RPCs que filtram `visibility='published'`; tabelas de créditos/permissões internas (`evidencia_permissao`, protocolos, URLs de trabalho) **sem** leitura pública — expor só o texto de atribuição.

### 2.2 Flutter

1. **Domínio**: `Question` ganha `type` (`multipleChoice`/`trueFalse`), `options: List<QuestionOption>` (id, rótulo original, texto, assets, `visualOnly`), `correctOptionId`, `shuffleAllowed`, `stem` (texto-base + assets + créditos), `assets`, `credits`, `examRef`, `competencies`, `authorialExplanation`. Manter getters `optionTexts` e `correctIndex` para os testes/consumidores atuais; `MockExamItem` idem.
2. **Repositórios**: um único parser de `Question` compartilhado (hoje há 5 cópias idênticas: question, quick_practice, review, favorites, mock). Ler campos novos com defaults (`shuffle_allowed ?? true`, `question_type ?? 'multipla_escolha'`) para falar com v1 e v2.
3. **Cubit**: `_withShuffledOptions` só embaralha se `question.shuffleAllowed`; resposta por `optionId` quando existir (`answer_question`), senão fluxo atual. Quick practice: `all.shuffle()` (`:64`) deve embaralhar **grupos** (texto-base) e preservar a sequência interna.
4. **UI**: (a) rótulo: letras a partir de `rotuloOriginal` quando fixo (A–E), "Certo/Errado" para `trueFalse`; remover `_letters[i]` indexado (`multiple_choice_view.dart:301`, review page `:193`) para não estourar com N>6; (b) bloco de **texto-base** fixo/rolável acima do enunciado, mostrado uma vez por grupo; (c) renderizador de conteúdo rico (imagem com zoom e `alt`, SVG, fórmula, tabela) em enunciado, alternativas e explicação; (d) `QuizAnswerOption` aceita widget/asset (altura mínima 76 já ajuda; imagem precisa de `Semantics.label` = `alt`); (e) rodapé de **créditos/atribuição** por componente (obrigatório pela licença); (f) selo "Prova oficial · ano · caderno · nº" e competência/habilidade (opcional); (g) `QuizFeedback` separa "Gabarito oficial" de "Explicação autoral" e tolera explicação ausente.
5. **Offline**: cache de linhas JSON já guarda os campos novos; imagens precisam de cache em disco (pacote de cache de imagem) e pré-busca ao baixar o deck, senão o item oficial aparece sem figura offline (falha silenciosa pior que não mostrar).
6. **Acessibilidade/temas**: `alt` obrigatório; SVG/fórmula com cor de tema (claro/escuro); imagem PNG fiel com fundo branco no tema escuro (envolver em cartão claro).
7. **Dependências a avaliar** (não adicionadas): imagem de rede com cache em disco, SVG, renderização de LaTeX/MathML (ex.: pacote de matemática Flutter ou WebView leve), HTML restrito para tabelas. Decisão: preferir **imagem pré-renderizada (PNG/SVG) + `alt` + LaTeX/MathML de reserva** a introduzir WebView; fórmulas só como texto até haver renderizador aprovado.
8. **Relatório de erro** (`question_report`): permitir apontar componente (alternativa/figura/texto-base).

### 2.3 Pipeline (tool/content)

1. **Schema interno v2** (`SCHEMA.md`): `tipo_questao` (`multipla_escolha|certo_errado`), `alternativas: list[str]` com 2–5 itens **ou** `alternativas_obj: [{id, texto, rotulo_original, posicao_original, somente_visual, recurso_id}]`, `gabarito` (índice) + `gabarito_id`, `embaralhamento_permitido` (default `true` para autoral/gerado; `false` para externo), `traducao_permitida`, `texto_base` (`{id, hash, formato, texto, recursos, creditos}`), `recursos` (imagem/svg/mathml/latex/tabela/grafico, com `sha256`, `alt`, `credito`), `creditos` por componente, `ocorrencias`, `competencia`, `habilidade`, `explicacao_autoral`, `liberacao` (snapshot).
2. **qc.py**: N parametrizado por tipo (certo/errado = 2, outros 3–5; autoral/gerado continua exigindo 4 para não mudar o legado); `PROIBIDOS` de figura/imagem **só** para origem autoral textual; `explicacao >= 200` condicional (`explicacao_autoral` opcional em origem externa); regex de letras (`:126`) generalizada para A–E; checagem de `recurso_id`/`alt`/`sha256` existentes; texto-base: hash estável e comprimento.
3. **embaralhar.py**: respeitar `embaralhamento_permitido=false` (retornar a questão intacta com `ordem_original=identidade` e `embaralhar_motivo="proibido_pela_fonte"`); manter `n<3` sem embaralhar; mapear por `id` de alternativa (não só índice); não remapear letras na explicação oficial.
4. **run.py `export-sql`**: gerar INSERTs v2 (alternativas, recursos, texto-base, créditos, ocorrências, competências) e **só** para itens com `liberacao.resolver(...)["publicavel"]`; os demais vão para `staging` bloqueado. `blind-export`: incluir texto-base e descritor textual do recurso (`alt`) para o resolvedor cego; itens "somente imagem" ficam fora da resolução cega automática (exigem revisão humana).
5. **Ingestão externa**: novo importador do contrato ENEM → staging (não-confiável: validar com `jsonschema` fixado, rejeitar `additionalProperties`, conferir `sha256` de cada imagem e de `hash_conteudo`, nunca executar nada do pacote). Mapeamento de campos na seção 3.4.
6. **liberacao.py**: manter como fonte de regras; adicionar `exportar_snapshot(item)` que grava, por questão, `habilitado/autorizacao/revisao_pedagogica/direitos_terceiros/publicavel/bloqueios` no staging (e espelho SQL em `content_release_rules` para o servidor revalidar na promoção). Estados novos de **liberação por componente** (imagem com direitos de terceiros pendentes bloqueia só aquele item).
7. **Relatórios**: `gabaritos.py` (A–E/tipo), `vies_alternativas.py` (N variável), `revisao_humana.py:83` (letras dinâmicas), `traduzir.py` (N e flag), `controles.py`/`autocheck.py` (N), `dedupe.py` (incluir `stem.hash`/`sha256` de recurso na chave).

---

## 3. Proposta de esquema retrocompatível (NÃO aplicar)

Princípios: só `ADD COLUMN ... DEFAULT` e `CREATE TABLE IF NOT EXISTS`; nenhum `ALTER TYPE`; nenhum ID existente muda; toda coluna nova tem default que reproduz o comportamento de hoje; v1 do app continua lendo `options/correct_index`.

### 3.1 Colunas novas em `questions` (todas com default seguro)

```
alter table questions
  add column if not exists schema_version smallint not null default 1,          -- 1 = legado/simples; 2 = rico
  add column if not exists question_type text not null default 'multipla_escolha'
      check (question_type in ('multipla_escolha','certo_errado')),
  add column if not exists shuffle_allowed boolean not null default true,        -- false p/ oficiais/externos
  add column if not exists translation_allowed boolean not null default true,
  add column if not exists visibility text not null default 'published'
      check (visibility in ('hidden','published')),                              -- policy passa a exigir 'published'
  add column if not exists stem_id uuid null,                                    -- FK question_stems
  add column if not exists stem_position smallint null,
  add column if not exists correct_option_id uuid null,                          -- FK question_options; null = usa correct_index
  add column if not exists has_rich_content boolean not null default false,
  add column if not exists authorial_explanation text null,                      -- explanation continua sendo o texto atual
  add column if not exists official_answer_note text null;
```
`options`/`correct_index` permanecem **NOT NULL** e preenchidos (projeção em texto; para alternativa só-imagem usar placeholder acessível, ex.: `"Alternativa C (imagem)"`; para certo/errado `{"Certo","Errado"}`). Um CHECK `cardinality(options) between 2 and 5 and correct_index between 0 and cardinality(options)-1` substitui (mais folgado) os `= 4` do staging; para `questions` não há CHECK hoje — adicionar `NOT VALID` e validar depois.

### 3.2 Tabelas novas (todas opcionais; legado não tem linhas)

- `question_options (id uuid pk, question_id uuid fk on delete cascade, position smallint, label_original text, text text, content_format text default 'plain', visual_only boolean default false, asset_id uuid null, unique (question_id, position))` — **ID estável** = determinístico (`md5(question_id||':'||alt_id)`); para legado, view `question_options_legacy_v` gera ids on-the-fly sem backfill (`md5(q.id||':'||idx)`), evitando reescrever 4–5 mil linhas.
- `question_stems (id uuid pk, content_hash text unique, format text, body text, asset_ids uuid[], credit_ids uuid[], created_at)` — texto-base compartilhado (várias questões apontam para o mesmo `stem_id`; `stem_position` define a ordem).
- `content_assets (id uuid pk, sha256 text unique, kind text check (kind in ('image','svg','mathml','latex','table','chart')), storage_path text, mime text, width int, height int, alt text not null, source_page int, bbox jsonb, created_at)`; `question_assets (question_id, option_id null, stem_id null, role text, sort int)` liga recursos aos componentes.
- `content_credits (id uuid pk, component_type text, holder text, credit_text text not null, license text, conditions text, public_url text, asset_id null, stem_id null, question_id null, option_id null)` — exposto ao app só `credit_text/holder/license/public_url`; `permissao`/evidências (do schema ENEM) ficam em `content_permissions` **sem** leitura pública.
- `question_exam_refs (id, question_id, exam text, institution text, year int, application text, booklet_id text, booklet_label text, color text, day int, original_number int, page int, option_order uuid[], answer_label text)` — N linhas por questão (= `ocorrencias[]`); `option_order` guarda a ordem de **IDs** em cada caderno.
- `question_curriculum_tags (question_id, system text default 'enem', area text, competency text, skill text)`.
- `content_release_rules` (espelho de `regras.json`: `scope jsonb`, `enabled`, `authorization`, `pedagogical_review`, `third_party_rights`) e coluna `question_provenance.release_snapshot jsonb` + `release_publishable boolean not null default true` (legado = true).
- `user_question_progress.selected_option_id uuid null` (coluna opcional; legado null).

### 3.3 Defaults que preservam o legado

| Item | Efeito no legado |
|---|---|
| `schema_version=1`, `shuffle_allowed=true`, `translation_allowed=true`, `visibility='published'`, `question_type='multipla_escolha'` | questões existentes continuam idênticas e embaralháveis. |
| Nenhuma linha em `question_options/stems/assets/credits/refs` | app trata como "simples". |
| IDs de questão | inalterados; staging mantém `md5('aura-content:'…)`. |
| RPCs v1 | mesmo `returns table`; acrescentam só filtro `schema_version = 1`. |
| `question_translations` | inalterada; v2 junta somente se `translation_allowed`. |

### 3.4 Mapeamento `IMPORTACAO_ENEM` → destino

| Campo do contrato | Destino |
|---|---|
| `id` | `content_question_staging.source_key`; id de questão via `md5('aura-content:<lote>:<id>')`. |
| `origem/categoria/exame/banca/instituicao/ano` | `question_provenance` (`origin='oficial_autorizada'`) + `question_categories('enem')` + `question_exam_refs`. |
| `caderno`, `numero_original`, `ocorrencias[]` | `question_exam_refs` (1 linha por ocorrência; `ordem_alternativas` → `option_order` de IDs; `letra` → `answer_label`). |
| `materia/topico/subtopico/dificuldade_estimada` | staging (`subject/topic_key/difficulty`) — dificuldade: mapear de `string` livre para `facil/medio/dificil` ou null. |
| `competencia/habilidade/area_enem` | `question_curriculum_tags`. |
| `enunciado/texto_apoio` | `prompt` e `question_stems` (dedupe por hash). |
| `alternativas[].id/rotulo_original/posicao_original/texto/somente_visual` | `question_options`. |
| `gabarito.alternativa_id` (+`rotulo`,`resposta_original`) | `questions.correct_option_id` (+ `correct_index` derivado) e `official_answer_note`. |
| `imagens[]` (`sha256`, `arquivo`, `pagina`, `caixa`, `alt`) | `content_assets` + `question_assets`; arquivo → bucket `question-assets/<sha256>.png`. |
| `licenca/classe_licenca/url_licenca/atribuicao` + `evidencia_permissao.componentes[]` | `content_credits` (público) + `content_permissions` (interno). |
| `embaralhamento_permitido/traducao_permitida/adaptacao_permitida` | `questions.shuffle_allowed/translation_allowed` (+ flag de adaptação no staging). |
| `explicacao_autoral` (null) | `questions.authorial_explanation` (preenchida depois, fluxo autoral separado). |
| `status_gabarito`, `url_prova`, `url_gabarito`, `hash_*`, `pagina_original` | `question_provenance`/`question_exam_refs` (internos). |
| `publicavel` (=false), `estado_integracao` | **ignorados** como autorização: estado efetivo vem de `liberacao.resolver`. |

Mudanças recomendadas ao próprio contrato (v2 do schema, para você negociar com quem gera o pacote): `alternativas` 2–5 + `tipo_questao` enum com `certo_errado`; `alternativas[].recurso_id`; `texto_base{id,hash,...}` separado de `texto_apoio`; `recursos[]` com `tipo` (`imagem|svg|mathml|latex|tabela|grafico`) e `alt`; ligação `componentes[] → recurso_id/alternativa_id`; `competencia/habilidade` com vocabulário controlado.

---

## 4. Plano de migração em etapas (apenas descrito; NADA aplicado)

Cada etapa = 1 migration em `supabase/migrations/` + rollback em `supabase/rollbacks/` (padrão da `20261209`). Ordem importa; cada etapa é implantável sozinha sem efeito visível.

| Etapa | Conteúdo | Portão para a próxima |
|---|---|---|
| **M0 — Congelar contrato** | Decisões da seção 7; schema v2 do pacote; lista de dependências Flutter aprovadas. Sem código. | Aprovação do dono. |
| **M1 — Trava de visibilidade** | `questions.visibility` default `'published'`; policy `select using (visibility='published')`; `check_*.sql` restritos a `schema_version=1`. | Contagem de questões visíveis antes = depois (script de paridade somente-leitura). |
| **M2 — Colunas + tabelas novas** | Seção 3.1/3.2; CHECKs do staging relaxados (`drop constraint` pelos nomes reais lidos no catálogo); view `question_options_legacy_v`; bucket `question-assets`. | Advisors do Supabase sem novos alertas; app atual inalterado. |
| **M3 — RPCs v1 filtradas + v2 novas** | Filtro `schema_version=1` nas v1; criar v2 (leitura) e `answer_question`; simulado: identidade quando `shuffle_allowed=false`, sorteio por grupo de texto-base. | Testes SQL (seção 8) verdes em banco local/branch descartável. |
| **M4 — Promoção v2** | `content_promote_batch` v2 com revalidação de liberação; `content_unpromote_batch` ampliada. | Lote sintético de teste promovido/revertido em banco descartável. |
| **M5 — Pipeline** | schema interno v2, qc, embaralhar, export-sql v2, importador ENEM em staging (somente arquivo/SQL; sem rede). | `unittest` do pipeline + importação de fixture sintética. |
| **M6 — Flutter** | Entidades, parser único, cubit, UI rica, cache de imagem, créditos; feature flag remota/local `richQuestions` desligada por padrão. | Testes de widget/golden temporário (nunca commitar golden) + revisão visual. |
| **M7 — Liberação gradual** | Habilitar por escopo em `regras.json`/`content_release_rules` (fonte → edição → aplicação → questão), com autorização/revisão humana registradas. | **Somente após autorização do titular dos direitos e do dono**; protocolo pendente NÃO é autorização. |

Rollback: M1–M4 reversíveis (colunas com default podem ficar; RPCs v1 voltam ao SQL anterior; v2 `drop function`). Não remover questões já respondidas (usar desativação por `visibility='hidden'`).

---

## 5. Compatibilidade com apps já instalados

- v1 do app lê só RPCs v1 → recebe apenas `schema_version=1` (nunca vê item oficial, sem risco de embaralhar/omitir figura).
- App novo detecta v2 (`PGRST202` → fallback v1, mesmo padrão já usado em `pending_sync_queue.dart:219-224`).
- Itens oficiais exigem versão mínima do app: expor `min_app_version` no pacote de configuração remota existente (verificar `access_roles_config`) ou simplesmente servir v2 somente a clientes que chamam v2.

## 6. Riscos

1. **Vazamento de conteúdo não liberado**: `questions` é público; qualquer erro de promoção expõe itens sem permissão do titular (Inep/terceiros). Mitigação: M1 + revalidação na promoção + `visibility`; liberação default bloqueada.
2. **Embaralhar item oficial** (cliente e servidor): quebraria ordem/letras de prova e referências ("conforme a alternativa C"). Mitigação: flags + testes dedicados.
3. **Imagem quebrada/ausente offline** em item "somente visual" torna a questão irrespondível. Mitigação: pré-busca antes de iniciar o deck; item sem recurso disponível é pulado e reportado, não mostrado.
4. **Acertos auto-informados** (`register_question_answered(p_is_correct)`): já é falha de integridade para ranking/XP; para itens oficiais usar `answer_question` (server-side).
5. **Mudança de assinatura de RPC** (`drop function`) pode quebrar clientes; por isso v2 em paralelo.
6. **Traduções**: questão oficial não pode ser traduzida/adaptada; `question_translations` existente poderia ser inserida por engano — bloquear por `translation_allowed`.
7. **Grupos de texto-base no simulado/prática rápida** (embaralhamento/sorteio por questão) separam questões do mesmo texto. Mitigação: sorteio por grupo ou exclusão temporária.
8. **Direitos por componente**: imagem de terceiro dentro de questão liberada. O contrato ENEM tem `estado` por componente; a liberação precisa ser por componente, senão publica-se figura sem permissão.
9. **Fórmulas**: renderização LaTeX/MathML inconsistente entre Android/iOS/Web; risco de fórmula ilegível no tema escuro. Mitigação: PNG/SVG com `alt` + texto de reserva.
10. **Peso**: imagens PNG por item (páginas/figuras) aumentam tráfego/armazenamento; definir limite e variantes (WebP/AVIF) — decisão de custo.
11. **Estatísticas A–D** (`gabaritos.py`, `vies.py`) e `check_*.sql` deixam de valer para 5 alternativas/C-E; separar por tipo.
12. **Pipeline autoral não pode relaxar**: `qc.py` de 4 alternativas e regras anti-banca continuam para conteúdo autoral; item externo segue fluxo próprio (nunca `autoral`).
13. **Dedup/qualidade**: itens com texto-base idêntico serão marcados como duplicados se `dedupe` não considerar o recurso.

## 7. Decisões que dependem do dono (antes de M0)

1. Dependências Flutter (imagem de rede com cache, SVG, renderização de fórmula) e política de peso/CDN.
2. Bucket público vs. privado/URL assinada para imagens de itens externos.
3. Mostrar ao usuário a ocorrência/caderno/competência (UI) e como exibir créditos.
4. Itens oficiais no simulado (sim/não; por grupo) e na Prática Rápida.
5. Versão 2 do contrato do pacote externo (seção 3.4) e mapeamento de `dificuldade_estimada`.
6. Liberação: nada é habilitado por este trabalho; autorização do titular e revisão humana continuam pendentes.

## 8. Testes a criar

**SQL (banco descartável/branch, nunca produção):** paridade pós-M1/M2 (contagens e hash de `options/correct_index` iguais); v1 não devolve `schema_version=2`; v2 devolve `option_ids` na ordem de `position`; simulado com `shuffle_allowed=false` → `option_order` = identidade; simulado respeita grupo de texto-base; `answer_question` calcula `is_correct` no servidor e rejeita `option_id` de outra questão; policy bloqueia `visibility='hidden'` para `anon`/`authenticated`; promoção recusa item não `publicavel`; promoção idempotente (id determinístico); `content_unpromote_batch` recusa lote com `selected_option_id`; tradução ignorada se `translation_allowed=false`; certo/errado (2) e 5 alternativas passam pelos CHECKs.

**Flutter (`test/`):** parser único (v1 sem campos novos / v2 completo); cubit não embaralha com `shuffleAllowed=false` e embaralha com `true`; acerto por `optionId`; rótulos A–E e Certo/Errado; sem `RangeError` com 2, 3, 5 e 7 alternativas; render de texto-base uma vez por grupo; fallback quando imagem falha; `alt`/Semantics presentes; créditos visíveis; quick practice preserva grupo; revisão de simulado com N≠4; modo escuro (golden temporário, não commitar).

**Pipeline (`tool/content/pipeline/test_*.py`):** `qc` aceita 2/3/5 e certo/errado só no fluxo externo/novo tipo e continua rejeitando ≠4 no autoral; `embaralhar` respeita `embaralhamento_permitido=false` e mantém IDs; `export-sql` v2 não exporta item bloqueado; `liberacao` snapshot coerente com `resolver` (herança de `habilitado:false`); importador ENEM: aceita fixture válida, rejeita `additionalProperties`, `sha256` divergente, imagem ausente, `gabarito.alternativa_id` inexistente, `ordem_alternativas` ≠ ids; `gabaritos/vies/revisao_humana` não quebram com 5 alternativas; `traduzir` pula `traducao_permitida=false`; `dedupe` não marca como duplicadas questões com mesmo texto-base e enunciados distintos.

## 9. Estimativa de esforço (dias úteis, 1 pessoa)

| Frente | Dias |
|---|---|
| M0 decisões + contrato v2 do pacote | 2 |
| Banco: M1–M4 (migrations, RPCs v1/v2, simulado, promoção, rollbacks) | 7–9 |
| Pipeline: schema v2, qc, embaralhar, export, importador ENEM, relatórios | 6–8 |
| Flutter: domínio/parser/cubit (3), UI rica + créditos + texto-base (6–8), cache de imagem/offline (2) | 11–13 |
| Testes SQL + Dart + Python | 4–5 |
| QA visual (claro/escuro, telas pequenas), homologação em branch descartável | 3 |
| **Total** | **~33–40** (≈28 se fórmulas ficarem só como imagem e simulado excluir itens com texto-base na 1ª fase) |

Fatiamento mínimo recomendado (valor cedo, ~12–15 dias): M1+M2+M3 parcial (flags, ordem fixa, N variável, certo/errado, IDs de alternativa) + cubit/UI para N alternativas sem imagem + pipeline qc/embaralhar/export v2. Imagem, texto-base compartilhado, fórmula e créditos ricos entram numa 2ª fatia.

## 10. Fora de escopo / não verificado

- Nenhum teste foi rodado; nenhum banco consultado (a lista de colunas vem dos `.sql` do repositório, não do banco real — `list_tables` real pode divergir, sobretudo `difficulty`/`order_index` adicionados por arquivos soltos). Nomes reais de CONSTRAINT do staging devem ser lidos no catálogo antes de M2.
- `dossier_questions` (Atualidades) mantido em 4 alternativas.
- Não foram avaliados custo/licença de pacotes Flutter nem direitos autorais dos itens (liberação continua bloqueada por padrão).
