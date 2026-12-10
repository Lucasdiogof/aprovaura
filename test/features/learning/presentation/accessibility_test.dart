import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/l10n/learning_strings.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_reader_view.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_sheet_list.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_detail_view.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_step_sheet.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_home_section.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_list_view.dart';
import 'package:aura/features/learning/presentation/widgets/subject_sections.dart';

import '../../../helpers/pump_app.dart';

const _pt = AppLanguage.portuguese;
const _th = TheoryStrings(_pt);
const _tr = TrailsStrings(_pt);
const _ls = LearningStrings(_pt);

TheorySheetSummary _summary(
  String id, {
  bool read = false,
  bool fav = false,
  String? title,
}) => TheorySheetSummary(
  id: id,
  slug: id,
  title: title ?? 'Ficha $id',
  kind: TheoryKind.exemploResolvido,
  catalogNodeId: 'n1',
  subject: 'math',
  readMinutes: 12,
  orderIndex: int.parse(id),
  isRead: read,
  isFavorite: fav,
);

const _longTitle =
    'Função quadrática: vértice, raízes e estudo do sinal em problemas';

const _body = r'''
## Definição

Uma função $f(x)=ax^2+bx+c$ com $a \neq 0$ tem vértice em:

$$
x_v = -\frac{b}{2a}
$$

| Coeficiente | Efeito no gráfico | Exemplo |
|---|---|---|
| a > 0 | Concavidade para cima | f(x) = x² |
| a < 0 | Concavidade para baixo | f(x) = −x² |

Texto de apoio com palavras compridas: anticonstitucionalissimamente.
''';

TheorySheet _sheet({bool read = false, bool fav = false}) => TheorySheet(
  summary: _summary('1', read: read, fav: fav, title: _longTitle),
  bodyMd: _body,
  nodeTitle: 'Funções do segundo grau',
  references: const [
    TheoryReference(source: 'MEC', citation: 'BNCC', url: 'https://mec.gov.br'),
  ],
  referenceDate: DateTime(2026, 1, 2),
  previousSlug: 'a',
  nextSlug: 'b',
  questionCount: 3,
  requestedLocaleServed: false,
);

LearningTrackSummary _track(
  String slug, {
  int done = 0,
  bool enrolled = false,
}) => LearningTrackSummary(
  id: slug,
  slug: slug,
  title: 'Trilha $slug de revisão completa para o ENEM',
  description: 'Descrição longa da trilha $slug',
  subjects: const ['matematica'],
  stepCount: 4,
  estimatedMinutes: 90,
  completedSteps: done,
  enrolled: enrolled,
);

TrackStep _step(int pos, StepState state, {bool theoryDone = false}) =>
    TrackStep(
      id: 's$pos',
      position: pos,
      kind: StepKind.mixed,
      title: 'Etapa titulo $pos com nome comprido',
      state: state,
      nodeIds: const ['n1'],
      sheetSlugs: const ['ficha-a', 'ficha-b'],
      practiceTarget: 10,
      practiceAnswered: 10,
      practiceAvailable: 20,
      theoryDone: theoryDone,
    );

LearningTrackDetail _detail() => LearningTrackDetail(
  summary: _track('t1', done: 1, enrolled: true),
  objectives: const ['Dominar frações'],
  steps: [
    _step(1, StepState.completed),
    _step(2, StepState.inProgress),
    _step(3, StepState.locked),
  ],
  requestedLocaleServed: false,
);

void _size(WidgetTester t, double w, {double h = 900, double scale = 1}) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

void _keyboardMode() {
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
}

/// O texto [text] está dentro do widget que tem o foco primário.
Finder _focusedHas(String text) => find.descendant(
  of: find.byElementPredicate(
    (e) =>
        FocusManager.instance.primaryFocus is! FocusScopeNode &&
        e == FocusManager.instance.primaryFocus?.context,
  ),
  matching: find.textContaining(text),
);

/// Aperta Tab até o foco chegar no controle com [text] (no teste o primeiro
/// Tab só foca o escopo da rota). Devolve quantos Tabs foram precisos.
Future<int> _tabTo(WidgetTester t, String text) async {
  for (var i = 1; i <= 15; i++) {
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    if (_focusedHas(text).evaluate().isNotEmpty) return i;
  }
  fail('"$text" não é alcançável por Tab');
}

Widget _tabsHost({
  SubjectSection initial = SubjectSection.questions,
  List<SubjectSection> sections = SubjectSection.values,
}) {
  var selected = initial;
  return Scaffold(
    body: StatefulBuilder(
      builder: (_, set) => Column(
        children: [
          SubjectSectionTabs(
            selected: selected,
            sections: sections,
            accentColor: Colors.teal,
            onChanged: (s) => set(() => selected = s),
          ),
          Text('aba: ${selected.name}'),
        ],
      ),
    ),
  );
}

Widget _reader(TheorySheet sheet) => TheoryReaderView(
  sheet: sheet,
  t: _th,
  onToggleFavorite: () {},
  onMarkStudied: () {},
  onOpenSheet: (_) {},
  onPractice: (_) {},
  now: DateTime(2026, 6, 1),
);

void main() {
  group('leitor de tela', () {
    testWidgets('abas: botão, selecionada, rótulo e ação de toque', (t) async {
      final h = t.ensureSemantics();
      await t.pumpApp(_tabsHost());
      expect(
        t.getSemantics(find.bySemanticsLabel(_ls.tabQuestions)),
        isSemantics(
          label: _ls.tabQuestions,
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      // A ação de toque do leitor de tela (TalkBack/VoiceOver) troca a aba.
      t.semantics.tap(find.semantics.byLabel(_ls.tabTrails));
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      h.dispose();
    });

    testWidgets('ficha: título, tipo, tempo e estado num só rótulo; ativa', (
      t,
    ) async {
      final h = t.ensureSemantics();
      TheorySheetSummary? opened;
      await t.pumpApp(
        TheorySheetList(
          sheets: [_summary('1', read: true, fav: true)],
          t: _th,
          onOpen: (s) => opened = s,
        ),
      );
      const label =
          'Ficha 1, Exemplo resolvido · 12 min de leitura, Lida, Favorita';
      expect(find.bySemanticsLabel(label), findsOneWidget);
      t.semantics.tap(find.semantics.byLabel(label));
      expect(opened?.id, '1');
      h.dispose();
    });

    testWidgets('trilha: progresso, matérias, selecionada e ação de toque', (
      t,
    ) async {
      final h = t.ensureSemantics();
      var taps = 0;
      await t.pumpApp(
        Scaffold(
          body: TrailCard(
            track: _track('a', done: 2, enrolled: true),
            language: _pt,
            selected: true,
            onTap: () => taps++,
          ),
        ),
      );
      final node = find.semantics.byLabel(RegExp(r'2 de 4'));
      expect(node, findsOne);
      expect(
        t.getSemantics(find.bySemanticsLabel(RegExp('Matemática'))),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      t.semantics.tap(node);
      expect(taps, 1);
      h.dispose();
    });

    testWidgets('jornada: estado em texto, cabeçalhos e ícones fora', (
      t,
    ) async {
      final h = t.ensureSemantics();
      _size(t, 360, h: 2000);
      await t.pumpApp(
        Scaffold(
          body: TrailDetailView(
            detail: _detail(),
            language: _pt,
            onPrimary: () {},
            onStepTap: (_) {},
          ),
        ),
      );
      for (final (pos, state) in [
        (1, StepState.completed),
        (2, StepState.inProgress),
        (3, StepState.locked),
      ]) {
        expect(
          find.bySemanticsLabel(
            RegExp(
              '^${_tr.stepNumber(pos)}, Etapa titulo $pos.*, '
              '${_tr.stateLabel(state)}, ',
            ),
          ),
          findsOneWidget,
        );
      }
      for (final header in [
        'Trilha t1 de revisão completa para o ENEM',
        _tr.journeyTitle,
        _tr.goalsTitle,
      ]) {
        expect(
          t.getSemantics(find.text(header)),
          isSemantics(label: header, isHeader: true),
        );
      }
      h.dispose();
    });

    testWidgets('fórmula tem rótulo textual, não TeX cru', (t) async {
      final h = t.ensureSemantics();
      await t.pumpApp(_reader(_sheet()));
      expect(
        find.bySemanticsLabel('Fórmula: x índice v igual a menos b sobre 2a'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'\\frac')), findsNothing);
      h.dispose();
    });

    test('TeX falado nos três idiomas', () {
      expect(
        _th.spokenMath(r'x^2 + \sqrt{4} \leq \frac{\sqrt{x}}{2}'),
        'x elevado a 2 mais raiz quadrada de 4 menor ou igual a '
        'raiz quadrada de x sobre 2',
      );
      expect(
        const TheoryStrings(AppLanguage.english).spokenMath(r'a_{n} \cdot b'),
        'a sub n times b',
      );
      expect(
        const TheoryStrings(AppLanguage.spanish).spokenMath(r'\sqrt[3]{8}=2'),
        'raíz de índice 3 de 8 igual a 2',
      );
    });

    testWidgets('progresso de leitura em passos de 10%, sem valor por pixel', (
      t,
    ) async {
      final h = t.ensureSemantics();
      await t.pumpApp(_reader(_sheet()));
      await t.pump();
      final bar = find.bySemanticsLabel(RegExp('Progresso de leitura'));
      expect(t.getSemantics(bar).value, isEmpty);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -137));
      await t.pump();
      expect(
        t.getSemantics(bar).label,
        matches(RegExp(r'^Progresso de leitura: \d*0%$')),
      );
      h.dispose();
    });

    testWidgets('marcar estudada e favoritar são anunciados', (t) async {
      await t.pumpApp(_reader(_sheet()));
      await t.pumpApp(_reader(_sheet(read: true, fav: true)));
      await t.pumpApp(_reader(_sheet(read: true)));
      expect(t.takeAnnouncements().map((a) => a.message), [
        _th.studiedAnnouncement,
        _th.favoriteAdded,
        _th.favoriteRemoved,
      ]);
    });

    testWidgets('etapa: concluir teoria é anunciado', (t) async {
      _size(t, 360, h: 1400);
      await t.pumpApp(
        Scaffold(
          body: TrailStepSheetContent(
            step: _step(2, StepState.inProgress),
            language: _pt,
            onOpenSheet: (_) {},
            onPractice: (_, _) {},
            onRecord: (_, _) async =>
                _step(2, StepState.inProgress, theoryDone: true),
          ),
        ),
      );
      await t.tap(find.text(_tr.markTheoryDone));
      await t.pump();
      expect(t.takeAnnouncements().map((a) => a.message), [_tr.theoryDone]);
    });
  });

  group('teclado e foco', () {
    testWidgets('setas andam só pelas abas visíveis', (t) async {
      _keyboardMode();
      await t.pumpApp(
        _tabsHost(
          sections: const [SubjectSection.questions, SubjectSection.trails],
        ),
      );
      expect(find.text(_ls.tabTheory), findsNothing);
      await _tabTo(t, _ls.tabQuestions);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      expect(_focusedHas(_ls.tabTrails), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pump();
      expect(find.text('aba: questions'), findsOneWidget);
    });

    testWidgets('uma aba só: nada renderizado', (t) async {
      await t.pumpApp(_tabsHost(sections: const [SubjectSection.questions]));
      expect(find.text(_ls.tabQuestions), findsNothing);
      expect(find.text('aba: questions'), findsOneWidget);
    });

    testWidgets('abas: Tab foca, foco visível, setas trocam, Enter/Espaço', (
      t,
    ) async {
      _keyboardMode();
      await t.pumpApp(_tabsHost());
      await _tabTo(t, _ls.tabQuestions);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.position == DecorationPosition.foreground &&
              (w.decoration as BoxDecoration).border != null,
        ),
        findsOneWidget,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(find.text('aba: theory'), findsOneWidget);
      expect(_focusedHas(_ls.tabTheory), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      // Na última aba a seta para a direita não faz nada.
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pump();
      expect(find.text('aba: theory'), findsOneWidget);
      // Tab move o foco sem selecionar; Enter e Espaço ativam.
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      expect(find.text('aba: theory'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(find.text('aba: trails'), findsOneWidget);
      expect(_focusedHas(_ls.tabTrails), findsOneWidget);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      expect(find.text('aba: theory'), findsOneWidget);
    });

    testWidgets('lista de trilhas: ordem de Tab segue a leitura e Enter abre', (
      t,
    ) async {
      _keyboardMode();
      _size(t, 360, h: 1600);
      final opened = <String>[];
      await t.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            tracks: [_track('a', done: 1, enrolled: true), _track('b')],
            onOpen: (x) => opened.add(x.slug),
          ),
        ),
      );
      await _tabTo(t, 'Trilha a');
      // O próximo Tab vai direto ao cartão seguinte (nada escondido no meio).
      expect(await _tabTo(t, 'Trilha b'), 1);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pump();
      expect(opened, ['b']);
    });

    testWidgets('folha da etapa: Enter abre, Esc fecha e o foco volta', (
      t,
    ) async {
      _keyboardMode();
      _size(t, 800, h: 1600);
      await t.pumpApp(
        Builder(
          builder: (context) => Scaffold(
            body: TrailDetailView(
              detail: _detail(),
              language: _pt,
              onPrimary: () {},
              onStepTap: (s) => showTrailStepSheet(
                context,
                step: s,
                language: _pt,
                onOpenSheet: (_) {},
                onPractice: (_, _) {},
                onRecord: (_, _) async => null,
              ),
            ),
          ),
        ),
      );
      await _tabTo(t, 'Etapa titulo 3');
      final target = FocusManager.instance.primaryFocus;
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text(_tr.lockedNotice), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text(_tr.lockedNotice), findsNothing);
      expect(FocusManager.instance.primaryFocus, same(target));
    });

    testWidgets('menu de ações do leitor abre e navega pelo teclado', (
      t,
    ) async {
      _keyboardMode();
      await t.pumpApp(_reader(_sheet()));
      final menu = find.byTooltip(_th.moreActions);
      Focus.of(t.element(find.byIcon(Icons.more_vert))).requestFocus();
      await t.pump();
      expect(menu, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text(_th.copyText), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text(_th.copyText), findsNothing);
    });
  });

  group('escala de fonte sem overflow', () {
    for (final w in [360.0, 800.0]) {
      for (final scale in [1.0, 1.5, 2.0, 3.0]) {
        testWidgets('largura $w, fonte $scale', (t) async {
          _size(t, w, h: 1000, scale: scale);
          Future<void> check(Widget child) async {
            await t.pumpApp(child);
            await t.pump();
            expect(t.takeException(), isNull);
          }

          await check(_tabsHost());
          for (final s in SubjectSection.values) {
            final tab = find.ancestor(
              of: find.text(switch (s) {
                SubjectSection.questions => _ls.tabQuestions,
                SubjectSection.theory => _ls.tabTheory,
                SubjectSection.trails => _ls.tabTrails,
              }),
              matching: find.byType(InkWell),
            );
            expect(t.getSize(tab).height, greaterThanOrEqualTo(48));
            // Rótulo inteiro, sem reticências e sem partir a palavra: numa
            // linha só, encolhido apenas se não couber.
            final text = t.widget<Text>(
              find.descendant(of: tab, matching: find.byType(Text)),
            );
            expect(text.overflow, isNot(TextOverflow.ellipsis));
            expect(text.maxLines, 1);
            expect(
              t
                  .widget<FittedBox>(
                    find.descendant(of: tab, matching: find.byType(FittedBox)),
                  )
                  .fit,
              BoxFit.scaleDown,
            );
          }
          await check(
            TheorySheetList(
              sheets: [_summary('1', read: true, fav: true, title: _longTitle)],
              t: _th,
              groupByTopic: true,
              topicTitles: const {'n1': 'Funções do segundo grau'},
              savedContent: true,
              onRetry: () {},
              onOpen: (_) {},
            ),
          );
          await check(_reader(_sheet(read: scale > 1.5)));
          await t.scrollUntilVisible(
            find.byType(Table),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          expect(t.takeException(), isNull);
          await check(
            Scaffold(
              body: TrailsListView(
                language: _pt,
                tracks: [_track('a', done: 1, enrolled: true), _track('b')],
                onOpen: (_) {},
              ),
            ),
          );
          await check(
            Scaffold(
              body: TrailDetailView(
                detail: _detail(),
                language: _pt,
                onPrimary: () {},
                onStepTap: (_) {},
              ),
            ),
          );
          await check(
            Scaffold(
              body: TrailStepSheetContent(
                step: _step(2, StepState.inProgress, theoryDone: true),
                language: _pt,
                onOpenSheet: (_) {},
                onPractice: (_, _) {},
                onRecord: (_, _) async => null,
              ),
            ),
          );
          await check(
            Scaffold(
              body: SingleChildScrollView(
                child: TrailsHomeSection(
                  language: _pt,
                  data: const ContinueLearning(
                    trackSlug: 't',
                    trackTitle: 'Trilha de revisão completa',
                    stepTitle: 'Etapa com título comprido',
                    completedSteps: 2,
                    stepCount: 5,
                  ),
                  onContinue: (_) {},
                  onSeeAll: () {},
                ),
              ),
            ),
          );
        });
      }
    }

    testWidgets('fonte 2.0: tabela rola na horizontal', (t) async {
      _size(t, 360, h: 2400, scale: 2);
      await t.pumpApp(_reader(_sheet()));
      final table = find.byType(Table);
      expect(
        find.ancestor(
          of: table,
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('contraste WCAG (cores do tema usadas nas telas)', () {
    double ratio(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
    }

    for (final (name, c) in [
      ('claro', AppColors.light),
      ('escuro', AppColors.dark),
    ]) {
      test(name, () {
        for (final bg in [c.surface, c.background, c.surfaceElevated]) {
          // Texto (>= 4.5:1): principal, secundário, links/primário.
          for (final fg in [c.textPrimary, c.textSecondary, c.primary]) {
            expect(ratio(fg, bg), greaterThanOrEqualTo(4.5));
          }
          // Componentes (>= 3:1): ícones de estado, barra de progresso,
          // borda da aba selecionada e contorno de foco.
          for (final fg in [c.success, c.warning, c.primary, c.textSecondary]) {
            expect(ratio(fg, bg), greaterThanOrEqualTo(3));
          }
        }
        // Erro da folha da etapa (texto sobre surfaceElevated).
        expect(ratio(c.error, c.surfaceElevated), greaterThanOrEqualTo(4.5));
        // Check da etapa concluída (cor surface sobre o nó verde).
        expect(ratio(c.surface, c.success), greaterThanOrEqualTo(3));
      });
    }
  });

  testWidgets('movimento reduzido: leitor parado não agenda quadros', (
    t,
  ) async {
    await t.pumpApp(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _reader(_sheet()),
      ),
    );
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse);
  });
}
