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
