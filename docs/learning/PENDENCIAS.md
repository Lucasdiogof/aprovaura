# Pendências — Teoria e Trilhas

Estado desta entrega (branch `feat/learning-theory-and-trails`, nada mesclado, nada publicado).

## Bloqueadas por autorização
- Aplicar a migration `20270110000100_learning_theory_tracks.sql` em produção (`cesuqfgrtcitatxvokez`): preparada e testada localmente; **não aplicada**.
- Importar fichas e trilhas: só após a migration; todo conteúdo entra como não publicado. Ensaio local com o seed final (70 fichas, 14 trilhas, 187 etapas) feito e idempotente; ver `IMPORTACAO.md`. Falta apenas rodar no banco real (aprovação do dono) e decidir o destino das 73 fichas citadas pelas trilhas que ficaram fora do seed final.
- Publicar qualquer ficha/trilha para usuários; build/loja do app.

## Editoriais
- Nenhuma ficha está `aprovada` por humano. Há 70 fichas com revisão por IA e referências verificadas (`revisada_ia`), 89 aguardando revisão humana, 94 em rascunho (sem referência, curtas ou com parecer "ajustar"), 6 retidas pela verificação bibliográfica e 1 pela revisão por IA (lista individual em FICHAS_RETENCAO.md).
- A revisão de conteúdo por IA foi feita sem consulta web; a verificação bibliográfica (IA com web) corrigiu 44 e removeu 15 referências (páginas genéricas de banca), mas livros foram confirmados por catálogo, não pelo capítulo; sites que bloquearam acesso (IBGE, RAE, Cambridge) ficaram por busca. Nada disso substitui revisão humana. Pontos citados: Decreto 3.088/1999 revogado (trocado pelo 12.079/2024), OpenStax é CC BY-NC-SA (afeta reuso de texto), Kant 1784 só na Wikipedia, FIPS 180-4/186-5 a reconferir.
- 82 assuntos: 7 sem nenhuma ficha; a maioria dos 894 tópicos-folha não tem teoria. Não declarar cobertura completa.
- Traduções en/es: nenhuma ficha traduzida ainda.
- Ficha `L6-T-dir_consumidor-compl-01` retida (interpretação jurídica).
- Duplicidades temáticas apontadas na revisão (ex.: Bayes em Matemática e Estatística; Platão/Weber/Marx) para decisão humana.
- Trilhas: 14 definidas, todas rascunho; publicar só quando as etapas tiverem teoria aprovada e questões suficientes.

## Técnicas
- Etapas multi-tópico abrem prática em um tópico sorteado por vez.
- Escape `R\$` em moeda validado em teste de widget; renderização LaTeX validada em widget test, não em dispositivos reais.
- Validação visual com dados reais depende da migration; usar o harness `tool/learning_preview` (dados do seed, repositório fake).
