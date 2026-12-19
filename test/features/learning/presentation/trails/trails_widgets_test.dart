import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/shared/widgets/section_eyebrow.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_detail_view.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_step_sheet.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_home_section.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trails_list_view.dart';

import '../../../../helpers/pump_app.dart';

const _pt = AppLanguage.portuguese;

LearningTrackSummary _track(
  String slug, {
  int done = 0,
  int steps = 4,
  bool enrolled = false,
  bool completed = false,
  int pending = 0,
  String? category,
}) => LearningTrackSummary(
  id: slug,
  slug: slug,
  title: 'Trilha $slug',
  description: 'Descricao $slug',
  subjects: const ['matematica'],
  stepCount: steps,
  estimatedMinutes: 90,
  completedSteps: done,
  enrolled: enrolled,
  completed: completed,
  pendingNewSteps: pending,
  category: category,
);

TrackStep _step(
  int pos,
  StepState state, {
  StepKind kind = StepKind.mixed,
  int target = 10,
  int answered = 0,
  int available = 20,
  bool theoryDone = false,
  bool noSheets = false,
  int correct = 0,
  int? passPct,
}) => TrackStep(
  id: 's$pos',
  position: pos,
  kind: kind,
  title: 'Etapa titulo $pos',
  state: state,
  nodeIds: const ['n1'],
  sheetSlugs: noSheets ? const [] : const ['ficha-a', 'ficha-b'],
  practiceTarget: target,
  practiceAnswered: answered,
  practiceAvailable: available,
  practiceCorrect: correct,
  passPct: passPct,
  theoryDone: theoryDone,
);

LearningTrackDetail _detail() => LearningTrackDetail(
  summary: _track('t1', done: 1, enrolled: true),
  objectives: const ['Dominar fracoes'],
  steps: [
    _step(1, StepState.completed),
    _step(2, StepState.inProgress),
    _step(3, StepState.notStarted, kind: StepKind.review),
    _step(4, StepState.locked, kind: StepKind.mock),
  ],
);

void _size(WidgetTester tester, double w, [double h = 900]) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('TrailsListView', () {
    testWidgets('mostra secoes e ignora as vazias', (tester) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            onOpen: (_) {},
            tracks: [
              _track('a', done: 1, enrolled: true),
              _track('b', category: 'enem'),
              _track('c', done: 4, enrolled: true, completed: true),
            ],
          ),
        ),
      );
      expect(find.text('Em andamento'), findsOneWidget);
      expect(find.text('Disponíveis'), findsOneWidget);
      expect(find.text('Concluídas'), findsOneWidget);
      expect(find.textContaining('ENEM'), findsOneWidget);
      expect(find.text('1 de 4 etapas'), findsOneWidget);
    });

    for (final w in [360.0, 800.0, 1200.0]) {
      testWidgets('largura $w com textScale 1.5 sem overflow', (tester) async {
        _size(tester, w);
        await tester.pumpApp(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: TrailsListView(
                language: _pt,
                onOpen: (_) {},
                tracks: [_track('a', done: 1, enrolled: true)],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('vazio, erro com retry e offline', (tester) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(language: _pt, onOpen: (_) {}, tracks: const []),
        ),
      );
      expect(find.text('Nenhuma trilha por aqui ainda'), findsOneWidget);

      var retried = false;
      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            onOpen: (_) {},
            hasError: true,
            onRetry: () => retried = true,
          ),
        ),
      );
      await tester.tap(find.text('Tentar novamente'));
      expect(retried, isTrue);

      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            onOpen: (_) {},
            isOffline: true,
            tracks: [_track('a')],
          ),
        ),
      );
      expect(find.textContaining('Sem conexão'), findsOneWidget);
    });

    testWidgets('conclusão vem do servidor, não das etapas', (tester) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            onOpen: (_) {},
            tracks: [
              _track('a', done: 4, enrolled: true),
              _track(
                'b',
                done: 4,
                steps: 5,
                enrolled: true,
                completed: true,
                pending: 1,
              ),
            ],
          ),
        ),
      );
      // 'a' tem todas as etapas mas o servidor não marcou concluída.
      expect(find.text('Em andamento'), findsOneWidget);
      expect(find.text('Concluídas'), findsOneWidget);
      expect(
        find.text('4 de 5 etapas · Concluída · 1 etapa nova'),
        findsOneWidget,
      );
    });

    testWidgets('toque abre a trilha', (tester) async {
      _size(tester, 360);
      LearningTrackSummary? opened;
      await tester.pumpApp(
        Scaffold(
          body: TrailsListView(
            language: _pt,
            onOpen: (t) => opened = t,
            tracks: [_track('a')],
          ),
        ),
      );
      await tester.tap(find.text('Trilha a'));
      expect(opened?.slug, 'a');
    });
  });

  group('TrailDetailView', () {
    Future<void> pump(
      WidgetTester tester,
      double w, {
      ValueChanged<TrackStep>? onStep,
      VoidCallback? onPrimary,
    }) async {
      _size(tester, w);
      await tester.pumpApp(
        Scaffold(
          body: TrailDetailView(
            detail: _detail(),
            language: _pt,
            onPrimary: onPrimary ?? () {},
            onStepTap: onStep ?? (_) {},
          ),
        ),
      );
    }

    for (final w in [360.0, 800.0, 1200.0]) {
      testWidgets('renderiza em $w', (tester) async {
        await pump(tester, w);
        expect(find.text('Continuar'), findsOneWidget);
        expect(find.text('Dominar fracoes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('semantica por etapa informa o estado', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, 360);
      expect(
        find.bySemanticsLabel(RegExp('Etapa 4, Etapa titulo 4, Bloqueada')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Etapa 1, Etapa titulo 1, Concluída')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('toque na etapa e botao principal', (tester) async {
      TrackStep? tapped;
      var primary = 0;
      await pump(
        tester,
        360,
        onStep: (s) => tapped = s,
        onPrimary: () => primary++,
      );
      await tester.tap(find.text('Etapa titulo 3'));
      expect(tapped?.id, 's3');
      await tester.tap(find.text('Continuar'));
      expect(primary, 1);
    });

    testWidgets('concluída com etapas novas: selo, aviso e Continuar', (
      tester,
    ) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailDetailView(
            detail: LearningTrackDetail(
              summary: _track(
                'x',
                done: 1,
                steps: 2,
                enrolled: true,
                completed: true,
                pending: 1,
              ),
              steps: [
                _step(1, StepState.completed),
                _step(2, StepState.notStarted),
              ],
            ),
            language: _pt,
            onPrimary: () {},
            onStepTap: (_) {},
          ),
        ),
      );
      expect(find.text('1 etapa nova'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.textContaining('Trilha concluída'), findsNothing);
      expect(find.text('Concluída'), findsWidgets);
    });

    testWidgets('concluída sem etapas novas: sem botão', (tester) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailDetailView(
            detail: LearningTrackDetail(
              summary: _track(
                'x',
                done: 1,
                steps: 1,
                enrolled: true,
                completed: true,
              ),
              steps: [_step(1, StepState.completed)],
            ),
            language: _pt,
            onPrimary: () {},
            onStepTap: (_) {},
          ),
        ),
      );
      expect(find.textContaining('Trilha concluída'), findsOneWidget);
      expect(find.text('Continuar'), findsNothing);
    });

    testWidgets('nao matriculada mostra Iniciar', (tester) async {
      _size(tester, 360);
      await tester.pumpApp(
        Scaffold(
          body: TrailDetailView(
            detail: LearningTrackDetail(
              summary: _track('x'),
              steps: [_step(1, StepState.notStarted)],
            ),
            language: _pt,
            onPrimary: () {},
            onStepTap: (_) {},
          ),
        ),
      );
      expect(find.text('Iniciar trilha'), findsOneWidget);
    });
  });

  group('TrailStepSheetContent', () {
    Future<void> pump(
      WidgetTester tester,
      TrackStep step, {
      void Function(String)? onSheet,
      void Function(List<String>, String)? onPractice,
      RecordStepEvent? onRecord,
      String? Function()? failureText,
      TrackStep? Function()? nextStep,
      ValueChanged<TrackStep>? onOpenNext,
      Future<TrackStep?> Function(String)? onRefresh,
    }) async {
      _size(tester, 360, 1400);
      await tester.pumpApp(
        Scaffold(
          body: TrailStepSheetContent(
            step: step,
            language: _pt,
            onOpenSheet: onSheet ?? (_) {},
            onPractice: onPractice ?? (_, _) {},
            onRecord: onRecord ?? (_, _) async => null,
            failureText: failureText,
            nextStep: nextStep,
            onOpenNext: onOpenNext,
            onRefresh: onRefresh,
          ),
        ),
      );
    }

    testWidgets('voltar da pratica recarrega a etapa e limpa o erro', (
      tester,
    ) async {
      await pump(
        tester,
        _step(2, StepState.inProgress, answered: 0),
        onRefresh: (_) async => _step(2, StepState.inProgress, answered: 8),
      );
      expect(find.text('Respondidas: 0 de 10'), findsOneWidget);
      await tester.tap(find.text('Praticar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Respondidas: 8 de 10'), findsOneWidget);
    });

    testWidgets('respondidas acima da meta aparecem limitadas a ela', (
      tester,
    ) async {
      await pump(tester, _step(2, StepState.inProgress, answered: 14));
      expect(find.text('Respondidas: 10 de 10'), findsOneWidget);
    });

    testWidgets(
      'avaliacao abaixo do minimo: mostra acerto e esconde concluir',
      (tester) async {
        await pump(
          tester,
          _step(
            3,
            StepState.inProgress,
            kind: StepKind.assessment,
            answered: 10,
            correct: 6,
            passPct: 70,
            noSheets: true,
          ),
        );
        expect(
          find.text('Acertos: 6 de 10 (60%). Mínimo para concluir: 70%.'),
          findsOneWidget,
        );
        expect(find.text('Meta de prática cumprida'), findsNothing);
        expect(find.textContaining('Refaça as questões'), findsOneWidget);
      },
    );

    testWidgets('avaliacao no minimo: permite concluir a pratica', (
      tester,
    ) async {
      await pump(
        tester,
        _step(
          3,
          StepState.inProgress,
          kind: StepKind.assessment,
          answered: 10,
          correct: 7,
          passPct: 70,
          noSheets: true,
        ),
      );
      expect(find.text('Meta de prática cumprida'), findsOneWidget);
      expect(find.textContaining('Refaça as questões'), findsNothing);
    });

    testWidgets('fichas, pratica e meta', (tester) async {
      String? sheet;
      List<String>? nodes;
      await pump(
        tester,
        _step(2, StepState.inProgress, answered: 3),
        onSheet: (s) => sheet = s,
        onPractice: (n, id) => nodes = n,
      );
      expect(find.text('Respondidas: 3 de 10'), findsOneWidget);
      await tester.tap(find.text('Ler a ficha 2 de 2'));
      expect(sheet, 'ficha-b');
      await tester.tap(find.text('Praticar'));
      expect(nodes, ['n1']);
    });

    testWidgets('marcar teoria atualiza a etapa', (tester) async {
      await pump(
        tester,
        _step(2, StepState.inProgress),
        onRecord: (id, ev) async {
          expect(ev, 'theory_done');
          return _step(2, StepState.inProgress, theoryDone: true);
        },
      );
      await tester.tap(find.text('Marcar teoria como estudada'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Teoria estudada'), findsOneWidget);
    });

    testWidgets('falha ao salvar mostra aviso', (tester) async {
      await pump(tester, _step(2, StepState.inProgress));
      await tester.tap(find.text('Marcar teoria como estudada'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Não foi possível salvar'), findsOneWidget);
    });

    testWidgets('recusa do servidor mostra o motivo, não o genérico', (
      tester,
    ) async {
      await pump(
        tester,
        _step(2, StepState.inProgress),
        failureText: () => 'Faltam 7 questões para cumprir a meta.',
      );
      await tester.tap(find.text('Marcar teoria como estudada'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Faltam 7 questões para cumprir a meta.'),
        findsOneWidget,
      );
      expect(find.textContaining('Não foi possível salvar'), findsNothing);
    });

    testWidgets('sem questoes: oculta pratica e mostra so teoria', (
      tester,
    ) async {
      await pump(tester, _step(2, StepState.notStarted, available: 0));
      expect(find.textContaining('Ainda não há questões'), findsNothing);
      expect(find.text('Prática'), findsNothing);
      expect(find.text('Praticar'), findsNothing);
      expect(find.text('Teoria'), findsOneWidget);
      expect(find.textContaining('Teoria e prática'), findsNothing);
      expect(find.textContaining('Etapa 2 · Teoria'), findsOneWidget);
    });

    testWidgets('so pratica: sem secao de teoria vazia', (tester) async {
      await pump(
        tester,
        _step(2, StepState.notStarted, kind: StepKind.practice, noSheets: true),
      );
      expect(find.text('Teoria'), findsNothing);
      expect(find.text('Praticar'), findsOneWidget);
    });

    testWidgets('teoria e pratica juntas continuam completas', (tester) async {
      await pump(tester, _step(2, StepState.notStarted));
      expect(find.text('Teoria'), findsOneWidget);
      expect(find.text('Praticar'), findsOneWidget);
      expect(find.textContaining('Etapa 2 · Teoria e prática'), findsOneWidget);
    });

    testWidgets('concluir etapa mostra confirmacao e leva a proxima', (
      tester,
    ) async {
      final done = _step(1, StepState.completed, kind: StepKind.theory);
      final next = _step(2, StepState.notStarted);
      TrackStep? opened;
      await pump(
        tester,
        _step(1, StepState.inProgress, kind: StepKind.theory),
        onRecord: (_, _) async => done,
        nextStep: () => next,
        onOpenNext: (s) => opened = s,
      );
      await tester.tap(find.text('Marcar teoria como estudada'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa concluída'), findsOneWidget);
      await tester.tap(find.textContaining('Próxima etapa'));
      expect(opened?.id, 's2');
    });

    testWidgets('ultima etapa concluida informa fim da trilha', (tester) async {
      await pump(
        tester,
        _step(1, StepState.inProgress, kind: StepKind.theory),
        onRecord: (_, _) async =>
            _step(1, StepState.completed, kind: StepKind.theory),
        nextStep: () => null,
      );
      await tester.tap(find.text('Marcar teoria como estudada'));
      await tester.pumpAndSettle();
      expect(find.textContaining('concluiu esta trilha'), findsOneWidget);
    });

    testWidgets('meta cumprida oferece repetir', (tester) async {
      await pump(tester, _step(2, StepState.inProgress, answered: 10));
      expect(find.text('Repetir a prática'), findsOneWidget);
    });

    testWidgets('bloqueada explica e nao oferece acoes', (tester) async {
      await pump(tester, _step(4, StepState.locked));
      expect(
        find.textContaining('Conclua as etapas anteriores'),
        findsOneWidget,
      );
      expect(find.text('Praticar'), findsNothing);
    });
  });

  group('TrailsHomeSection', () {
    testWidgets('null nao renderiza nada', (tester) async {
      await tester.pumpApp(
        Scaffold(
          body: TrailsHomeSection(
            language: _pt,
            onContinue: (_) {},
            onSeeAll: () {},
          ),
        ),
      );
      expect(find.text('TRILHAS'), findsNothing);
    });

    testWidgets('ficha aberta sem trilha: "Continue lendo" com % lido', (
      tester,
    ) async {
      ContinueLearning? got;
      await tester.pumpApp(
        Scaffold(
          body: TrailsHomeSection(
            language: _pt,
            data: const ContinueLearning(
              kind: ContinueKind.sheet,
              readProgress: 0.4,
              trackSlug: '',
              trackTitle: 'Juros',
              stepTitle: 'Juros compostos',
              completedSteps: 0,
              stepCount: 0,
              sheetSlug: 'juros',
            ),
            onContinue: (d) => got = d,
            onSeeAll: () {},
          ),
        ),
      );
      expect(find.text('CONTINUE LENDO'), findsOneWidget);
      expect(find.text('40% lido'), findsOneWidget);
      expect(find.textContaining('etapas'), findsNothing);
      await tester.tap(find.text('Juros compostos'));
      expect(got?.sheetSlug, 'juros');
    });

    testWidgets('mostra progresso real e dispara callback', (tester) async {
      ContinueLearning? got;
      await tester.pumpApp(
        Scaffold(
          body: TrailsHomeSection(
            language: _pt,
            data: const ContinueLearning(
              trackSlug: 't',
              trackTitle: 'Trilha T',
              stepTitle: 'Etapa X',
              completedSteps: 2,
              stepCount: 5,
            ),
            onContinue: (d) => got = d,
            onSeeAll: () {},
          ),
        ),
      );
      expect(find.text('2 de 5 etapas'), findsOneWidget);
      expect(find.text('TRILHAS'), findsOneWidget);
      await tester.tap(find.text('Etapa X'));
      expect(got?.trackSlug, 't');
    });

    testWidgets('tocar no título TRILHAS abre a lista completa', (
      tester,
    ) async {
      var seeAll = 0;
      await tester.pumpApp(
        Scaffold(
          body: TrailsHomeSection(
            language: _pt,
            data: const ContinueLearning(
              trackSlug: 't',
              trackTitle: 'Trilha T',
              stepTitle: 'Etapa X',
              completedSteps: 2,
              stepCount: 5,
            ),
            onContinue: (_) {},
            onSeeAll: () => seeAll++,
          ),
        ),
      );
      final box = tester.getSize(
        find.descendant(
          of: find.byType(SectionEyebrow),
          matching: find.byType(GestureDetector),
        ),
      );
      expect(box.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('TRILHAS'));
      expect(seeAll, 1);
    });

    testWidgets('trilha concluída com etapas novas volta; sem trilhas some '
        '"Ver trilhas"', (tester) async {
      await tester.pumpApp(
        Scaffold(
          body: TrailsHomeSection(
            language: _pt,
            data: const ContinueLearning(
              trackSlug: 't',
              trackTitle: 'Trilha T',
              stepTitle: 'Etapa nova',
              completedSteps: 4,
              stepCount: 6,
              completed: true,
              pendingNewSteps: 2,
            ),
            onContinue: (_) {},
          ),
        ),
      );
      expect(find.text('4 de 6 etapas · 2 etapas novas'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SectionEyebrow),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });
  });

  test('practiceProgress: meta cheia quando concluída, senão limitada', () {
    expect(_step(1, StepState.completed, answered: 0).practiceProgress, 10);
    expect(_step(1, StepState.inProgress, answered: 14).practiceProgress, 10);
    expect(_step(1, StepState.inProgress, answered: 3).practiceProgress, 3);
    expect(
      _step(
        1,
        StepState.inProgress,
        answered: 9,
        available: 6,
      ).practiceProgress,
      6,
    );
  });
}
