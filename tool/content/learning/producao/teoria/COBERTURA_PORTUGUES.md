# Cobertura teórica de Português

Estado em 12/12/2026, na branch `feat/conteudo-teorico-portugues` (base `feat/learning-platform-infra`, 26dd0f5).

## Resumo

- Temas estudáveis de Português no catálogo: **25**.
- Antes: **1** com ficha (Concordância verbal, `L2-linguagens_ex-teo-01`).
- Depois do lote T-portugues-01: **25 de 25** com ao menos uma ficha (24 novas, em estado rascunho, mais a original).
- Questões associadas aos 24 nós do lote: 290. Mais 11 no nó de Concordância verbal, 2 no nó-pai Interpretação de texto e 4 em Questões complementares (nó sem ficha).
- Nenhuma das 24 fichas foi revisada por pessoa; todas estão com `review_state = rascunho`, `requires_human_review = true` e `published = false`.

## Fichas do lote

| source_id | Nó | Questões | Dificuldade dominante | Nível da ficha | Categorias | Leitura |
|---|---|---|---|---|---|---|
| TPT01-portugues-0001 | Interpretação de texto › Compreensão textual | 14 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0002 | Interpretação de texto › Tema e assunto | 14 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0003 | Interpretação de texto › Ideia principal | 15 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0004 | Interpretação de texto › Informações explícitas | 15 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0005 | Interpretação de texto › Informações implícitas | 8 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0006 | Interpretação de texto › Inferência | 11 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0007 | Interpretação de texto › Intenção do autor | 7 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0008 | Interpretação de texto › Argumentação | 9 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0009 | Interpretação de texto › Fato × opinião | 8 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0010 | Interpretação de texto › Coesão e coerência textual | 10 | medio | intermediario | concurso, enem, vestibular | 6 min |
| TPT01-portugues-0011 | Gramática | 24 | medio | fundamental | concurso, enem, vestibular | 6 min |
| TPT01-portugues-0012 | Sintaxe | 22 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0013 | Ortografia e acentuação | 16 | medio | intermediario | concurso, enem, vestibular | 6 min |
| TPT01-portugues-0014 | Concordância e regência › Concordância nominal | 13 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0015 | Concordância e regência › Regência verbal | 11 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0016 | Concordância e regência › Regência nominal | 8 | medio | intermediario | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0017 | Concordância e regência › Crase | 4 | medio | fundamental | concurso, enem, vestibular | 5 min |
| TPT01-portugues-0018 | Concordância e regência › Crase › Casos obrigatórios | 6 | medio | intermediario | concurso, vestibular | 5 min |
| TPT01-portugues-0019 | Concordância e regência › Crase › Casos proibidos | 7 | facil | intermediario | concurso, vestibular | 5 min |
| TPT01-portugues-0020 | Concordância e regência › Crase › Casos facultativos | 6 | facil | intermediario | concurso, vestibular | 5 min |
| TPT01-portugues-0021 | Concordância e regência › Crase › Locuções | 6 | facil | intermediario | concurso, vestibular | 5 min |
| TPT01-portugues-0022 | Semântica | 24 | medio | intermediario | concurso, enem, vestibular | 6 min |
| TPT01-portugues-0023 | Redação | 16 | medio | intermediario | concurso, enem, vestibular | 6 min |
| TPT01-portugues-0024 | Literatura | 16 | medio | fundamental | concurso, enem, vestibular | 6 min |

## Temas já cobertos antes do lote

| Tema | Ficha | Observação |
|---|---|---|
| Concordância verbal | L2-linguagens_ex-teo-01 | Não reproduzida; a ficha de Concordância nominal trata só de nomes |

## Fichas de outras matérias que tocam em temas vizinhos

| Ficha | Matéria | Relação |
|---|---|---|
| L5-0005-redacao-prod-T01, T02, T03 | Redação | Competências do Enem, proposta de intervenção e tipos de argumento e falácias: não repetidas; a ficha de Redação de Português trata do processo de escrita |
| L6-0006-literatura-teoria-T01 a T03 e L6-T-literatura-compl-01 a 05 | Literatura | Figuras de linguagem, Barroco, Semana de Arte Moderna, escansão, Fernando Pessoa, Arcadismo, Naturalismo e Quinhentismo: aparecem só como entradas do panorama |
| L2-educ_redoficial-teo-03 | Redação oficial | A ficha de Redação cita a diferença entre texto escolar e redação oficial, sem ensinar a redação oficial |

## Nós sem ficha própria

| Nó | Motivo |
|---|---|
| Interpretação de texto (nó-pai) | `alvo_fichas = 0` no lote congelado; conteúdo distribuído entre os dez filhos |
| Concordância e regência (nó-pai) | Idem; conteúdo nos filhos |
| Questões complementares (filho de Crase) | Nó de questões complementares, sem tema próprio; a crase está coberta pelas cinco fichas |

## Validação

Os dois validadores retornaram 0 erros e 0 avisos para as 24 fichas e para o conjunto de 262 registros (as 24 de Português mais as 238 produzidas nas outras matérias, com as correções de Matemática). Ver `MANIFESTO_T-portugues-01.json`.
