# Tradução do acervo en/es: progresso e processo (01/12/2026)

## Work — inventário em produção (02/12/2026)

- Referência inicial: 6.799 de 10.569 questões serváveis com EN e ES completos (64,33%), 3.770 sem os dois idiomas.
- Checagem atual: **7.440 de 10.569 (70,39%)** com enunciado, alternativas e explicações completos nos dois idiomas. Pendentes: 3.129. Pares duplicados: 0. Traduções parciais: 0. Explicações ausentes em traduções existentes: 0. Incompatibilidades estruturais: 0.
- Catálogo: 998 títulos nos dois idiomas, com todas as descrições aplicáveis.
- Os 38 lotes anteriores da branch contêm 2.523 IDs únicos, todos com EN e ES em produção. O hash do original coincide em 2.460; 63 originais mudaram e exigem cotejo com a tradução que está em produção para identificar atualizações necessárias.
- L018/L019 da `main`: 64 questões reaproveitadas e 128 linhas inseridas e conferidas. Foram retidas 13 questões por problemas no original, com os motivos nos arquivos de validação. A importação usa hash da origem e insere somente quando ambos os idiomas estão ausentes.
- Evidência por matéria, logs de validação e manifestos de importação em `tool/content/translations/audit/`. Os manifestos registam os pares efetivamente inseridos e a assinatura do conteúdo para reversão condicional.
- Work 02 publicou e conferiu 136 novas questões (272 linhas) de Gestão de Pessoas, Marketing, Psicologia da Educação, Inglês e Ciência de Dados/IA. Psicologia e Ciência de Dados aproveitaram o inglês de L020. Os 49 exercícios da matéria Inglês preservam o texto do idioma estudado; as explicações EN/ES acompanham os exercícios e as exceções estão registradas por ID.
- Work 03 publicou e conferiu 180 novas questões (360 linhas) de Didática, Espanhol, Direito do Trabalho, Processo Civil, Direito do Consumidor, Direito Ambiental, Física, Raciocínio Lógico, Ciência de Dados/IA, Banco de Dados, Marketing e Administração Geral. Os lotes foram revisados por um revisor diferente de quem traduziu; os motivos de retenção constam nos manifestos.
- Work 04 recuperou e publicou 91 questões (182 linhas), com comparação integral pós-importação, de Educação Inclusiva, Pedagogia, Raciocínio Lógico, Banco de Dados, Segurança da Informação, Auditoria e Português. Manifesto `work-04.validation.json` e logs `work-04-01/02.insert.log.json`. Os exercícios de Português mantêm o texto exigido pelo objetivo de gramática ou ortografia; um item de concordância foi retido para revisão do original.
- Work 05 publicou e conferiu 89 novas questões (178 linhas) de Espanhol, Direitos Humanos, Matemática, Administração Geral e Marketing. O conteúdo avaliado pelo exercício de Espanhol foi preservado no idioma, com explicações EN/ES e exceção por ID. Manifesto `work-05.validation.json` e logs `work-05-01/02.insert.log.json`.
- Work 06 publicou e conferiu 81 novas questões (162 linhas) de Ciência de Dados/BI, Português, Pedagogia, Marketing, Direito do Trabalho e Matemática Financeira. Foram retidas incompatibilidades de justificativa no original, com IDs no manifesto `work-06.validation.json`. Os logs `work-06-01/02.insert.log.json` registram os pares e a assinatura da tradução persistida.

## Inventário (antes)
- 10.500 questões; 2.609 com en+es (todas completas, mesmo nº de alternativas, explicação presente); 7.891 sem tradução (~6,2M caracteres pt).
- catalog_node_translations: 993/993 nós em en e es (item 5 já estava completo; nada a fazer).
- App/RPC: tradução só vale se nº de alternativas bate; `explanation` cai para pt de forma independente se NULL.

## Estado (depois do lote L001)
- question_translations: 2.709 en / 2.709 es (+100 cada). Acervo traduzido: 25,8% (2.709/10.500) em ambos os idiomas; 7.791 restantes.
- Explicações: NENHUMA traduzida nesta rodada (aguardando o subagente de explicações). Para traduzir depois: comparar `pt_hash` do log do lote com hash atual de (prompt, options, explanation).
- `nao_traduzir`: nenhum item ainda (lote L001 não tinha Português/línguas). Regra no glossário; registrar em `i18n_lotes/nao_traduzir.csv`.

## Processo por lote (scripts/i18n)
1. `export_lote.py NOME N 'regex_raiz'` -> NOME.src.json (com pt_hash)
2. tradutor en + tradutor es (subagentes separados), glossário `GLOSSARIO_TRADUCAO.md`
3. `validar_lote.py NOME` (nº alternativas, vazio, números, proporção de tamanho)
4. revisor independente (corrige no JSON), revalidar
5. `carregar_lote.py NOME` (só INSERT, nunca sobrescreve; gera NOME.log.json)

## Reverter
`delete from question_translations where question_id in (<ids de i18n_lotes/L001.log.json>) and locale in ('en','es');` (as 2.609 antigas não foram tocadas; ids do L001 não tinham linha antes).

## Riscos
- Escala: 7.791 restantes ≈ 78 lotes de 100; custo é de tokens de subagentes, não de API paga.
- Termos sem glossário (ex.: Wilson/Lowi) traduzidos por equivalente corrente; ampliar glossário por área a cada lote.
- Validação automática não pega erro de sentido; revisor independente é obrigatório.
- Prioridade sugerida a seguir: Direito/Contabilidade/Admin pública restantes, depois matérias de maior uso; Português/línguas -> nao_traduzir.

## Rodada 2 (01/12/2026): lotes L002-L007, com explicações
- Carregados L002 a L007 (600 questões, ENEM: Álgebra/África, Análise combinatória, Brasil/Botânica/Antiguidade, Citologia/sociologia/cinema, Conjuntos/Corpo humano/Ecologia, Ecologia/Eletricidade). Prompt, alternativas E explicação (pt da exportação de 01/12, depois da reescrita; hash no log).
- Total em question_translations: 3.309 en / 3.309 es de 10.501 questões = 31,5% em cada idioma. Restam 7.192. Explicações en/es presentes em 3.209 (as 2.609 antigas + 100 de L001 sem explicação traduzida: L001 está só com prompt/options, explicação pendente).
- Pendências de atualização (NÃO sobrescritas): explicações en/es das 2.609 traduções antigas cujas pt foram reescritas; passada futura via comparação de hash. L001 (100) também sem explicação.
- nao_traduzir: CSV criado (vazio): os lotes ENEM não continham itens cujo objeto seja a língua. Raízes de Português/línguas (Interpretação de texto, Concordância e regência, Gêneros textuais, Vocabulário em contexto, Gramática, Ortografia, Sintaxe, Semântica, Expressões idiomáticas, Redação) ainda não exportadas: serão marcadas nao_traduzir.
- Defeitos do pt original encontrados (não corrigidos, traduções fiéis): explicações citando letras de alternativas embaralhadas (L004 item tombamento "Gabarito A"; L005 close-up "Gabarito D"; L006 ids 3bd94a60, 789fdb4d, ebe616f5, f189bc8a, f50dc22c, 5d602af0 "n(D)+n(A)"); L003 ARARA "letra B"; raiz "África" com conteúdo da América do Sul (L002); Manaus "sobre o Equador" (L004). Recomenda-se corrigir pt e depois atualizar en/es.
- Validador agora aceita separador de milhar equivalente (5 040 = 5.040 = 5,040).
- Custo de processo observado: ~2 tradutores + 1 revisor por lote de 100 (~5 min em paralelo). Revisor corrigiu 0-16 itens/idioma por lote (sobretudo es: "x y y", artigos, calques).

## Rodada 3 (01/12/2026)
1. Explicações das "letras" (170 ids de explicacoes_alteradas_pt.json): só 9 tinham tradução (as outras 161 serão traduzidas direto da pt atual nos lotes novos). Os 9 foram atualizados (E001).
2. Retradução de explicações en/es (UPDATE só da coluna explanation; log com o texto anterior em i18n_lotes/E00N.log.json): lotes E001-E013 = 1.706 questões (1.597 do lote explicacoes_20261201 + L001 + 9). Cada lote: tradutor en + tradutor es + revisor independente. Atualizadas 3.406 linhas (2 idiomas); L001 agora tem explicação traduzida (0 traduções sem explicação).
   Reverter um lote: `update question_translations set explanation = <old> where question_id=<id> and locale=<loc>` com os pares do log (`antes`).
3. Novos lotes L008-L010 (300 questões ENEM: Estequiometria/Evolução/Era colonial; Filosofia; Físico-Química/Física Moderna/Fluidos), com explicação, tradutor+revisor.
- Total: 3.609 en / 3.609 es de 10.660 questões = 33,9% por idioma. Restam 7.051. (O acervo cresceu de 10.500 para 10.660 durante as rodadas.)
- Por matéria (aprox., sobre o que as regex cobriram): Álgebra, Análise combinatória, Citologia, Conjuntos, Ecologia, Eletricidade, Estequiometria, Físico-Química, Física Moderna, Filosofia (antiga/moderna/contemporânea/política) e Administração Pública/Orçamento (parte) já concluídas total ou parcialmente. Ainda NÃO exportadas: Geometria (220), Mecânica (121), Química Orgânica/Fundamentos da Química, Óptica/Ondulatória/Termologia, História do Brasil, Literatura, Sociologia, Artes, e todos os concursos (Direito, Contabilidade, TI, Educação, etc.).
- Observação: parte das 2.609 traduções antigas é de itens de Português/Inglês/Espanhol (aula de idiomas); permanecem como estavam (já traduzidos antes); nao_traduzir.csv segue vazio porque as raízes de língua ainda não foram exportadas.
- Aviso operacional: o scratchpad é compartilhado entre workers; um worker removeu pasta temporária de outros (sem perda de entrega). Workers devem usar pastas únicas.
- Defeitos do pt original reportados nesta rodada: L009 id d1d704a5 ("q2/p2"), 01d77711 (explicação com alternativa truncada «…»), 23f34c3f (alternativa correta visivelmente mais longa), 4a9cf844; L010 explicação do item Hess com "ΔH(A)" indefinido; famílias template com "resulta de quem..." (estilo); L009 contém questões quase duplicadas (caverna 12/15/40, Kant 68/76/79, Locke 71/72/81 etc.).

## Rodada 5 (30/11-01/12/2026) — CHECKPOINT (parada por limite de uso)
- Carregados: L013, L014 (revisados), L015, L016, L017 (traduzidos + revisor independente) = 500 questões. Banco: 4.309 en / 4.309 es (4.309 com ambos) de 10.660 = 40,4%. nao_traduzir: 208.
- Validador: falsos positivos "numeros" quando século romano do pt vira ordinal no en (L015: 11, L016: 5); conferidos pelo revisor.
- `export_lote.py` agora ignora os ids de `tool/content/translations/chatgpt_import/{aprovadas,rejeitadas}.json` (2.523; serão importados à parte).
- PRÓXIMO: L018 (77, Química Orgânica/Óptica/Termologia/Ondulatória; só .src.json, sem tradução) e L019 (73, Soluções/Ligações/Literatura; só .src.json) — já sem ids do ChatGPT. Depois: Sociologia/Artes e concursos (Direito, Contabilidade, TI, Educação). "Interpretação de texto"/"Coesão"/"Semântica" restantes: avaliar caso a caso (pt-base).
- Defeitos do pt (não corrigidos): explicações com conta intermediária errada 2b976dcf ("240=120·V"), 8431f7f4, b98fc3e4, da1e42e5; c10bb29e, b424a6fd (L017); 15e89626 (título honorífico invertido D. Pedro I/D. João VI), 01bcf3c0 (Haiti "república"); 50abf50d (comprimento em m²), 8fb1d46d (usa sen 60° não dado), af65ac52; "u.c.." ponto duplo em 13 itens de L013 (ex.: 559b0260); efe2ca26, e38a8c3c, 7beb40e1 (frases confusas). Quase duplicatas: 47ecd8af/793ddcfe, 4d6a75c1/529cfedf/b5d37051, c4ae6724/ef1b9d6d, 54f54de6/6401c3ff, 11e6de7a/2c1074ef, 6d0910cb/7d81ecec, 650fded8/7ffc7ae2.

## Rodada 6 — retomada pelo ChatGPT (01/12/2026)
- Checkpoint confirmado em produção antes da rodada: 6.736/10.578 serváveis com EN+ES; faltavam 3.842. L018–L022 já estavam na main: L018 (77) e L019 (73) têm src/en/es; L020 (150) tem src/en; L021 e L022 (150 cada) têm src. Nenhum lote novo criado para evitar retrabalho.
- L018: revisão independente do conteúdo existente, validação de estrutura, tamanho, números, resíduos de português, confronto exato com o original atual e exclusão dos 2.523 IDs do inventário ChatGPT anterior + listas rejeitadas/nao_inseridas_54. Aprovadas 71/77, retidas 6 (5 questões editoriais e 1 validação numérica). Manifesto: `docs/content/i18n_lotes/L018.chatgpt_review.json` (commit b0b8f0cf). Dry-run 71; INSERT protegido e idempotente, somente se ambos idiomas ausentes, original idêntico e servável; 142 pares efetivamente inseridos, sem sobrescrita. Log reversível com pares question_id/locale: `docs/content/i18n_lotes/L018.chatgpt_insert.log.json` (commit 0d2a7ef8). Verificação pós-importação: 142/142 linhas idênticas aos arquivos EN/ES.
- Estado confirmado após INSERT: **6.807/10.578 = 64,35%**, faltam 3.771 questões em ambos os idiomas; 0 parciais. Nenhuma mudança nos originais PT.
- Limitações: execução equivalente ao fluxo scripts/i18n via conector SQL (não execução local dos scripts Python). O arquivo aprovadas.json é grande demais para fetch_file; usamos o inventário integral dos 38 lotes originais (2.523 IDs), rejeitadas.json e nao_inseridas_54.json. Validação de L018 sem casos de ordinais romanos. Não executar carregar_lote.py L018 integralmente: seis itens ainda retidos.
- Próximo: revisar L019 (triagem preliminar: 62/73 aptas à revisão, 9 com alertas de números/resíduos, 2 não serváveis). Resolver seis retidas de L018 e alertas L019, preservar trechos literários quando pedagogicamente necessários. Completar ES de L020; traduzir L021/L022 antes de exportar novos lotes. Recontar cobertura servável após cada importação.

## Rodada 4 (01/12/2026)
- Estado do banco: 6.848 en / 6.848 es de 10.660 (64,2% por idioma; restam 3.812). Inclui L011-L017 (L011/L012 por esta frente; L013-L017 e parte de L018 carregados por outras frentes/lotes de revisão externa; ver logs L0NN.log.json e L018.chatgpt_*).
- nao_traduzir.csv: 208 questões (94 = objeto língua portuguesa/redação; 114 = aula de idioma estrangeiro en/es), regra em `scripts/i18n/marcar_nao_traduzir.py` (raízes de redação/gramática pt sempre; raízes mistas só quando o texto-base é en/es). Interpretação de texto com base pt, Argumentação/falácias, Literatura e Introdução à filosofia são traduzidas.
- Revisões independentes aplicadas pós-carga (sincronizar_lote.py, log NOME.sync.log.json com os valores antigos): L013 (16 diferenças) e L014 (10): "u.c." -> "units" no en, lusismos es.
- pt_alterados_20261201.json (374 ids, correções de sobrescritos/citações/explicações/quase-duplicatas): 308 já tinham tradução -> lotes P001-P003 (tradutor en/es comparando o pt atual com a tradução existente e reaproveitando o que ainda era fiel); 27 itens realmente retraduzidos/atualizados no banco (P001: 12 campos-idioma, P002: 9, P003: 6). As 66 sem tradução entram direto da pt atual nos próximos lotes.
- Novo: `sincronizar_lote.py NOME [--aplicar]` (compara JSON x banco e atualiza só o que difere, com log de reversão), `export_alterados.py`.
- Observação: itens de língua portuguesa já traduzidos antes (ex.: P001 #42607522 regência de "necessidade", P002 #37 "ansioso") permanecem; candidatos a nao_traduzir se o dono preferir reverter.
- Pendente: L018-L022 e demais raízes (concursos: Direito, Contabilidade, TI, Educação...), ~3.800 questões; revisão independente dos lotes L015-L017 carregados por outras frentes não foi refeita aqui.
