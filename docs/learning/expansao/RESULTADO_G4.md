# Resultado G4: Linguagens e Humanas (recuperação R2, R3, R4 + R0 reaberto pelo R5)

Data: 2026-12-10. Etapas `ia_rodada_1` (R2, R3) e `ia_rodada_2` (R4, R0). Regras seguidas: `tool/content/learning/recuperacao/BRIEF_AREA.md`.

**O que não foi feito:**
- Nada foi gravado no banco.
- Nenhum seed foi alterado.
- O build não foi rodado; fica com o orquestrador.
- Não houve commit.
- Nenhuma ficha está `aprovada`. Revisão por IA não equivale a revisão humana, e isso está registrado em cada JSON (`humana: false`).

**Arquivos:** 30 pares `.json` + `.md` em `tool/content/learning/recuperacao/{R0,R2,R3,R4}/`, mais as propostas em `recuperacao/R2/_propostas.md`.

**Validação:** `python recuperacao/validate_rec.py R5 R0 R2 R3 R4` deu 184 registros, **0 erros** e 2 avisos. Os avisos são de arquivos de outros grupos (`R5/L1-teo-007` e `R4/L5-0005-dir_internacional_publico-teoria-T03`). Nos 30 arquivos do G4: 0 erros e 0 avisos.

## 1. Números

| | antes | depois |
|---|---:|---:|
| fichas do G4 tratadas | 30 (R2 11, R3 11, R4 7, R0 1) | 30 |
| palavras (soma, `plain_words`) | 6.341 | **18.073** |
| fichas com menos de 200 palavras | 19 | 0 |
| complementos promovidos a ficha completa do nó (R3) | – | 10 (+ `redacao-prod-T03` reescrita) |
| referências | 13 (17 fichas sem nenhuma referência; 5 com meta-texto ou só de banca) | **100**: 65 verificadas, 35 parciais, 0 não verificadas |
| meta-texto visível ("REVISÃO HUMANA NECESSÁRIA") | 4 fichas | 0 |
| estado | 18 rascunho, 2 revisada_ia, 10 revisão humana | 22 `revisada_ia` (R2/R3), 8 `revisao_humana_pendente` (R4/R0) |

Sobre o estado `revisada_ia` das 22 fichas de R2 e R3:
- reflete o parecer de IA anterior mais a autoria e correção desta rodada;
- a rodada 2 de IA, feita por **outra instância**, ainda não foi feita e está registrada em `revisao.pendencias`;
- se o orquestrador exigir revisor independente para usar `revisada_ia`, basta rebaixar essas 22 fichas para `revisao_humana_pendente`.

### Por lote e matéria

| lote | matéria | fichas | palavras antes → depois | refs V/P/N |
|---|---|---:|---:|---:|
| R2 | artes | 2 | 522 → 1.025 | 3/3/0 |
| R2 | educação física | 4 | 731 → 1.963 | 6/5/0 |
| R2 | filosofia | 1 | 194 → 375 | 3/1/0 |
| R2 | geografia | 1 | 154 → 586 | 1/2/0 |
| R2 | literatura | 2 | 483 → 1.069 | 3/3/0 |
| R2 | sociologia | 1 | 179 → 527 | 2/1/0 |
| R3 | artes | 2 | 277 → 1.385 | 8/2/0 |
| R3 | educação física | 1 | 128 → 661 | 1/1/0 |
| R3 | filosofia | 2 | 273 → 1.369 | 7/1/0 |
| R3 | literatura | 2 | 243 → 1.204 | 4/3/0 |
| R3 | redação | 1 | 70 → 633 | 2/1/0 |
| R3 | sociologia | 3 | 371 → 1.884 | 5/4/0 |
| R4 | artes | 3 | 1.122 → 2.043 | 10/4/0 |
| R4 | educação física | 3 | 944 → 2.100 | 6/2/0 |
| R4 | redação oficial | 1 | 166 → 619 | 2/0/0 |
| R0 | literatura | 1 | 484 → 630 | 2/2/0 |

### Por ficha

| lote | source_id | kind | palavras | refs V/P/N | estado | revisor humano (perfil) |
|---|---|---|---:|---:|---|---|
| R2 | L6-T-artes-compl-01 (Impressionismo) | exemplo_resolvido | 294→551 | 2/2/0 | revisada_ia | Artes visuais |
| R2 | L6-T-artes-compl-02 (Elementos da música) | exemplo_resolvido | 228→474 | 1/1/0 | revisada_ia | Música |
| R2 | L6-T-educacao_fisica-compl-01 (Danças urbanas) | exemplo_resolvido | 205→569 | 1/2/0 | revisada_ia | Educação Física (danças) |
| R2 | L6-T-educacao_fisica-compl-02 (Natação) | exemplo_resolvido | 178→615 | 2/0/0 | revisada_ia | Educação Física (aquáticos) |
| R2 | L6-T-educacao_fisica-compl-05 (Alimentação/hidratação) | erros_comuns | 181→394 | 1/3/0 | revisada_ia | nutrição esportiva / Ed. Física |
| R2 | L6-T-educacao_fisica-compl-06 (Voleibol) | erros_comuns | 167→385 | 2/0/0 | revisada_ia | Ed. Física (esportes coletivos) |
| R2 | L6-T-filosofia-compl-03 (Helenísticas) | resumo | 194→375 | 3/1/0 | revisada_ia | Filosofia |
| R2 | L2-humanas_ex-teo-02 (Biomas) | ficha | 154→586 | 1/2/0 | revisada_ia | Geografia |
| R2 | L6-T-literatura-compl-01 (Versificação) | exemplo_resolvido | 263→569 | 1/2/0 | revisada_ia | Literatura (versificação) |
| R2 | L6-T-literatura-compl-02 (Fernando Pessoa) | exemplo_resolvido | 220→500 | 2/1/0 | revisada_ia | Literatura portuguesa |
| R2 | L6-T-sociologia-compl-02 (Taylorismo/fordismo/toyotismo) | exemplo_resolvido | 179→527 | 2/1/0 | revisada_ia | Sociologia do trabalho |
| R3 | L6-T-artes-compl-04 (Vanguardas europeias) | resumo→ficha | 123→712 | 6/0/0 | revisada_ia | Artes visuais |
| R3 | L6-T-artes-compl-05 (Barroco, artes visuais) | erros_comuns→ficha | 154→673 | 2/2/0 | revisada_ia | História da arte colonial |
| R3 | L6-T-educacao_fisica-compl-04 (Cardiorrespiratório) | resumo→ficha | 128→661 | 1/1/0 | revisada_ia | Fisiologia do exercício |
| R3 | L6-T-filosofia-compl-05 (Filosofia medieval) | erros_comuns→ficha | 133→740 | 5/0/0 | revisada_ia | Filosofia |
| R3 | L6-T-filosofia-compl-06 (Mito e logos) | erros_comuns→ficha | 140→629 | 2/1/0 | revisada_ia | Filosofia |
| R3 | L6-T-literatura-compl-03 (Arcadismo) | resumo→ficha | 113→603 | 2/1/0 | revisada_ia | Literatura brasileira |
| R3 | L6-T-literatura-compl-05 (Quinhentismo) | erros_comuns→ficha | 130→601 | 2/2/0 | revisada_ia | Literatura brasileira |
| R3 | L5-0005-redacao-prod-T03 (Argumentação) | ficha | 70→633 | 2/1/0 | revisada_ia | Redação |
| R3 | L6-T-sociologia-compl-04 (Surgimento da sociologia) | resumo→ficha | 117→645 | 3/1/0 | revisada_ia | Sociologia |
| R3 | L6-T-sociologia-compl-05 (Socialização e instituições) | erros_comuns→ficha | 123→606 | 1/1/0 | revisada_ia | Sociologia |
| R3 | L6-T-sociologia-compl-06 (Gênero e desigualdade) | erros_comuns→ficha | 131→633 | 1/2/0 | revisada_ia | Sociologia |
| R4 | L6-0006-artes-teoria-T01 (Modernismo) | ficha | 482→723 | 5/1/0 | revisao_humana_pendente | Artes/Literatura brasileira |
| R4 | L6-0006-artes-teoria-T02 (Renascimento) | ficha | 412→619 | 3/1/0 | revisao_humana_pendente | História da arte |
| R4 | L6-0006-artes-teoria-T03 (Linguagem cinematográfica) | ficha | 228→701 | 2/2/0 | revisao_humana_pendente | Artes/cinema |
| R4 | L6-0006-educacao_fisica-teoria-T01 (Capacidades físicas) | ficha | 438→606 | 1/1/0 | revisao_humana_pendente | Treinamento esportivo |
| R4 | L6-0006-educacao_fisica-teoria-T02 (Lazer e esporte na CF) | ficha (normativa) | 228→708 | 2/1/0 | revisao_humana_pendente | **jurídico (vigência)** + políticas de esporte |
| R4 | L6-0006-educacao_fisica-teoria-T03 (Voleibol) | ficha | 278→786 | 3/0/0 | revisao_humana_pendente | Esportes coletivos / arbitragem |
| R4 | L2-educ_redoficial-teo-03 (Pronomes e fechos) | ficha (normativa) | 166→619 | 2/0/0 | revisao_humana_pendente | **jurídico (vigência do Decreto 9.758/2019)** + redação oficial |
| R0 | L6-0006-literatura-teoria-T02 (Barroco) | ficha | 484→630 | 2/2/0 | revisao_humana_pendente | Literatura brasileira |

As fichas que já tinham sido alvo do R5 (artes-T01, artes-T02, educacao_fisica-T01 e literatura-T02) partiram da versão do R5 e repetem em `procedencia.fundidas` a lista do R5.

## 2. Erros de conteúdo encontrados e corrigidos

1. **Natação (ed. física, compl-02):**
   - Estava errado que "só o borboleta tem recuperação aérea": a regra SW 7.4 da World Aquatics permite recuperar os braços sobre a água no nado de peito.
   - Estava errado que "no costas o rosto fica fora da água o tempo todo": a regra SW 6.3 permite nadar submerso até 15 m após a largada e as viradas.
   - Foram incluídas as ordens do medley individual e do revezamento (SW 9.1 e 9.2).
2. **Lazer e esporte (ed. física, T02):**
   - A classificação "educacional/participação/rendimento" vem da Lei 9.615/1998. A Lei 14.597/2023 (Lei Geral do Esporte, conferida no Planalto) usa formação esportiva, excelência esportiva e esporte para toda a vida, e o texto foi atualizado.
   - O art. 6º da CF foi completado com o transporte, incluído pela EC 90/2015.
3. **Pronomes de tratamento (redação oficial):** o texto ignorava o **Decreto 9.758/2019**, conferido no Planalto. Ele fixa "senhor/senhora" para agentes públicos federais e veda "Vossa Excelência", "doutor" e "ilustre", com exceções. O `verificar_fonte` foi resolvido com o Manual de Redação da Presidência, 3ª ed., 2018 (seções 4.1.1, 4.4 e 5.1.7). Com isso o conteúdo passou a ser normativo, com `expires_at` 2027-12-10.
4. **Voleibol (ed. física, T03 e compl-06):**
   - Entrou a regra vigente FIVB 2025-2028 (7.4): na hora do saque, só a equipe que recebe precisa estar em ordem de rodízio.
   - O rally point foi datado em 1998 (FIVB).
   - Foram precisadas as restrições do líbero (19.3) e a regra do toque de bloqueio (14.4).
5. **Impressionismo (artes, compl-01):** dizia que Van Gogh expôs com os impressionistas. Ele não expôs; quem participou das mostras do grupo foram Cézanne e Gauguin.
6. **Modernismo (artes, T01):**
   - A crítica de Monteiro Lobato saiu em 20/12/1917 com o título "A propósito da exposição Malfatti". "Paranoia ou mistificação?" é o título da republicação de 1919.
   - Ficaram com fonte as datas de 1917 (MAM-SP), 1924 (Correio da Manhã, 18/03/1924, via Matraga/UERJ, com DOI) e 1928 (Revista de Antropofagia digitalizada pela BBM/USP).
7. **Cinema (artes, T03):** o efeito Kuleshov aparecia como fato consolidado. Agora o texto registra que o filme original se perdeu, que as replicações deram resultados conflitantes e que o estudo de Barratt et al. (2016, DOI) encontrou indícios do efeito.
8. **Escolas helenísticas (filosofia):** "apatia" virou *apatheia* (domínio das paixões, não ausência de sentimento), conforme a SEP. Foram acrescentadas as datas de Epicuro, Zenão e Pirro.
9. **Surgimento da sociologia:**
   - Comte usou primeiro o nome "física social"; "sociologia" aparece no 4º volume do *Curso* (fim da década de 1830).
   - Como critério do fato social, "generalidade" virou "difundido no grupo", fiel a *As regras* (1895).
10. **Biomas (geografia):**
    - A ficha não citava o Sistema Costeiro-Marinho. Agora cita, sem contá-lo como bioma.
    - Entraram os percentuais do IBGE 2019.
    - "Solos pobres" da Amazônia virou "boa parte dos solos".
    - A única referência era a página do ENEM; foi trocada por IBGE e MMA.
11. **Versificação (literatura):** na edição de domínio público, o verso de Camões é "Amor é um fogo que arde sem se ver". O texto apresenta as duas formas; nas duas a escansão dá decassílabo heroico (tônicas 2-4-6-10).
12. **Fernando Pessoa:** *Mensagem* (1934) é o único livro de poemas em português publicado em vida. Pessoa também publicou poemas em inglês (1918, 1921). Incluída a fase decadentista de Álvaro de Campos.

Datas conferidas sem erro: Arcadismo (1768, 1769, 1781, 1792), Quinhentismo (Caminha 1500 a D. Manuel; Gândavo 1576; gramática de Anchieta 1595), Barroco (Prosopopeia 1601; Vieira 1608–1697; Sermão da Sexagésima 1655), Renascimento (De pictura 1435-1436; Capela Sistina 1508-1512) e vanguardas (Marinetti 20/02/1909, Dadá 1916, Breton 1924).

## 3. Direitos autorais

- Há uma só citação literal de obra literária: o verso de Camões (8 palavras, domínio público). Pessoa, Vieira, Gregório e Breton aparecem só em paráfrase.
- O único trecho entre aspas de manifesto é "de exportação", de Oswald de Andrade, que morreu em 1954 e está em domínio público desde 2025.
- Todos os exemplos são autorais; nenhuma questão de banca foi reproduzida.

## 4. Pendências para o revisor humano (perfil)

- **Jurídico:**
  - educacao_fisica-T02: vigência da CF (arts. 6º e 217), da Lei 14.597/2023 e situação da Lei 9.615/1998 depois dela;
  - redoficial-teo-03: vigência e alterações do Decreto 9.758/2019. O Planalto e o Senado não mostram alteração, mas isso não é certidão.
- **Bibliográfico** (obras confirmadas só em catálogo, `parcial`): Bosi (ISBN 978-85-316-0189-7), Weineck, Gombrich (ano diverge), Bordwell, Goldstein, Weston, Massaud Moisés, Berger e Luckmann, Vernant, Crenshaw (1989).
- **Literatura:** o *Tratado de versificação* de Bilac e Guimarães Passos não está digitalizado nos acervos consultados; foi citado por meio de artigo.
- **Filosofia:** conferir Diógenes Laércio X.136 numa edição impressa (o Perseus deu erro 500).
- **Sociologia:** ano exato do 4º volume do *Curso* de Comte (1838 ou 1839).
- **Geografia:** a revisão de 2025 do limite Mata Atlântica/Cerrado pode ter mudado os percentuais de 2019. Também falta abrir o PDF do IBGE, porque as páginas do IBGE e do MMA bloquearam a leitura automática (foram verificadas por trechos da busca).
- **Educação física:**
  - numeração SW na versão de 26/11/2026 das regras da World Aquatics (lida em cópia hospedada pela Special Olympics);
  - posicionamentos ACSM 2007 e 2016 (só o resumo foi lido);
  - livro-texto de fisiologia para compl-04.
- **Artes:**
  - exposição no saguão do Theatro Municipal sem fonte específica;
  - ano dos painéis de Brunelleschi;
  - UNESCO deu 403 (Congonhas/Ouro Preto).
- **Dados voláteis sem `expires_at`:** sociologia-compl-06 (IBGE, Estatísticas de Gênero, 3ª ed., 2024, dados de 2022) e biomas (IBGE 2019). Reconferir a cada nova edição.

## 5. Propostas (em `recuperacao/R2/_propostas.md`)

- **Fundir** `L6-T-educacao_fisica-compl-06` em `L6-0006-educacao_fisica-teoria-T03`, que estão no mesmo nó Voleibol. Não foi executado.
- Sinalizações sem duplicidade: Barroco em artes e em literatura; Vanguardas e Modernismo; Argumentação e competência 3 da redação.

## 6. Riscos

- **Ordem do build (importante).**
  - `build_recovered_seed.py` lê os lotes em ordem alfabética (R0, R2, R3, R4, R5). Assim, as versões do **R5 sobrescrevem** as revisões de rodada 2 de `R4/artes-T01`, `R4/artes-T02`, `R4/educacao_fisica-T01` e `R0/literatura-teoria-T02`.
  - Para valer o trabalho do G4, o orquestrador precisa carregar o R5 primeiro.
  - A validação do G4 foi feita na ordem `R5 R0 R2 R3 R4`.
- **Verificação de fontes:** várias páginas bloquearam a leitura automática (IBGE, MMA, Arquivo Pessoa, Britannica, PubMed, UNESCO). As referências afetadas estão como `parcial` ou como verificadas por busca, com nota.
- **Arquivo compartilhado de propostas:** `_propostas.md` fica na pasta R2, que outros grupos também usam. Se outro agente escrever o mesmo arquivo, pode sobrescrever as propostas do G4.
- **Tamanho:** três textos passam da faixa-alvo do plano (educacao_fisica-T03 com 786 palavras; compl-02 e compl-01 de ed. física), mas ficam dentro da faixa do validador.
- **Sem checagem de plágio externo:** o validador mede só similaridade interna. Os textos foram escritos por paráfrase.
