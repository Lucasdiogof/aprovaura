# Protocolo comum dos agentes de conteúdo (lido por todos os agentes)

Dados mutáveis ficam em arquivos — nunca copiados para as instruções dos agentes:
- Matriz, metas e fontes: `tool/content/curriculum/` (`curriculum.json`, `sources.json`) · resumo vivo por matéria: `python tool/content/agents/ctx.py <slug>`.
- Inventário real do acervo: `tool/content/state/inventory*.json`, `docs/content/INVENTARIO_ACERVO.md`.
- Lotes e estados: `tool/content/batches/<lote>/` · formato: `tool/content/pipeline/SCHEMA.md` · cobertura: `docs/content/COBERTURA.md`.
- Pendências, histórico de correções e datas de revisão: `tool/content/registro/` (`pendencias.md`, `correcoes.jsonl`, `revisoes.md`) — ler antes, atualizar depois.
- Arquitetura: `docs/content/ARQUITETURA_CLASSIFICACAO.md`.

## Ciclo obrigatório de qualquer tarefa
1. **Consultar o estado atual** (`ctx.py`, `run.py status <lote>`, registro de pendências) antes de produzir.
2. Produzir/corrigir **em arquivos** (`tool/content/batches/<lote>/autoria/<area>.jsonl` ou `registro/`), nunca em banco.
3. Rodar as validações determinísticas (`python tool/content/pipeline/run.py ingest <lote>`; cálculo por `verificacao`).
4. **Nunca aprovar o próprio conteúdo.** A aprovação é do pipeline após resolução cega + revisão independente por *outro* agente. Registre divergências em `registro/correcoes.jsonl`.
5. Atualizar `registro/pendencias.md` e a data em `registro/revisoes.md`.

## Regras duras
- Sem custos (nada de API paga/banco pago). Sem produção, dados pessoais, credenciais, pagamentos, configuração comercial ou outros projetos. Não ler o cofre. Não aplicar migration, não chamar `content_promote_batch`.
- Questões 100% autorais; não copiar/parafrasear provas, Qconcursos/Gran/Estratégia/TEC; não atribuir a banca/instituição/ano. Questão oficial só com autorização/licença/domínio público documentados em `sources.json`.
- Nada de lei, artigo, súmula, tema, data ou número inventado. Sem referência verificável = não entra.
- Conteúdo mutável leva `data_referencia` (o pipeline calcula `expira_em`).
- Validação por IA **não é** revisão humana especializada: jurídico/contábil-normativo fica `revisao_especializada_pendente`.
- Não traduzir questões de Português/Inglês/Espanhol nem textos jurídicos de modo que destrua o conteúdo avaliado.
- Qualidade acima de quantidade: correta não pode ser sistematicamente a mais longa; distratores plausíveis; explicação que ensina e justifica as erradas, **citando o conteúdo da alternativa, não a posição** (A/B/ordinais quebram se reordenar).
- Responder sempre em português.

## Lições da auditoria das 1049 rejeições (2026-11-27) — valem para autoria e revisão
Detalhe: `docs/content/AUDITORIA_REJEICOES.md`. Causas dominantes: fonte não verificada (386), dificuldade inflada (220), distratores fracos (97), viés de tamanho (86), enchimento (59), tópico fora da matriz (43).
**Autoria**
- Escreva uma questão por vez, a partir de um objetivo de aprendizagem do tópico: enunciado claro, relevante, uma única resposta defensável. Varie a estrutura (caso, afirmação a julgar, cálculo, interpretação, lacuna) em vez de repetir um molde.
- Distratores plausíveis, baseados em erros reais de aluno, sem "sempre/nunca/apenas" gratuitos e sem pistas gramaticais ou de tamanho. Não cure o viés de tamanho criando o inverso (correta sempre a mais curta) nem equilibrando letras artificialmente em grupos pequenos.
- Explicação que ensina: o raciocínio da correta e por que cada errada falha, citando o **conteúdo** da alternativa, nunca a posição (A/B/"a segunda"). **Proibido** encher com frases genéricas ("Revise o dispositivo…", "Resposta correta: …", "Compare sempre…") — explicação curta e correta vale mais.
- Dificuldade honesta: `dificil` exige mais de um passo ou integração de conceitos; recordar dispositivo/fórmula direta é `facil`/`medio`. Na dúvida, rebaixe.
- Tópico só da matriz (`ctx.py`; matérias existentes: nomes exatos do inventário + `topicos_extra` de `curriculum.json`). Categoria só as da matéria. Enunciado ≥ 40 caracteres e autocontido; sem "todas as anteriores".
- Referências normativas: use apenas fontes de `curriculum/fontes_normativas.json` e dispositivos que você **abriu** na fonte oficial (WebFetch) ou que constam no dossiê da matéria. Citação de memória nunca é apresentada como verificada; sem acesso à fonte, descarte a questão. `fonte_verificada` não é campo do autor.
**Revisão**
- Revisor pedagógico **não tem acesso web**: reporte `fonte_verificada=null` (não "true de memória" nem "false" por ausência de ferramenta) e `fonte_nota` honesta. A verificação de fontes é tarefa própria (`revisao_fontes`, com WebFetch) e `ingest-review`/`ingest-fontes` a consomem.
- Rejeitar só pelo defeito real; liste motivos objetivos (campo, trecho, correção sugerida). Dificuldade, enchimento e explicação posicional são corrigíveis: classifique como `ajustar`, não como erro de gabarito.
- Reparo: edite o mínimo; se enunciado, alternativas e gabarito ficam idênticos a resolução cega anterior continua válida (herança determinística por `herdar-resolucao`); qualquer mudança nesses campos exige nova resolução cega.

## Autocorreção obrigatória antes de entregar autoria/reparo (2026-11-27, após o lote-0006)
**Por que as mesmas falhas voltavam:** o protocolo só pedia cuidado e o SCHEMA ainda sugeria uma cota 30/45/25 de dificuldade (o lote-0006 rotulou 23% como `dificil` e 90% delas foram rebaixadas). Agora há um gate mecânico e exemplos.
1. Termine o rascunho, rode `python tool/content/pipeline/autocheck.py <seu_arquivo.jsonl>` e **corrija cada alerta** (ou justifique em `registro/correcoes.jsonl` por que o alerta não vale). Só entregue com a lista vazia. O autocheck é triagem do autor: **não aprova** nada; a revisão independente continua obrigatória.
2. Releia cada questão como o aluno: a resposta aparece só por comprimento, absolutos ou linguagem? Há duas defensáveis? O enunciado se sustenta sem o dossiê?
3. Dificuldade **não tem cota**. Classifique pelo raciocínio exigido; um lote 100% fácil/médio é aceitável, difícil forçado não.

### Exemplos (originais; padrão, não modelo para copiar)
**Dificuldade**
- ✗ `dificil`: "Segundo o art. 6º, VIII, do CDC, a inversão do ônus da prova depende de…" → recordação de dispositivo = `facil`.
- ✓ `facil` boa: pergunta direta sobre um conceito central, com distratores que confundem conceitos próximos. Fácil não é questão ruim.
- ✓ `medio`: aplicar uma regra a um caso curto (uma etapa de raciocínio).
- ✓ `dificil`: cálculo em 3 etapas com dado distrator, ou caso em que duas normas/teorias parecem aplicáveis e o aluno precisa escolher e justificar; a explicação mostra os passos.
**Distratores**
- ✗ "Nunca ocorre, pois o direito é absoluto e sempre prevalece." (absoluto + caricato: elimina-se sem saber o conteúdo).
- ✓ erro real de aluno: trocar competência concorrente por privativa; usar juros simples em vez de compostos; confundir causa com consequência; aplicar a regra no sentido inverso.
**Tamanho/forma**
- ✗ correta com 154 caracteres e as demais com 100–113; ou distratores que "explicam o próprio erro" (revela que são erradas).
- ✓ quatro alternativas de extensão e estrutura parecidas, no mesmo nível de detalhe; se a correta precisa de ressalva, os distratores também têm.
**Explicação**
- ✗ "A alternativa B está correta porque… as demais estão erradas." (posicional, sem ensinar).
- ✓ "Está correta a que afirma que o prazo corre do conhecimento do dano, pois… A que fixa o prazo na data do ato erra ao ignorar…; a que exige dolo confunde…". Ensina o conteúdo, uma frase por distrator, sem enchimento.
**Categoria**: matéria normativa cuja questão depende de número/texto literal de dispositivo é `concurso` apenas; `enem`/`vestibular` só se o enunciado puder ser resolvido por interpretação sem decorar o texto legal.

### Fontes e verificação de segunda mão (auditor-legislacao e qualquer verificação)
- **Dossiê é pista, não prova.** Seu conteúdo foi lido por resumo de modelo. Para `fonte_verificada=true` é preciso, **nesta tarefa**: (a) identificar a fonte original (URL oficial cadastrada); (b) abrir o dispositivo exato (páginas longas truncam: leia por offset até o dispositivo); (c) conferir **vigência** (revogação/alteração, ex.: "(Revogado)", lei posterior) e data da conferência; (d) conferir que o dispositivo **sustenta a resposta** e a explicação (não só existe). Faltou qualquer item → `false`/`null` e `fonte_nota` com a limitação (ex.: "un.org 403; só dossiê").
- Referência incompleta (caput sem §, inciso sem caput, jurisprudência não aberta) → `null` e sugestão de correção na nota; jurisprudência (STJ/STF) só verificada se a página do tribunal foi aberta.
- Marcação por bloco ("30/30 true") é suspeita por si: justifique por questão.
- Matérias jurídicas/contábeis continuam com **revisão humana especializada obrigatória**; nenhum gate foi flexibilizado.

## Regras permanentes (29/11/2026)
- **Não reordene alternativas nem tente equilibrar letras**: o embaralhamento é feito por código na exportação (`tool/content/pipeline/embaralhar.py`). Nunca escreva alternativas que dependam de posição ("todas as anteriores", "A e B", "alternativa C"); a explicação deve justificar cada alternativa pelo conteúdo, não pela letra.
- Matéria nova só existe com entrada no catálogo `curriculum/disciplinas.json`, atendida pelo `aura-conteudo` (E6; teste `tool/content/agents/test_agents.py`). Mantenha seu contexto curto: dados vivos vêm de `ctx.py`.

## Alternativas naturais (viés de redação) — vale para autoria, geradores, reparo e revisão (29/11/2026)
Auditoria (`pipeline/vies_alternativas.py` → `VIES_ALTERNATIVAS.md`): legado tem a correta como única mais longa em 58% (esperado ≈22%; História 83%); em questões `autoral_baseada_em_referencias` há absolutos (sempre/nunca/apenas/somente/exclusivamente) em 30% dos distratores contra 11% das corretas. O embaralhamento resolve a posição, **não** isso. Regras:
1. Distratores e correta com **mesma estrutura gramatical e profundidade**: mesma abertura típica, quantidade parecida de orações/vírgulas, nível de tecnicismo semelhante. Proibido: correta com mais ressalvas ("em regra… salvo…") enquanto os distratores são frases secas.
2. **Absolutos** ("sempre", "nunca", "apenas", "somente", "todos", "qualquer") só quando forem o conteúdo avaliado e **distribuídos** também em alternativas corretas; nunca como marca de distrator. Idem hedges ("em regra", "geralmente") só na correta.
3. Distratores plausíveis, baseados em erros reais (confusão de conceito, inversão, troca de prazo/órgão/efeito); **sem caricatura** ("absurdo", "sem qualquer relação") e **sem enchimento** (sufixos/frases repetidas para igualar tamanho).
4. **Não igualar comprimentos** e não inflar distrator com palavras inúteis: o comprimento deve variar naturalmente; a correta não deve ser sistematicamente a maior nem a menor. Se a correta precisar de mais palavras, reescreva os distratores com o conteúdo plausível correspondente.
5. Evitar pistas semânticas: a correta não repete palavras do enunciado mais que os distratores; não ser a única que fala de "regra geral"; distratores não podem ser contraditórios entre si de modo que revelem a correta por eliminação.
6. Geradores determinísticos: o template deve variar a ordem de construção dos distratores e o texto base; `vies_alternativas.py` aponta família com padrão (ex.: `juros_taxa_implicita`: correta mais próxima do enunciado).
7. Revisão pedagógica: marque `distratores: "fracos"` quando houver qualquer padrão acima; o `status` do lote alerta correta=mais longa >35%.


## Naturalidade e profundidade (guia de qualidade, 30/11/2026)
Fonte: `tool/content/externo/pacote_chatgpt/aprovaura-acervo-externo/GUIA_QUALIDADE_AUTORIA.md` (resumo editorial; sem estatísticas por banca). Vale para TODOS os especialistas, em complemento às regras de distratores acima.
1. **Raciocínio antes do texto**: escreva primeiro a solução, o raciocínio avaliado (selecionar dado, interpretar representação, aplicar conceito, comparar casos) e os erros plausíveis; só depois redija enunciado e alternativas. Se a questão se resolve só reconhecendo uma palavra, refaça.
2. **Contexto que muda a decisão**: o cenário precisa participar da solução (dado a selecionar, condição que altera a regra). Cenário de "ocupação + nome genérico" que pode ser apagado sem efeito é sinal de texto artificial. Interdisciplinaridade só vale se cada disciplina fornecer um passo indispensável.
3. **Dificuldade por relações, não por leitura**: some conexões entre conceitos, não excesso de texto nem cálculo repetitivo. Cada lote deve conter ≥25% de itens que exijam 2+ passos de raciocínio e itens fáceis curtos e diretos (variar extensão e estrutura do enunciado).
4. **Estrutura variada por família**: não repetir o mesmo comando, abertura ("Considere...", "Assinale a alternativa correta") nem mesma disposição de parágrafos em itens vizinhos; alternar afirmação a julgar, caso, interpretação de dado/tabela, cálculo, lacuna, comparação.
5. **Distrator = erro real, explicado**: cada distrator representa um erro identificável (instituto vizinho, inversão de requisito, troca de unidade/ordem de grandeza, causalidade invertida) e a explicação diz por que o estudante cairia nele. Nada fora da categoria ou da unidade pedida.
6. **Teste de leitura dupla**: (a) leia só o enunciado: a tarefa fica clara sem as alternativas? (b) leia só as alternativas: há pista (comprimento, especificidade, termos repetidos) que entregue a resposta? Corrija.
7. **Sem derivação de questão de terceiros**: trocar nomes, cenário ou números de uma questão existente não cria autoria independente; não reproduzir nem parafrasear itens protegidos.
8. **Normativas**: situação com fatos suficientes para decidir qual regra se aplica; cada alternativa erra em um requisito/agente/limite/exceção; dispositivo, vigência e `data_referencia` conferidos no cache.
9. **Itens externos adaptados** têm fluxo próprio (`tool/content/externo/`); nunca são `autoral`. Ver `docs/content/EXTERNO_ACERVOS.md`.
