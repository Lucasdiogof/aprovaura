import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/mock_exam/domain/entities/mock_exam_availability.dart';
import 'package:aura/features/mock_exam/domain/entities/mock_exam_result.dart';
import 'package:aura/features/mock_exam/domain/mock_exam_failure.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/mock_exam/l10n/mock_exam_strings.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_result_page.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_review_page.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_setup_page.dart';

import '../../../../helpers/pump_app.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';

class _MockMockExamRepository extends Mock implements MockExamRepository {}

const _examId = 'e1';

MockExamResultLine _line(
  String key,
  int total,
  int correct, {
  int blank = 0,
  required double accuracy,
}) => MockExamResultLine(
  key: key,
  questionCount: total,
  correctCount: correct,
  wrongCount: total - correct - blank,
  blankCount: blank,
  accuracyPercent: accuracy,
);

// 68 correct, 18 wrong, 4 blank out of 90; Geografia was configured as
// Misto, so its questions spread over all three real difficulties.
const _intermediate = MockExamResult(
  mockExamId: _examId,
  questionCount: 90,
  correctCount: 68,
  wrongCount: 18,
  blankCount: 4,
  accuracyPercent: 75.6,
  xpAwarded: 680,
  subjectCount: 3,
  bySubject: [
    MockExamResultLine(
      key: 'historia',
      questionCount: 30,
      correctCount: 22,
      wrongCount: 6,
      blankCount: 2,
      accuracyPercent: 73.3,
    ),
    MockExamResultLine(
      key: 'geografia',
      questionCount: 40,
      correctCount: 31,
      wrongCount: 8,
      blankCount: 1,
      accuracyPercent: 77.5,
    ),
    MockExamResultLine(
      key: 'matematica',
      questionCount: 20,
      correctCount: 15,
      wrongCount: 4,
      blankCount: 1,
      accuracyPercent: 75,
    ),
  ],
  byDifficulty: [
    MockExamResultLine(
      key: 'facil',
      questionCount: 20,
      correctCount: 18,
      wrongCount: 2,
      blankCount: 0,
      accuracyPercent: 90,
    ),
    MockExamResultLine(
      key: 'medio',
      questionCount: 30,
      correctCount: 25,
      wrongCount: 4,
      blankCount: 1,
      accuracyPercent: 83.3,
    ),
    MockExamResultLine(
      key: 'dificil',
      questionCount: 40,
      correctCount: 25,
      wrongCount: 12,
      blankCount: 3,
      accuracyPercent: 62.5,
    ),
  ],
);

MockExamResult _single({required int correct, required double accuracy}) =>
    MockExamResult(
      mockExamId: _examId,
      questionCount: 10,
      correctCount: correct,
      wrongCount: 10 - correct,
      blankCount: 0,
      accuracyPercent: accuracy,
      xpAwarded: correct * 10,
      subjectCount: 1,
      bySubject: [_line('fisica', 10, correct, accuracy: accuracy)],
      byDifficulty: [_line('medio', 10, correct, accuracy: accuracy)],
    );

void main() {
  // Testes de layout da tela: usam o mascote anterior (a flutuação sem fim do 2.0 não "assenta").
  setUp(() => Aurudo2Flag.enabled.value = false);
  tearDown(() => Aurudo2Flag.enabled.value = true);

  late MockExamRepository repository;

  setUp(() async {
    await sl.reset();
    repository = _MockMockExamRepository();
    sl.registerLazySingleton<MockExamRepository>(() => repository);
  });

  void stubResult(MockExamResult result) {
    when(
      () => repository.getResult(_examId),
    ).thenAnswer((_) async => Success(result));
  }

  // Tall enough that the whole result is built at once (a ListView only
  // builds what's on screen), for tests that check everything on it.
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpResult(WidgetTester tester) async {
    await tester.pumpApp(const MockExamResultPage(mockExamId: _examId));
    await tester.pumpAndSettle();
  }

  testWidgets('intermediate result: score, split counts, XP, breakdowns', (
    tester,
  ) async {
    useTallScreen(tester);
    stubResult(_intermediate);
    await pumpResult(tester);

    expect(find.text('Resultado do simulado'), findsOneWidget);
    expect(find.text('75,6%'), findsOneWidget);
    expect(find.text('aproveitamento'), findsOneWidget);
    // The percentage is said once (in the ring), not repeated as text.
    expect(find.textContaining('de aproveitamento'), findsNothing);
    expect(find.text('Bom desempenho'), findsOneWidget);
    // Correct / wrong / blank never mixed, XP exactly as the server says.
    expect(find.textContaining('68 / 90', findRichText: true), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('Erradas'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Em branco'), findsOneWidget);
    expect(find.text('+680'), findsOneWidget);
    expect(find.text('90 questões · 3 matérias · Modo prova'), findsOneWidget);

    // Subjects in app order, each with its own numbers.
    expect(find.text('Por matéria'), findsOneWidget);
    final mat = tester.getTopLeft(find.text('Matemática')).dy;
    final geo = tester.getTopLeft(find.text('Geografia')).dy;
    final his = tester.getTopLeft(find.text('História')).dy;
    expect(mat < geo && geo < his, isTrue);
    expect(find.text('31 / 40'), findsOneWidget);
    expect(find.text('77,5%'), findsOneWidget);

    // Real difficulties only -- a Misto config never shows as "Misto".
    expect(find.text('Por dificuldade'), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);
    expect(find.text('Médio'), findsOneWidget);
    expect(find.text('Difícil'), findsOneWidget);
    expect(find.text('Misto'), findsNothing);

    // Reading the result never grades or awards anything.
    verifyNever(() => repository.finishMockExam(any()));
  });

  testWidgets('0% gets the review tone and offers to see the questions first', (
    tester,
  ) async {
    useTallScreen(tester);
    stubResult(_single(correct: 0, accuracy: 0));
    await pumpResult(tester);

    expect(find.text('Vale revisar alguns pontos'), findsOneWidget);
    expect(find.text('Ver questões erradas'), findsOneWidget);
    expect(find.text('Fazer outro simulado'), findsOneWidget);
    expect(find.text('Voltar para o início'), findsOneWidget);
  });

  testWidgets('100%: perfect, no review button (nothing to review)', (
    tester,
  ) async {
    useTallScreen(tester);
    stubResult(_single(correct: 10, accuracy: 100));
    await pumpResult(tester);

    // Everything right is the app's signature reaction, so it gets its
    // own headline rather than the "excellent" tier's.
    expect(find.text('Perfeito!'), findsOneWidget);
    expect(find.text('100%'), findsWidgets);
    expect(find.text('Ver questões erradas'), findsNothing);
    expect(find.text('Fazer outro simulado'), findsOneWidget);
    // Single subject.
    expect(find.text('Física'), findsOneWidget);
  });

  testWidgets('a load error offers retry, which reads again (never finish)', (
    tester,
  ) async {
    var call = 0;
    when(() => repository.getResult(_examId)).thenAnswer((_) async {
      call++;
      return call == 1
          ? Error(MockExamFailure(MockExamFailureKind.network))
          : const Success(_intermediate);
    });
    await pumpResult(tester);

    expect(find.text('Não foi possível carregar o resultado.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('75,6%'), findsOneWidget);
    verify(() => repository.getResult(_examId)).called(2);
    verifyNever(() => repository.finishMockExam(any()));
  });

  testWidgets('Ver questões erradas opens this exam\'s own review', (
    tester,
  ) async {
    when(
      () => repository.getItems(_examId),
    ).thenAnswer((_) async => const Success([]));
    stubResult(_intermediate);
    await pumpResult(tester);

    await tester.scrollUntilVisible(find.text('Ver questões erradas'), 200);
    await tester.ensureVisible(find.text('Ver questões erradas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver questões erradas'));
    await tester.pumpAndSettle();
    expect(find.byType(MockExamReviewPage), findsOneWidget);
  });

  testWidgets('Fazer outro simulado opens the setup screen', (tester) async {
    when(
      () => repository.getAvailability(),
    ).thenAnswer((_) async => const Success(MockExamAvailability.empty()));
    stubResult(_intermediate);
    await pumpResult(tester);

    await tester.scrollUntilVisible(find.text('Fazer outro simulado'), 200);
    await tester.ensureVisible(find.text('Fazer outro simulado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fazer outro simulado'));
    await tester.pumpAndSettle();
    expect(find.byType(MockExamSetupPage), findsOneWidget);
  });

  testWidgets('Voltar para o início leaves the result', (tester) async {
    stubResult(_intermediate);
    await tester.pumpApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const MockExamResultPage(mockExamId: _examId),
            ),
          ),
          child: const Text('home'),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Voltar para o início'), 200);
    await tester.ensureVisible(find.text('Voltar para o início'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar para o início'));
    await tester.pumpAndSettle();
    expect(find.byType(MockExamResultPage), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('7 subjects fit 360px in dark mode (and in English)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    stubResult(
      MockExamResult(
        mockExamId: _examId,
        questionCount: 180,
        correctCount: 99,
        wrongCount: 80,
        blankCount: 1,
        accuracyPercent: 55,
        xpAwarded: 1800,
        subjectCount: 7,
        bySubject: [
          for (final key in [
            'matematica',
            'geografia',
            'historia',
            'portugues',
            'biologia',
            'fisica',
            'quimica',
          ])
            _line(key, 25, 14, accuracy: 56),
        ],
        byDifficulty: [
          _line('facil', 60, 40, accuracy: 66.7),
          _line('medio', 60, 35, accuracy: 58.3),
          _line('dificil', 60, 24, blank: 1, accuracy: 40),
        ],
      ),
    );

    for (final language in AppLanguage.values) {
      await tester.pumpWidget(
        // Keyed by language: without a key, this tree is structurally
        // identical to the previous iteration's, so Flutter reuses the old
        // BlocProvider's State instead of recreating it -- `create` never
        // runs again after the first iteration, and every later language
        // silently keeps rendering the first one's text.
        BlocProvider<LocaleCubit>(
          key: ValueKey(language),
          create: (_) => LocaleCubit()..emit(language),
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const MockExamResultPage(mockExamId: _examId),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Scroll in small steps until the button shows up -- a single fixed
      // drag distance is fragile across languages, since shorter text
      // (English) lays out a shorter list than longer text (Portuguese,
      // Spanish) and can overshoot the scrollable extent in one jump.
      final backHome = find.text(MockExamStrings(language).backHomeButton);
      for (var i = 0; i < 20 && backHome.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(backHome, findsOneWidget, reason: language.name);
      expect(tester.takeException(), isNull, reason: language.name);
    }
  });

  testWidgets('large text (1.3x) at 360px, dark: no overflow', (tester) async {
    stubResult(_intermediate);
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      BlocProvider<LocaleCubit>(
        create: (_) => LocaleCubit()..emit(AppLanguage.portuguese),
        child: MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const MockExamResultPage(mockExamId: _examId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet: content stays at a readable width', (tester) async {
    tester.view.physicalSize = const Size(1024, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    stubResult(_intermediate);
    await pumpResult(tester);

    final bars = find.byType(LinearProgressIndicator);
    expect(bars, findsWidgets);
    expect(tester.getSize(bars.first).width, lessThanOrEqualTo(640));
  });
}
