# Plano de expansão editorial — Teoria e Trilhas (AprovAura)

Versão 1 · 2026-12-10 · Base: inventário de 2026-12-10 (`RESUMO.md`, `INVENTARIO_*.csv`), leitura de 54 fichas não finais + varredura das 260, e os dados gerados por `tool/content/learning/expansao/plano_dados.py` (`plano_numeros.json`, `unidades_editoriais.csv`, `trilhas_propostas.csv`, `lotes/R0..R5.csv`). Painel: `tool/content/learning/expansao/painel.py` → `PAINEL.md`. Documentos irmãos: [RECUPERACAO_190.md](RECUPERACAO_190.md) (fichas existentes) e [PLANO_TRILHAS.md](PLANO_TRILHAS.md).

Este plano não publica nada, não altera `lib/`, `supabase/` nem o seed. Toda publicação depende de (a) migration aplicada em produção (bloqueada por autorização, `PENDENCIAS.md`) e (b) aprovação humana registrada.

## 1. Ponto de partida e metas

| | hoje | meta final (Onda 6) |
|---|---:|---:|
| matérias com ≥ 1 ficha / com ficha publicável / aprovada por humano | 75 / 36 / 0 | 82 / 82 / 82 |
| nós estudáveis (inventário) com alguma ficha | 196 / 917 (21%) | 895 / 917 (98%; os 22 restantes têm 0 questões) |
| fichas | 260 (70 publicáveis, 0 aprovadas) | ~876 aprovadas (224 recuperadas + ~652 novas) |
| fichas traduzidas en / es | 0 / 0 | 100% das publicadas |
| trilhas | 14 (0 publicáveis) | ~95 completas: 14 existentes + 65 por matéria + 16 multidisciplinares |
| matérias sem trilha (≥ 70% das unidades em alguma trilha) | 66 | 0 |

Achados que mudam o plano em relação ao inventário:
- As 89 fichas em "revisão humana" e as 94 em rascunho **nunca passaram pela revisão IA rodada 2 nem pela verificação bibliográfica** (só as 77 elegíveis passaram). Destravá-las começa por paridade de revisão, não pelo humano.
- As fichas existentes são curtas: mediana de **238 palavras** no seed final (1-2 min de leitura), 18 com < 200; 147 das 192 que sobrevivem sem reescrita têm < 300 palavras. Elas publicam como **v1 essencial** e entram em enriquecimento quando a onda da matéria chegar.
- 36 das 260 são fragmentação (31 complementos curtos que repetem a ficha do mesmo nó; 5 duplicatas/descartes).
- 721 "lacunas" ≠ 721 fichas: 362 folhas têm menos de 9 questões e quase sempre são sub-itens de um tema (ex.: 13 nós de Hidrografia do Brasil, 78 questões). Com a política de fusão (§4) as 917 viram **692 unidades editoriais**, que pedem **~595 fichas novas + 57 exemplos resolvidos**.

## 2. Princípios editoriais

1. **Ensinar para a prova, não resumir o edital.** Cada ficha explica o conceito, mostra como ele é cobrado e onde o aluno erra. Lista de tópicos não é ficha.
2. **Uma ficha = uma unidade de estudo de 4-8 minutos.** Nem fragmento de 70 palavras, nem apostila de 3.000.
3. **Catálogo é a única matriz.** Toda ficha e etapa aponta para `catalog_nodes.id` real (CONTRATOS, decisão 2). Nada de tópico inventado; problema de catálogo vira pendência de catálogo.
4. **Afirmação verificável ou não entra.** Cada afirmação factual, numérica ou normativa precisa de fonte verificável; o que não puder ser verificado sai.
5. **Autoria própria.** Paráfrase e exemplos originais; texto legal pode ser citado (domínio público); obra protegida, nunca.
6. **Aproveitar antes de escrever.** Recuperar/fundir as 260 antes de criar ficha no mesmo nó (RECUPERACAO_190.md).
7. **IA escreve e revisa; humano aprova.** `revisada_ia` nunca vira `aprovada` automaticamente; nada é publicado sem os gates do §5.
8. **Trilha só com teoria aprovada em todas as etapas de tópico** (proposta D3, §15).
9. **Três idiomas, uma fonte.** pt-BR é a fonte; en/es são traduções controladas (glossário, fórmulas intactas, legislação identificada como brasileira).
10. **Vigência é dado.** Toda ficha normativa tem data de conferência e data de revisão.

## 3. Definições

### 3.1 Tópico estudável (efetivo)

Um nó do catálogo é **estudável efetivo** se:
- é folha com ≥ 1 questão servível e não é nó-depósito ("Questões complementares", 23 nós), **ou**
- é não-folha com ≥ 10 questões servíveis próprias, **ou**
- já tem ficha mapeada.

Resultado: 917 (inventário) − 22 folhas com 0 questões (Países, Bandeiras, Rios de continentes, Oceania > Cidades...) = **895 efetivos**. Os 22 ficam fora até ganharem questões (são memorização de listas, não teoria).

### 3.2 Unidade editorial

Agrupamento de nós estudáveis que recebe ficha(s) em conjunto (regras no §4). Gerado em `unidades_editoriais.csv`: **692 unidades** (49 multi-nó cobrindo 293 nós); 494 lacunas, 51 parciais, 147 cobertas (após recuperação).

### 3.3 Ficha completa (padrão "completa")

Estrutura mínima (títulos `##` fixos para o lint):

| seção | obrigatório | conteúdo |
|---|---|---|
| `## Ideia central` | sim | 2-4 frases: o que é, para que serve, a frase que o aluno deve lembrar |
| desenvolvimento (2-5 seções `##`/`###`) | sim | conceitos, classificações, regras; 1 ideia por seção |
| `## Fórmulas` / `## Dispositivos-chave` | quando houver | LaTeX (§7) ou artigo citado com número e redação vigente |
| `## Exemplo resolvido` | sim (≥ 1; ≥ 2 em matérias de cálculo) | enunciado próprio, passo a passo, resposta e conferência |
| `## Erros comuns` | sim (≥ 3) | erro → por que atrai → como corrigir |
| `## Como cai na prova` | recomendado | padrões de cobrança por exame (ENEM/vestibular/banca), sem reproduzir questão |
| `## Em resumo` | sim | 3-6 bullets |
| referências | sim | ≥ 2, ≥ 1 primária ou didática com edição/capítulo (§6) |

Metadados obrigatórios: `level`, `read_minutes` (palavras/200), `categories`, `reference_date` (data de conferência), `expires_at` (normativas), `catalog_node_id`, `order_index`.

Extensão-alvo (palavras de prosa, sem fórmulas):

| tipo | fundamental | intermediário | avançado | limite (acima, dividir) |
|---|---|---|---|---|
| ficha | 450-700 | 600-950 | 800-1.200 | 1.400 |
| exemplo_resolvido (2-4 exemplos) | 300-500 | 400-700 | 500-800 | 900 |
| resumo (só "revisão de unidade") | 200-400 | 200-400 | 250-450 | 500 |
| erros_comuns (5-8 erros) | 250-450 | 250-500 | 300-550 | 600 |

**v1 essencial** (mínimo para publicar, válido só para fichas recuperadas): ficha ≥ 220 palavras com Ideia central, desenvolvimento, ≥ 1 exemplo ou caso, ≥ 2 erros comuns e referências verificadas. Recebe a etiqueta `enriquecer_v2` e é enriquecida na onda da matéria. Ficha **nova** já nasce no padrão completo.

Complementos (`resumo`, `erros_comuns`, `exemplo_resolvido`) como ficha separada só quando têm uso próprio e passam do mínimo da tabela; por padrão viram seção da ficha.

## 4. Política de fusão e divisão

Heurística (implementada em `plano_dados.py`; revisar caso a caso antes de escrever):

| regra | quando | exemplos reais |
|---|---|---|
| F1. Agrupar no pai | folha com < 9 questões próprias e pai com ≥ 2 filhos | Física > Cinemática (MU, aceleração, MUV, queda livre, lançamentos: 6-9 questões cada + 51 complementares) → 1-2 fichas; Geografia > Brasil > Hidrografia: 13 nós, 78 questões → 2 fichas; Química Orgânica > Funções orgânicas: 12 nós, 67 → 2; Biologia > Citologia > Organelas: 10 nós, 52 → 1 |
| F2. Nó-depósito não tem ficha | "Questões complementares" (23 nós) e similares | as questões contam para a unidade do pai |
| F3. Complemento curto vira seção | resumo/erros < 160 palavras, exemplo < 140, com ficha-mãe no nó | 31 casos, ex.: `L6-T-gestao_pessoas-compl-04` (87 palavras) → "Em resumo" de `gestao_pessoas-T03`; `L6-T-didatica-compl-05` (70) → "Erros comuns" de `didatica-T02` |
| F4. Duplicata do mesmo tema no mesmo nó | título/escopo equivalentes | `L2-gestao_lic-teo-03` ≡ `gestao_projetos-T02`; `L1-teo-006` ≡ `educacao_financeira-T02` |
| D1. Dividir por volume | unidade com ≥ 60 questões → 2 fichas; ≥ 150 → 3; ≥ 300 → 4; ≥ 500 → 5 | Física > Eletricidade (1 folha, 555 questões) → 5 (carga e campo; potencial; corrente e resistência; circuitos; potência e energia); Ondulatória (215) → 3; Magnetismo (206) → 3; Banco de dados > SQL (195) → 3 |
| D2. Dividir por diploma/escola | o nó junta normas ou correntes distintas | `Lei de Acesso à Informação e LGPD`: 1 ficha por lei (`legislacao_especifica-T02/T03` ficam separadas); PPP x gestão democrática |
| D3. Dividir por tamanho | ficha passaria de 1.400 palavras | cortar por subtema, nunca por "parte 1/parte 2" |
| X1. Mesmo conceito em duas matérias | LGPD em `seguranca_informacao` e `legislacao_especifica`; Bayes em Matemática e Estatística; Platão/Weber/Marx em fichas e complementos | 1 ficha canônica; segunda ficha só se o foco de prova difere e ≥ 60% do conteúdo é distinto (LGPD-TI: incidentes e segurança; LGPD-legislação: bases legais e direitos), com remissão cruzada |

Resultado: 917 estudáveis → 692 unidades → ~595 fichas novas (635 unidades pedem 1 ficha, 52 pedem 2, 4 pedem 3, 1 pede 5) + 57 exemplos resolvidos em unidades de cálculo com ≥ 40 questões.

Restrição técnica: `list_theory_sheets(p_catalog_node_id)` devolve fichas do nó e **descendentes**; ficha no pai **não aparece** no ícone de livro da folha (D1 em §15). A ficha agrupada aparece na aba Teoria da matéria e nas trilhas.

## 5. Qualidade, estados e gates

Estados (CONTRATOS): `rascunho` → `revisada_ia` → (`revisao_humana_pendente`) → `aprovada` (só humano) → publicada (`published=true`) → `aposentada`.

### Gate 0 — Lint automático (rascunho → candidato a IA r2)

Checklist objetivo (script; falha = volta ao autor):
- [ ] `catalog_node_id` existe e `subject` = matéria do nó;
- [ ] palavras dentro da faixa do tipo/nível (§3.3); `read_minutes` coerente;
- [ ] seções obrigatórias presentes (regex dos `##`);
- [ ] sem meta-texto (regex de `merge_reviews.py` + "Progressão:", "Conexões", ids `materia.topico`);
- [ ] sem HTML; links só `https`; imagens só do bucket de conteúdo;
- [ ] LaTeX válido e nenhuma fórmula em texto plano (§7);
- [ ] ≥ 2 referências, ≥ 1 não-fraca (não só programa de banca/edital), cada uma com URL https ou ISBN/edição;
- [ ] normativa ⇒ `expires_at` e `reference_date` preenchidos;
- [ ] similaridade < 0,85 com outra ficha do mesmo nó/tipo; < 0,6 com ficha de outra matéria (senão aplicar X1);
- [ ] nenhuma sequência ≥ 12 palavras idêntica a texto de referência disponível (quando houver texto; leis excluídas).

### Gate 1 — Revisão IA rodada 2 + bibliografia (→ `revisada_ia`)

- [ ] parecer `aprovado` ou `corrigir` aplicado (`merge_reviews.py`); `reter` volta;
- [ ] contas de todo exemplo recalculadas por script (Python/sympy quando houver);
- [ ] cada afirmação normativa ligada a artigo; `verificar_fonte` zerado ou explicitamente respondido;
- [ ] verificação bibliográfica com web (`apply_refs.py`): `ficha_ok=true`, veredito por referência, evidência registrada;
- [ ] revisor IA é outra instância, sem acesso ao prompt do autor.

### Gate 2 — Revisão humana (→ `aprovada`)

Checklist por ficha (≤ 15 min não normativa; ≤ 25 min normativa):
1. [ ] Conceitos corretos e sem simplificação que vire erro.
2. [ ] Nível e foco adequados ao exame das categorias marcadas.
3. [ ] Exemplo resolvido correto e reproduzível.
4. [ ] Erros comuns reais (não espantalhos) e com correção.
5. [ ] Referências abrem e sustentam o que a ficha diz (amostra de 2).
6. [ ] Normativa: redação vigente conferida no Planalto/fonte oficial nesta data (atualiza `reference_date`).
7. [ ] Sem cópia reconhecível de material protegido.
8. [ ] LaTeX e tabelas renderizados no preview (`tool/learning_preview`).
9. [ ] Português claro, sem meta-texto, sem jargão interno.
10. [ ] Título e nó corretos; categoria certa.

Registro: `admin_set_theory_review` (revisor, data, decisão, notas). Rejeição volta a `rascunho` com motivo.

### Gate 3 — Publicação

- [ ] migration em produção; importação em dry-run sem erro (`import_theory.py`, `apply_to_db.py`);
- [ ] só `aprovada` vira `published=true` (hoje o contrato também aceita `revisada_ia`: ver D2);
- [ ] smoke pós-import: `get_theory_sheet` de 5 fichas do lote em pt/en/es.

### Checklist por trilha (→ publicada)

- [ ] toda etapa de tópico (`mixed`) com ≥ 1 ficha `aprovada` publicada (nenhuma etapa "só prática" — D3);
- [ ] cada etapa com questões servíveis ≥ `practice_target`, aviso se < 2× (risco de esgotar o banco);
- [ ] avaliação final com ≥ 30 questões disponíveis no conjunto;
- [ ] ordem do básico ao avançado; revisão a cada 4 tópicos; objetivos mensuráveis (verbo + conteúdo);
- [ ] título, descrição, objetivos e etapas traduzidos en/es (`trails/traducoes.py`);
- [ ] `trails/validate.py` sem erro; `matriz.py` atualizado;
- [ ] revisão humana da trilha (30-45 min): sequência, carga, pré-requisitos, fichas certas.

### Auditoria por amostragem

- Auditor IA independente refaz Gate 1 em 10% das fichas aprovadas de cada lote.
- Dono audita 5% por onda (mínimo 5 fichas) com o checklist humano.
- Erro material em > 5% da amostra ⇒ o lote volta inteiro para o Gate 1.

## 6. Política de referências

Aceitas, em ordem de preferência:
1. **Fonte normativa primária**: Planalto (compilado), DOU, LexML, Câmara/Senado; súmulas e teses do STF/STJ/TST/TSE (site oficial); tratados (ONU/OEA, Decreto de promulgação). Sempre com artigo/parágrafo e data de conferência.
2. **Documento técnico oficial**: INEP (matriz, cartilha da redação do ano), BNCC, IBGE, BCB, Tesouro/MCASP, TCU, CGU, NIST, RFC, Manual de Redação da Presidência (edição citada). Normas ISO/ABNT só pelo título e número, nunca o conteúdo pago.
3. **Livro didático/manual consagrado** com autor, título, edição, editora, ano e capítulo; verificado por catálogo (ISBN) — hoje 54 referências do seed final não têm URL e livros foram confirmados por catálogo, não por capítulo.
4. **Recurso educacional aberto** com licença conferida por obra (OpenStax: maioria CC BY; algumas CC BY-NC-SA — só citar, não reaproveitar texto; ver PENDENCIAS.md); Stanford Encyclopedia of Philosophy (citar, não copiar).
5. **Artigo científico/obra de referência** com DOI.

Não aceitas como fonte única: programa de banca/edital (aceito só como "evidência de cobrança"), Wikipédia, blogs, cursinhos, apostilas, bancos de questões, vídeo, saída de IA. Hoje 20 das 190 e várias do seed final se apoiavam só em "conteúdos programáticos de bancas".

Verificação: agente com web confere (a) URL responde e é a obra citada, (b) a obra sustenta a afirmação (trecho/página quando possível), (c) edição vigente; registra veredito e evidência no formato de `review/refs_out_*.json`. Bloqueio de site (IBGE, RAE, Cambridge já bloquearam) ⇒ marcar `verificado_por_busca` e exigir conferência humana daquela referência.

Direitos autorais:
- Nunca copiar: texto de livros, apostilas e cursinhos; enunciados de questões de banca (nem adaptados de perto); figuras, tabelas e esquemas de terceiros; letras de música; trechos longos de obras literárias protegidas.
- Pode: texto de lei e ato oficial (Lei 9.610/1998, art. 8º, IV); obra em domínio público (ex.: Camões, Machado, Pessoa — este em domínio público no Brasil desde 2006), com edição citada; citação curta com autoria para crítica/estudo (art. 46, III), no máximo 1 por ficha e < 25 palavras.
- Exemplos e exercícios sempre originais; dados numéricos de fontes oficiais com fonte e data.

Vigência:

| classe | exemplos | `expires_at` | ação no vencimento |
|---|---|---|---|
| volátil | valores, alíquotas, tabelas, prazos alterados com frequência, piso de saúde, salário mínimo | `reference_date` + 90 dias | reconferir |
| norma | leis, decretos, súmulas | + 365 dias (política atual) | reconferir e reassinar |
| atualidades | dados e fatos recentes | + 180 dias | reconferir ou aposentar |
| estável | conceitos, ciências, história | sem `expires_at` | revisão a cada 3 anos |

Além do prazo: vigilância trimestral de "legislação recente" (Planalto) com busca automática das leis citadas nas fichas (regex de `NORM_RE`), marcando fichas afetadas como `revisao_humana_pendente`. Casos já abertos: Lei 15.190/2025 (licenciamento: vigência e vetos), LC 141 x EC 86/95/LC 200 (piso da União), Decreto 3.088/1999 revogado → 12.079/2024.

## 7. Padrão LaTeX

Regras de escrita (Markdown restrito + `flutter_math_fork`, sem HTML):
- inline `$...$`; bloco `$$...$$` sozinho na linha; nunca fórmula em título;
- vírgula decimal dentro da fórmula como `{,}` (`3{,}14`); milhar com `\,` (`1\,000`) ou sem separador;
- `%` → `\%`; moeda fora da fórmula como `R\$` (escape validado no widget test), dentro como `\text{R\$}`;
- produto `\cdot` (letras) e `\times` (números); nunca `x` como multiplicação nem `.` solto;
- funções `\sin, \log, \ln, \max`; raiz `\sqrt{}` / `\sqrt[n]{}`; fração `\frac{}{}`; vetores `\vec{v}`; probabilidade condicional `P(A \mid B)`;
- unidades: `\,\text{m/s}`, `\,\text{mol/L}`; identificadores de mais de uma letra em `\mathrm{}` (`\mathrm{CPI}`, `\mathrm{VPL}`);
- química: sem `\ce` (não suportado); usar `\mathrm{H_2O}`, `\rightarrow`, `\rightleftharpoons`, cargas `\mathrm{Fe^{3+}}`;
- intervalos: notação brasileira `[a, b[` evitada; usar `[a, b)` com nota ou desigualdade;
- alinhamento: `\begin{aligned}...\end{aligned}` dentro de `$$`; matrizes `pmatrix`;
- sem Unicode matemático (², ₂, √, ≤) dentro de `$`: converter para comandos.

Casos de borda: `$` de dólar no texto (`US\$`); texto com `R$ 10` e fórmula na mesma linha; `*` de Markdown dentro de fórmula; `|` dentro de tabela GFM (usar `\vert`); fórmulas em negrito; expressões com palavras em português (`\text{}`); fórmulas longas (> 90 caracteres) que hoje o conversor ignora.

Conversão do legado: estender o `to_latex` de `build_theory_seed.py` (hoje só converte fórmulas **em negrito** e só em 10 matérias) para qualquer linha que case `PLAIN_FORMULA` (em `plano_dados.py`) em todas as matérias, com revisão humana da diferença. Hoje há 15 fichas com fórmula em texto plano (12 das 190 + 3 do seed final, ex.: `Ec = m v^2 / 2`).

Validação automática (Gate 0):
1. delimitadores `$`/`$$` balanceados por linha/bloco e `{}`/`()` balanceados;
2. nenhum caractere não-ASCII dentro de `$` fora de `\text{}`;
3. **parse real**: gerar um teste Dart temporário que passa toda fórmula do lote pelo parser do `flutter_math_fork` (mesmo pacote do app) e falha no primeiro erro — o harness `tool/learning_preview` já renderiza fichas;
4. nenhuma fórmula em texto plano (regex `PLAIN_FORMULA`) nas fichas da matéria;
5. traduções: multiconjunto de fórmulas idêntico ao pt-BR (após normalizar separador decimal no en).

## 8. Padrão de tradução EN/ES

Pipeline (por lote, só depois de `aprovada` em pt-BR, para não traduzir duas vezes):
1. **Glossário por matéria** (`tool/content/learning/glossario/<materia>.csv`: termo_pt, en, es, nota, fonte) criado na primeira onda da matéria (~30-80 termos) e revisado por humano fluente (~20 min/matéria).
2. Agente tradutor EN e agente tradutor ES (instâncias separadas), com glossário e regras:
   - fórmulas, números de artigos, URLs e referências **não** mudam (referências ficam no original);
   - legislação e instituições brasileiras ficam no nome original + glosa na primeira menção: "Lei 8.112/1990 (Brazilian federal civil servants statute)", "STF (Supremo Tribunal Federal, Brazil's supreme court)"; seção normativa abre com "Brazilian law:" / "Derecho brasileño:";
   - exames citados como brasileiros: "ENEM (Brazil's national high-school exam)";
   - decimal: EN com ponto (converter números do texto e das fórmulas, conferindo valor); ES mantém vírgula, como no original (decisão D5);
   - título e corpo juntos (contrato: tradução pela metade não existe).
3. **Checagem automática**: mesmo número de seções; fórmulas idênticas (§7.5); razão de tamanho 0,8-1,35; termos do glossário aplicados; sem resíduo de português (lista de palavras funcionais); referências intactas.
4. **Back-translation** por um terceiro agente em 100% das fichas jurídicas e 20% das demais, comparando sentido com o pt-BR.
5. **Revisão humana fluente** por amostra: as 10 primeiras de cada matéria e 20% das demais; 100% em Direito nas 3 primeiras ondas jurídicas.
6. Estado de tradução separado do pt-BR (`theory_sheet_translations` com `review_state`); o app já faz fallback para pt-BR com aviso.

Meta: tradução publicada até 2 semanas depois do pt-BR da mesma onda.

## 9. Esforço e capacidade

Premissas (estimativas, a recalibrar após a Onda 0 com tempos reais):

| atividade | agente (fichas/dia por agente) | custo relativo de IA | humano (min/ficha) |
|---|---:|---:|---:|
| autoria pt-BR (ficha completa, com referências e LaTeX) | 20-30 | 1,0 | — |
| lint automático | ilimitado | ~0 | — |
| revisão IA r2 | 40-60 | 0,3 | — |
| verificação bibliográfica com web | 25-40 | 0,5 | — |
| tradução (por idioma) | 50-80 | 0,3 | — |
| back-translation | 60-100 | 0,2 | — |
| revisão humana não normativa | — | — | 12-15 |
| revisão humana normativa (com vigência) | — | — | 20-25 |
| re-revisão de alvo de fusão / enriquecimento v2 | — | — | 8-10 |
| revisão humana de tradução (amostra 20%) | — | — | 5-6 por ficha amostrada |
| revisão humana de trilha | — | — | 30-45 por trilha |

Carga humana total estimada: recuperação ~65-70 h; fichas novas ~652 × ~16 min ≈ 175 h; enriquecimento v2 ~172 × 8 min ≈ 23 h; glossários ~27 h; tradução por amostra ~35 h; trilhas ~81 novas/estendidas × 40 min ≈ 55 h. **Total ≈ 380-400 h (incerteza ±30%).**

A IA não é o gargalo: 3 agentes de autoria em paralelo produzem as ~652 fichas em ~10 dias úteis. O gargalo é revisão humana. Regra de fluxo: **autoria no máximo 1,5× à frente da capacidade de revisão humana** (fila de "revisada_ia" ≤ 2 semanas), para não acumular rascunho que envelhece (vigência) e não gastar autoria em fichas que voltarão.

Cenários de calendário:
- A — só o dono, ~6 h/semana: ~65 semanas.
- **B — dono 6 h + 2 revisores de área 8 h cada ≈ 22 h/semana: ~18-20 semanas (premissa das ondas abaixo).**
- C — B + revisor jurídico 10 h + revisor de idiomas 8 h ≈ 40 h/semana: ~10-11 semanas.

Revisão jurídica é ~35% da carga (68 fichas do R4 + Direito novo); sem revisor jurídico a Onda 0 sozinha leva ~6 semanas no cenário A.

## 10. Priorização

Ordem por **questões servíveis × % de lacuna** (score do inventário) cruzada com o exame:
- ENEM/vestibular concentram 56% das questões (física 1.735, matemática 1.274, biologia 1.049, geografia 1.023, química 801...) e as maiores lacunas (física 36/37, biologia 74/75, geografia 120/121 estudáveis sem ficha). São as Ondas 2-4.
- Concursos têm 39 matérias com ~100 questões cada e catálogo raso (3-10 nós): poucas fichas por matéria, muita norma (revisão jurídica). Núcleo comum (português, RLM, informática, constitucional, administrativo, AFO, licitações, contabilidade, TI) vem antes das carreiras específicas.
- Destravar o que já existe vem antes de tudo (Ondas 0-1): custo humano baixo por ficha e 2-5 trilhas quase prontas.
- As 7 matérias sem ficha recebem **1 ficha-âncora** cada na Onda 1 (meta 82/82 cedo), e o resto na Onda 6.

## 11. Fases, marcos e ondas

Contagens supõem aprovação humana de tudo que entra na onda (taxa de devolução desconhecida; reservar 10-15%). Semanas no cenário B; ondas se sobrepõem (autoria da próxima corre durante a revisão da atual).

| onda | semanas | escopo | fichas novas / recuperadas | fichas aprovadas (acum.) | estudáveis cobertos (acum., de 917) | matérias com ficha aprovada | trilhas completas (acum.) | humano |
|---|---|---|---|---:|---:|---:|---:|---:|
| 0 | 1-3 | R5 (estrutura) → R0 (70) + R4 (87 = as 89 de revisão humana − 2 fundidas) | 157 rec. | 157 | 142 | 69 | 1 | ~50 h |
| 1 | 3-6 | R1 (6), R2 (26), R3 (32), 7 fichas-âncora; montar 11 trilhas compactas de matérias já cobertas | 67 rec. + 7 | 231 | ~217 | **82** | 16 | ~28 h |
| 2 | 5-10 | Exatas e Natureza (física, matemática, química, biologia, estatística, mat. financeira) | 134 + 51 exemplos | 416 | ~418 | 82 | 26 | ~49 h |
| 3 | 9-13 | Linguagens e Humanas núcleo (geografia, história, português, redação, inglês, espanhol, literatura) | 129 | 545 | ~616 | 82 | 36 | ~40 h |
| 4 | 12-15 | ENEM complementar (sociologia, filosofia, artes, ed. física, atualidades, política comparada) | 83 | 628 | ~682 | 82 | 44 | ~27 h |
| 5 | 14-18 | Concursos núcleo + educação (25 matérias) | 94 + 2 | 724 | ~767 | 82 | 67 | ~50 h |
| 6 | 17-22 | Carreiras e demais (38 matérias: direito, contábil, gestão...) | 152 + 4 (−7 âncoras já feitas) | ~876 | 895 | 82 | 95 | ~87 h |
| 7 | contínua | enriquecimento v2 restante, 2ª trilha das matérias grandes, vigência, tradução atrasada | — | — | — | — | — | ~2-4 h/sem |

Tradução: ~62 h distribuídas (glossário na 1ª onda da matéria, amostra 20%); meta de defasagem ≤ 2 semanas.

Marcos:
- **M0** (antes da Onda 0, depende do dono): migration aplicada; fluxo `admin_set_theory_review` usável; D1-D6 decididas.
- **M1** (fim Onda 0): 157 fichas aprovadas, 69 matérias; `saude-sus-fundamentos` publicada.
- **M2** (fim Onda 1): 82/82 matérias com ficha aprovada; 16 trilhas completas.
- **M3** (fim Onda 2): ENEM Exatas/Natureza com trilhas (`fisica-enem`, `quimica-enem`, `biologia-enem`, `matematica-enem`, `enem-ciencias-natureza`...).
- **M4** (fim Onda 4): ENEM completo (4 áreas + redação) e 3 vestibulares-tipo.
- **M5** (fim Onda 5): concursos núcleo; `concursos-administrativos-geral` completa.
- **M6** (fim Onda 6): 895/917 estudáveis; todas as 82 matérias com trilha; 16 multidisciplinares.

Composição das ondas (matérias): Onda 5 = dir_constitucional, dir_administrativo, raciocinio_logico, informatica, banco_dados, logica_programacao, contabilidade_geral, adm_geral, licitacoes_contratos, afo, contabilidade_publica, redes, seguranca_informacao, pedagogia, legislacao_educacional, arquivologia, etica_servico_publico, redacao_oficial, conhecimentos_bancarios, engenharia_software, sistemas_operacionais, didatica, gestao_escolar, psicologia_educacao, educacao_inclusiva. Onda 6 = as outras 38 (inclui criminologia, dir_financeiro, dir_militar, marketing, psicologia, etica_empresarial — com âncora feita na Onda 1). Por matéria: `plano_numeros.json → por_materia`.

## 12. Trilhas (modelo)

Modelo padrão por matéria: abertura (etapa `mixed` do primeiro tópico) → tópicos `mixed` (teoria + prática) do básico ao avançado → `review` a cada 4 tópicos → `assessment` final. 6-14 tópicos, 8-19 etapas, 2-10 h. Prática: alvo 15/10/8 conforme questões (≥ 40/≥ 20/menos); unidades com < 9 questões viram etapa multi-nó (`learning_track_step_nodes`). Trilha compacta (matérias com 2-3 unidades): 4-5 etapas (D4). Multidisciplinares: 10-20 etapas, seleção inicial pelas unidades de maior volume, revisada pedagogicamente. Detalhes, as 14 existentes e o catálogo completo: [PLANO_TRILHAS.md](PLANO_TRILHAS.md).

## 13. Métricas e painel

`tool/content/learning/expansao/painel.py` gera `PAINEL.md` (reprodutível: mesma entrada, mesmo arquivo) com:
- matérias com ficha (qualquer / publicável / aprovada por humano);
- nós estudáveis cobertos (qualquer / publicável) e % por matéria;
- fichas por estado; % aprovadas por humano; % traduzidas en, es (por matéria);
- andamento dos lotes R0-R5 (publicáveis e aprovadas por lote, perfis de revisor);
- trilhas existentes: etapas com teoria, questões insuficientes, publicável (mínimo) e completa;
- trilhas propostas (etapas, fichas-alvo, minutos);
- unidades em lacuna e fichas novas previstas por matéria.

Rotina após cada lote: `build_theory_seed.py --offline` → `merge_reviews.py` → `apply_refs.py` → `expansao/build_inventory.py --offline` → `expansao/plano_dados.py` (sem `--lotes`: os lotes ficam congelados) → `expansao/painel.py`. Métricas a acrescentar quando houver dados: tempo médio de revisão humana, taxa de devolução por lote/agente, fichas vencendo em 30 dias, defasagem de tradução.

## 14. Trabalho paralelo com agentes

Papéis (entrada → saída):

| papel | entrada | saída |
|---|---|---|
| Planejador de lote | `unidades_editoriais.csv`, RECUPERACAO/lotes | manifesto do lote (unidades, nós, nº de fichas, tipo, nível, categorias, fontes sugeridas) |
| Autor pt-BR | manifesto + modelo §3.3 + 5 questões de amostra por nó (só para calibrar foco; nunca copiar) | JSONL em `tool/content/batches/lote-NNNN/autoria/<area>_teoria.jsonl` (formato atual, reaproveita `build_theory_seed.py`) |
| Fusor (recuperação) | R5.csv + ficha-alvo | nova versão do alvo com `supersedes` |
| Lint | JSONL | relatório Gate 0 |
| Revisor IA r2 | `review/in_<lote>.json` | `review/out_<lote>.json` |
| Verificador bibliográfico | `refs_in_<lote>.json` | `refs_out_<lote>.json` com evidência |
| Tradutor EN / ES + back-translation | ficha aprovada + glossário | traduções + relatório de checagem |
| Montador de trilhas | trilhas_propostas.csv + inventário | `trails_spec.py`/`trails_meta.py`/`traducoes.py` atualizados, `validate.py` ok |
| Auditor por amostragem | 10% das aprovadas | relatório de divergência |
| Humanos | fila `revisada_ia` | `aprovada`/devolvida (revisor de área, jurídico, idiomas; dono aprova publicação) |

Lotes: 10-15 fichas, uma matéria (ou área pequena) por lote, numeração contínua (`lote-0007` em diante; existem 0001, 0002, 0005, 0006). `source_id` = `L<lote>-<materia>-<unidade8>-T<nn>`; `slug` derivado do título (estável depois de publicado, para não perder progresso).

Controle de colisão: arquivo de reserva `tool/content/learning/expansao/reservas.csv` (unidade, lote, agente, status, data); um agente só escreve nas unidades reservadas e só na pasta do seu lote; scripts de consolidação (`build_theory_seed`, `merge_reviews`, `apply_refs`, `build_inventory`, `trails/build`) rodam por **um** integrador, em série. Sem worktrees (regra do projeto: travaram o IDE); paralelismo é por pasta de lote no mesmo checkout. Commit só com autorização do dono.

## 15. Riscos e mitigação

| risco | impacto | mitigação |
|---|---|---|
| Revisão humana insuficiente (gargalo de ~390 h) | ondas atrasam; fila de `revisada_ia` envelhece | cenário B/C; autoria ≤ 1,5× a revisão; priorizar por score; v1 essencial para recuperadas |
| Alucinação (fato, número, artigo inexistente) | erro ensinado ao aluno | Gate 1 com web e recálculo; revisor IA separado; auditoria 10%/5%; erro > 5% devolve lote |
| Vigência (lei muda depois da aprovação) | conteúdo jurídico errado | `reference_date`/`expires_at` por classe; vigilância trimestral; 35 fichas já com afirmações a conferir |
| Cópia de material protegido | risco jurídico e de loja | política §6; checagem de n-gramas; exemplos originais; não usar questão de banca como texto |
| Referências fracas ou não verificáveis | credibilidade | proibição de fonte única de banca/edital; verificação com evidência |
| Fragmentação/repetição | experiência pobre, retrabalho | §4; similaridade no Gate 0; complementos como seção |
| Tradução incorreta de termo jurídico/técnico | aluno estrangeiro confuso | glossário, back-translation 100% em Direito, nome original + glosa |
| LaTeX que não renderiza em dispositivo | ficha quebrada | parse real com `flutter_math_fork`; preview; teste em dispositivo por amostra (hoje só widget test) |
| Catálogo com nós-depósito/desequilibrados (Eletricidade 555 questões numa folha; "Conteúdos avançados") | fichas genéricas | regras D1/F2; pendência de catálogo para o dono (subdividir nós grandes) |
| Colisão entre agentes | perda de trabalho | reservas por unidade; integrador único |
| Custo de IA | gasto | autoria 1×, revisão 0,3×, refs 0,5×, tradução 0,6× por ficha; ~2,7 unidades/ficha; lote pequeno evita retrabalho em massa |

## 16. Decisões pendentes do dono

- **D1** Ficha agrupada em nó-pai não aparece no ícone de livro da folha (`list_theory_sheets` só desce). Opções: aceitar (aparece na matéria e na trilha) **ou** migration futura com fallback para ancestral. Recomendo aceitar agora e decidir depois de medir uso.
- **D2** CONTRATOS (decisão 4) permite publicar `revisada_ia`; este plano exige `aprovada`. Recomendo alinhar o importador para publicar só `aprovada`.
- **D3** Trilha só publica completa (100% das etapas de tópico com teoria), mais restrito que `TRILHAS_STATUS.md` (que tolera etapa "só prática"). Recomendo 100%.
- **D4** Trilha compacta (4-5 etapas) para matérias com 2-3 unidades; `validate.py` hoje exige ≥ 6 etapas.
- **D5** Separador decimal no espanhol (vírgula, como o original, ou ponto).
- **D6** Revisores humanos: quem, quantas horas, e se haverá revisor jurídico e de idiomas (define cenário A/B/C).
