# Lote T-portugues-01 — Português

24 fichas teóricas novas em português do Brasil, no contrato 1.1.0, uma para cada um dos 24 nós do lote congelado `pacote/work/lotes/teoria_T-portugues-01.json`. Os 25 temas estudáveis de Português ficam todos cobertos: o 25º, Concordância verbal, já tem a ficha original `L2-linguagens_ex-teo-01`, que **não** foi reproduzida.

Estado de todas as fichas: `review_state = rascunho`, `requires_human_review = true`, `published = false`, `version = 1`. A validação estrutural feita na produção **não** é revisão humana nem aprovação pedagógica.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `lotes/T-portugues-01.json` | Envelope do contrato com os 24 registros |
| `MANIFESTO_T-portugues-01.json` | Itens, validação, conferência, similaridade, decisões de mapeamento, referências, validação conjunta e pendências |
| `relatorios/T-portugues-01/` | Relatório do validador do pacote para o lote |
| `relatorios/conjunto-portugues/` | Validação conjunta com os dez lotes das outras matérias (os caminhos aparecem como `outras-branches/`, pasta temporária não versionada) |
| `COBERTURA_PORTUGUES.md` | Cobertura dos 25 temas, antes e depois |
| `LACUNAS_CURRICULARES_PORTUGUES.md` | Aprofundamentos e assuntos sem nó próprio |

## Fichas

| source_id | Nó | Nível |
|---|---|---|
| TPT01-portugues-0001 | Compreensão textual | fundamental |
| TPT01-portugues-0002 | Tema e assunto | fundamental |
| TPT01-portugues-0003 | Ideia principal | fundamental |
| TPT01-portugues-0004 | Informações explícitas | fundamental |
| TPT01-portugues-0005 | Informações implícitas | intermediário |
| TPT01-portugues-0006 | Inferência | intermediário |
| TPT01-portugues-0007 | Intenção do autor | intermediário |
| TPT01-portugues-0008 | Argumentação | intermediário |
| TPT01-portugues-0009 | Fato × opinião | fundamental |
| TPT01-portugues-0010 | Coesão e coerência textual | intermediário |
| TPT01-portugues-0011 | Gramática | fundamental |
| TPT01-portugues-0012 | Sintaxe | intermediário |
| TPT01-portugues-0013 | Ortografia e acentuação | intermediário |
| TPT01-portugues-0014 | Concordância nominal | intermediário |
| TPT01-portugues-0015 | Regência verbal | intermediário |
| TPT01-portugues-0016 | Regência nominal | intermediário |
| TPT01-portugues-0017 | Crase (fundamentos) | fundamental |
| TPT01-portugues-0018 | Crase: casos obrigatórios | intermediário |
| TPT01-portugues-0019 | Crase: casos proibidos | intermediário |
| TPT01-portugues-0020 | Crase: casos facultativos | intermediário |
| TPT01-portugues-0021 | Crase: locuções | intermediário |
| TPT01-portugues-0022 | Semântica | intermediário |
| TPT01-portugues-0023 | Redação | intermediário |
| TPT01-portugues-0024 | Literatura | fundamental |

O prefixo `TPT01` e a numeração de 0001 a 0024 evitam colisão com as 250 fichas originais e com os ids das outras matérias (TF, TM, TB, TQ, TMF).

## Cuidados de precisão adotados

- **Interpretação de texto**: distinção entre assunto, tema e tese, entre ideia principal e secundária, entre explícito, pressuposto e subentendido, e entre inferência fundamentada e extrapolação; sem macetes superficiais.
- **Ortografia**: regras do Acordo Ortográfico em vigor (Decreto 6.583/2008), conferidas nas Bases do Anexo I; regras anteriores só aparecem como erro.
- **Regência e concordância**: a regência é associada ao sentido do verbo, e as listas são tratadas como ponto de partida, e não como regra universal; divergências entre gramáticas são sinalizadas.
- **Crase**: cinco fichas complementares, cada uma com um foco (fundamentos, obrigatórios, proibidos, facultativos, locuções), sem repetição; distinção entre crase e acento grave; pontos de divergência registrados.
- **Variação linguística**: a norma-padrão é apresentada como a variedade exigida em contextos formais, sem tratar as demais como erro.
- **Redação**: só aparece o que foi lido na página do Inep sobre a cartilha do Enem 2026; competências, notas e regras de anulação não foram inventadas. A redação escolar é diferenciada da redação oficial.
- **Literatura**: introdução sem pretensão de substituir o estudo de cada escola; exemplos originais e uma dedicatória de obra em domínio público, identificada.

## Validação

| Verificação | Resultado |
|---|---|
| Validador do pacote | 24 registros, 0 erros, 0 avisos |
| Validador do repositório | 24 registros, 0 erros, 0 avisos |
| Validação conjunta (11 arquivos, 262 registros) | 0 erros, 0 avisos nos dois validadores |
| Duplicidade (Jaccard de 4-gramas) | máximo 0,0094 contra as 250 originais; 0,0089 entre as cinco fichas de crase; 0,0025 contra as 238 fichas novas das outras matérias |

O script de produção monta o lote, roda os dois validadores e só faz commit se ambos retornarem 0 erros **e** 0 avisos. Ele bloqueia títulos de nível 4 e termos proibidos no corpo, e interrompe o commit se algum bloco obrigatório do manifesto estiver ausente.

## Referências

38 citações em 9 endereços distintos, 27 verificadas e 11 parciais:

- Presidência da República, Decreto nº 6.583/2008 (Acordo Ortográfico, Anexo I).
- Academia Brasileira de Letras, página do VOLP.
- Presidência da República, Manual de Redação (3ª ed., 2018).
- Tribunal de Justiça do Distrito Federal e dos Territórios, Manual de Redação Oficial (2ª ed., 2016).
- MEC, Portal do Professor, plano de aula sobre crase.
- UFSC, Semântica e Pragmática (McCleary e Viotti, 2009).
- Inep, página da cartilha da redação do Enem 2026.
- Inep, Matriz de Referência de Língua Portuguesa (Saeb), **parcial**.
- Biblioteca Nacional e Domínio Público, Memórias Póstumas de Brás Cubas, **parcial**.

Nível de verificação: "verificada" quer dizer que a página ou o PDF foi aberto e o conteúdo citado foi lido, e não que cada afirmação da ficha foi conferida linha a linha. A nota de cada referência diz o que foi lido.

## Pendências editoriais

Ver `pendencias_lote` no manifesto. Em síntese: revisão humana das 24 fichas; conferência com gramáticas de referência e com o VOLP palavra a palavra; leitura da cartilha do Enem 2026 em PDF; fontes abertas sobre pressuposto e subentendido e sobre coesão; pontos de divergência (*à distância*, cores compostas, regências nominais); e fonte de história da literatura.
