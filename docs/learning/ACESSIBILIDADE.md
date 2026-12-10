# Acessibilidade — Teoria e Trilhas

Auditoria de 10/12/2026 (branch `feat/learning-theory-and-trails`). Escopo:
`lib/features/learning/presentation/**` e `lib/features/learning/l10n/*`.
Testes: `test/features/learning/presentation/accessibility_test.dart`
(+ ajuste em `theory/theory_ui_test.dart`).

## Checklist e resultado

| # | Item | Resultado | Evidência |
|---|------|-----------|-----------|
| 1 | Abas Questões/Teoria/Trilhas: botão + selecionada + rótulo + ação de toque | Corrigido | teste "abas: botão, selecionada…" (`semantics.tap` troca a aba) |
| 2 | Cartão de ficha: título, tipo, tempo, lida/favorita num rótulo; ativável pelo leitor | Corrigido | teste "ficha: título, tipo…" |
| 3 | Cartão de trilha: progresso, matérias, selecionada, ação de toque | Corrigido | teste "trilha: progresso…" |
| 4 | Etapas da jornada: estado em texto; ícones decorativos fora da árvore | OK (já estava) / reforçado | teste "jornada: estado em texto…" |
| 5 | Cabeçalhos (título da trilha, seções, Teoria/Prática da etapa, títulos de vazio/erro) | Corrigido | mesmo teste (`isHeader`) |
| 6 | Fórmulas com rótulo textual | Corrigido | "Fórmula: x índice v igual a menos b sobre 2a"; teste "TeX falado nos três idiomas" |
| 7 | Progresso de leitura não verboso | Corrigido | rótulo em passos de 10%, sem `value` da barra; teste "progresso de leitura…" |
| 8 | Marcar estudada / favoritar / concluir teoria anunciados | Corrigido | `SemanticsService.sendAnnouncement`; testes com `takeAnnouncements` |
| 9 | Fonte 1.0/1.5/2.0/3.0 em 360 px e 800 px, sem overflow | Corrigido | matriz de 8 testes cobrindo abas, lista, leitor (com tabela e fórmulas), trilhas, detalhe, folha da etapa e Home |
| 10 | Abas: rótulo inteiro numa linha (encolhe só o necessário), alvo >= 48 dp | Corrigido (11/12) | mesmo teste (altura >= 48, `maxLines: 1` + `FittedBox.scaleDown`, sem reticências); captura 33 |
| 11 | Tabelas e fórmulas largas rolam | Corrigido | teste "fonte 2.0: tabela rola na horizontal" |
| 12 | Ordem de Tab lógica, Enter/Espaço ativam | OK / corrigido | testes "abas: Tab foca…" e "lista de trilhas: ordem de Tab…" |
| 13 | Setas esquerda/direita nas abas | Implementado | teste "abas: Tab foca…" |
| 14 | Foco visível em abas e cartões | Implementado | contorno de 2 px (`LearningFocusRing`); mesmo teste |
| 15 | Menu de ações do leitor por teclado | OK (padrão Material) | teste "menu de ações do leitor…" |
| 16 | Esc fecha a folha da etapa e o foco volta à etapa | OK (padrão do bottom sheet) | teste "folha da etapa: Enter abre, Esc fecha…" |
| 17 | Contraste claro/escuro | Corrigido onde falhava | tabela abaixo; teste "contraste WCAG" |
| 18 | Movimento reduzido | OK no escopo, com ressalvas | teste "movimento reduzido…"; ver pendências |

## O que foi corrigido

- **Ação de toque perdida no leitor de tela.** `Semantics(excludeSemantics: true)`
  descarta o toque do `InkWell` filho; abas, cartão de ficha e cartão "Explorar
  trilhas" da Home não eram ativáveis por TalkBack/VoiceOver. Agora passam
  `onTap` ao `Semantics` (cartões de trilha/etapa já passavam).
- **Abas** (`SubjectSectionTabs`, API pública mantida): rótulo numa linha,
  encolhido só o necessário (`FittedBox.scaleDown`) — antes quebrava a palavra
  no meio com fonte 2.0 ("Questõ/es", captura 32); altura mínima 48 dp, todas na
  mesma altura (`IntrinsicHeight`), borda de 1,5 px sempre presente
  (transparente fora da selecionada) para a altura não mudar ao trocar de aba;
  setas ←/→ selecionam a vizinha e levam o foco; borda de
  1,5 px `textSecondary` na selecionada (o fundo tingido sozinho dá 1,3:1).
- **Foco visível**: novo `presentation/widgets/learning_focus_ring.dart`
  (contorno 2 px `primary`, só no modo teclado) em abas, cartões de ficha,
  trilha, próxima atividade, etapas, ações da folha da etapa e Home. O
  `DecoratedBox` fica sempre na árvore: trocá-lo ao focar recriava o `InkWell`
  e o foco se perdia (achado durante os testes).
- **Abas reservadas** (11/12): no primeiro acesso sem cópia salva, a barra
  aparece como esqueleto da mesma altura (sem rótulos, `ExcludeSemantics`,
  `IgnorePointer`, `ExcludeFocus`): leitor de tela e Tab não param nela.
- **Home, fonte 2.0** (11/12): título da trilha "continuar" passa de 2 para 4
  linhas antes das reticências (antes cortava "Matemática financiera para
  con…"); "Ver trilhas" alinhado à direita (estava centralizado na metade).
- **Fórmulas**: `TheoryStrings.formula` lê o TeX como texto (frações, raízes,
  potências, índices, operadores e comandos comuns, pt/en/es).
- **Fórmulas com fonte ampliada**: o `Math` já aplica a escala do sistema e o
  código escalava de novo (fonte 2.0 virava 4.0, estouro de até 1.956 px).
  Agora escala uma vez; fórmula mais larga que a coluna rola na horizontal
  (inclusive em linha).
- **Tabelas** com fonte >= 1.3: colunas de largura intrínseca + rolagem
  horizontal com barra visível (antes espremiam o texto).
- **Progresso de leitura**: rótulo em passos de 10% e sem o valor da barra.
- **Anúncios**: ficha marcada como estudada, adicionada/removida dos favoritos;
  teoria concluída / meta de prática na etapa.
- **Overflow com fonte 3.0**: botão "Ver trilhas" da Home (agora `Flexible`),
  rótulo "Estudada" do leitor.
- **Contraste**: textos que usavam `success`/`warning` como cor de texto no tema
  claro (3,3:1 e 3,2:1) viraram `TrailStatusLine` (ícone colorido + texto
  `textPrimary`): "Trilha concluída", aviso de idioma, aviso de etapa
  bloqueada, "Teoria estudada"; estado "Concluída" da etapa em `textPrimary`.
  Nó de etapa bloqueada usava `textHint` (2,6:1) → `textSecondary`. Check do nó
  concluído usava branco sobre o verde do escuro (2,3:1) → `surface`.

## Contraste (WCAG 2.x, calculado sobre `AppColors`)

| Par | Claro | Escuro | Mínimo |
|-----|-------|--------|--------|
| textPrimary / surface | 17,74 | 14,03 | 4,5 |
| textSecondary / surface | 7,58 | 9,89 | 4,5 |
| textSecondary / background | 7,24 | 12,89 | 4,5 |
| primary (links, barra, foco) / surface | 5,70 | 5,39 | 4,5 / 3 |
| success / surface (ícone, barra concluída) | 3,30 | 6,44 | 3 |
| warning / surface (ícone) | 3,19 | 6,83 | 3 |
| error / surfaceElevated (erro na folha) | 4,83 | 4,71 | 4,5 |
| surface / success (check do nó) | 3,30 | 6,44 | 3 |
| textSecondary (borda da aba) / surface | 7,58 | 9,89 | 3 |
| *Antes:* success como texto (claro) | 3,30 | — | 4,5 ✗ |
| *Antes:* warning como texto (claro) | 3,19 | — | 4,5 ✗ |
| *Antes:* textHint no nó bloqueado (claro) | 2,56 | 3,08 | 3 ✗ |
| *Antes:* branco sobre success (escuro) | — | 2,28 | 3 ✗ |

A trilha da barra de progresso (`border`, 1,4–1,9:1) é decorativa: o valor é
lido pelo texto ao lado e o preenchimento passa de 3:1 contra a superfície.

## O que NÃO foi validado / pendências

- **TalkBack e VoiceOver reais**, Narrador/NVDA no Windows e leitores na Web:
  só a árvore de semântica do `flutter_test`. Ordem de leitura, pronúncia das
  fórmulas e entrega dos anúncios (`sendAnnouncement`; versões recentes do
  Android desencorajam anúncios avulsos, conferir no aparelho) precisam de teste em aparelho.
- **Navegação por teclado no navegador/desktop real** (o harness
  `tool/learning_preview` não foi usado nesta rodada); só simulação de teclas.
- **Fora do escopo (shared)**: `ModernAppBar` — o botão voltar não tem rótulo
  (tooltip) e mede 32 dp; o título não é marcado como cabeçalho. Afeta leitor,
  listas e detalhe da trilha. `AppSheetFrame.show` não respeita movimento
  reduzido na animação de abertura (padrão do `showModalBottomSheet`).
- **Movimento reduzido**: as telas do escopo não têm animação própria além do
  indicador indeterminado da folha da etapa durante o salvamento (essencial,
  curto) e do `AppAuraLoader`, que já respeita `disableAnimations`. O leitor
  parado não agenda quadros (testado).
- Após "Marcar como estudada" o botão some e o foco de teclado volta ao início
  da página; o anúncio cobre o leitor de tela, mas não há foco programático no
  novo rótulo.
- Fórmulas: a leitura cobre os comandos mais comuns; comandos fora do mapa são
  lidos pelo nome (ex.: `alpha`). Matrizes/ambientes `\begin{...}` não têm
  leitura dedicada.
- Cores de matéria (`accentColor`) não foram auditadas: o fundo tingido da aba
  é decorativo e o estado é dado pela borda e pelo peso da fonte.
