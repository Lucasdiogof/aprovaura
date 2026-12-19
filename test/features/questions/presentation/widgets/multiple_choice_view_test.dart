import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_farm_hands_animation.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/repositories/question_report_repository.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';
import 'package:aura/features/questions/presentation/widgets/multiple_choice_view.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/xp/domain/entities/user_xp.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/features/xp/presentation/cubit/xp_state.dart';
import 'package:aura/shared/widgets/aura/aurudo_illustration.dart';
import 'package:aura/shared/widgets/app_button.dart';

import '../../../../helpers/pump_app.dart';
import 'package:aura/features/aurudo_character/aurudo2_flag.dart';

class _MockQuestionRepository extends Mock implements QuestionRepository {}

class _MockProgressRepository extends Mock implements ProgressRepository {}

class _MockFavoritesRepository extends Mock implements FavoritesRepository {}

class _MockQuestionReportRepository extends Mock
    implements QuestionReportRepository {}

class _MockDailyGoalRepository extends Mock implements DailyGoalRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockXpRepository extends Mock implements XpRepository {}

class _MockStreakRepository extends Mock implements StreakRepository {}

void main() {
  // Estes testes conferem o mascote anterior (o fallback do Aurudo 2.0): desligam o 2.0.
  setUp(() => Aurudo2Flag.enabled.value = false);
  tearDown(() => Aurudo2Flag.enabled.value = true);

  group(MultipleChoiceView, () {
    late QuestionRepository questionRepository;
    late ProgressRepository progressRepository;
    late FavoritesRepository favoritesRepository;
    late DailyGoalRepository dailyGoalRepository;
    late AuthRepository authRepository;
    late XpRepository xpRepository;
    late StreakRepository streakRepository;
    late XpCubit xpCubit;
    late StreakCubit streakCubit;
    late SharedPreferences prefs;

    const questionA = Question(
      id: 'q1',
      prompt: 'Capital da França?',
      options: ['Paris', 'Londres', 'Roma', 'Berlim'],
      correctIndex: 0,
    );
    const questionB = Question(
      id: 'q2',
      prompt: 'Capital do Japão?',
      options: ['Pequim', 'Tóquio', 'Seul', 'Bangkok'],
      correctIndex: 1,
    );
    const questions = [questionA, questionB];

    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      questionRepository = _MockQuestionRepository();
      // Server without paging: the cubit loads the whole deck.
      when(
        () => questionRepository.getQuestionPage(
          any(),
          difficulty: any(named: 'difficulty'),
          after: any(named: 'after'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => null);
      progressRepository = _MockProgressRepository();
      favoritesRepository = _MockFavoritesRepository();
      dailyGoalRepository = _MockDailyGoalRepository();
      authRepository = _MockAuthRepository();
      xpRepository = _MockXpRepository();
      streakRepository = _MockStreakRepository();

      when(
        () => questionRepository.getQuestions(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => const Success(questions));
      when(
        () => progressRepository.registerQuestionAnswered(
          questionId: any(named: 'questionId'),
          isCorrect: any(named: 'isCorrect'),
        ),
      ).thenAnswer((_) async => const Success(null));
      when(
        () => favoritesRepository.getFavoriteQuestionIds(any()),
      ).thenAnswer((_) async => const Success(<String>{}));
      when(
        () => dailyGoalRepository.getTodayAnsweredCount(),
      ).thenAnswer((_) async => const Success(0));
      when(
        () => authRepository.currentUser,
      ).thenReturn(const AppUser(id: 'user-1', email: 'a@b.com'));
      when(
        () => xpRepository.awardQuizXp(
          attemptId: any(named: 'attemptId'),
          correctCount: any(named: 'correctCount'),
        ),
      ).thenAnswer((_) async => const Success(UserXp(totalXp: 10)));
      when(() => streakRepository.registerActivityCompletion()).thenAnswer(
        (_) async => const Success(
          Streak(
            currentStreak: 1,
            longestStreak: 1,
            streakBreakVersion: 0,
            seenStreakBreakVersion: 0,
          ),
        ),
      );

      sl.registerLazySingleton<ProgressRepository>(() => progressRepository);
      sl.registerLazySingleton<FavoritesRepository>(() => favoritesRepository);
      sl.registerLazySingleton<QuestionReportRepository>(
        () => _MockQuestionReportRepository(),
      );
      sl.registerLazySingleton<DailyGoalRepository>(() => dailyGoalRepository);
      sl.registerLazySingleton<AuthRepository>(() => authRepository);
      sl.registerSingleton<SharedPreferences>(prefs);

      xpCubit = XpCubit(xpRepository);
      streakCubit = StreakCubit(streakRepository);
    });

    Future<void> pumpQuiz(
      WidgetTester tester, {
      bool awardsRewards = true,
      bool isCorrectionMode = false,
      bool trackProgress = true,
    }) => tester.pumpApp(
      MultipleChoiceView(
        catalogNodeId: 'node-1',
        onEmpty: (_) => const Text('vazio'),
        repository: questionRepository,
        awardsRewards: awardsRewards,
        isCorrectionMode: isCorrectionMode,
        trackProgress: trackProgress,
      ),
      providers: [
        BlocProvider<XpCubit>.value(value: xpCubit),
        BlocProvider<StreakCubit>.value(value: streakCubit),
      ],
    );

    test('question prompt size decreases with length and has a floor', () {
      expect(questionPromptFontSize('a' * 160), 18);
      expect(questionPromptFontSize('a' * 161), 16);
      expect(questionPromptFontSize('a' * 351), 15);
      expect(questionPromptFontSize('a' * 651), 14);
      expect(questionPromptFontSize('a' * 1001), 13);
      expect(questionPromptFontSize('a' * 5000), 13);
    });

    testWidgets('previous question is separate from exiting the session', (
      tester,
    ) async {
      await tester.pumpApp(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: MultipleChoiceView(
                      catalogNodeId: 'node-1',
                      repository: questionRepository,
                      awardsRewards: false,
                      onEmpty: (_) => const Text('vazio'),
                    ),
                  ),
                ),
              ),
              child: const Text('Abrir estudo'),
            ),
          ),
        ),
        providers: [
          BlocProvider<XpCubit>.value(value: xpCubit),
          BlocProvider<StreakCubit>.value(value: streakCubit),
        ],
      );
      await tester.tap(find.text('Abrir estudo'));
      await tester.pumpAndSettle();
      bool enabled(Type t) =>
          tester.widget<ButtonStyleButton>(find.byType(t)).onPressed != null;
      expect(enabled(OutlinedButton), isFalse); // first question
      expect(enabled(ElevatedButton), isFalse); // not answered yet
      await tester.tap(find.text('Paris'));
      await tester.pumpAndSettle();
      expect(enabled(ElevatedButton), isTrue);
      await tester.tap(find.text('Próxima'));
      await tester.pumpAndSettle();
      expect(find.text(questionB.prompt), findsOneWidget);
      expect(enabled(OutlinedButton), isTrue);
      expect(find.text('Ver resultado'), findsOneWidget); // last question

      await tester.tap(find.text('Anterior'));
      await tester.pumpAndSettle();
      expect(find.text(questionA.prompt), findsOneWidget);
      await tester.tap(find.text('Próxima'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Continuar estudando'), findsOneWidget);
      await tester.tap(find.text('Continuar estudando'));
      await tester.pumpAndSettle();
      expect(find.text(questionB.prompt), findsOneWidget);

      expect(find.byIcon(Icons.close_rounded), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Sair do estudo'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir estudo'), findsOneWidget);
      verify(
        () => progressRepository.registerQuestionAnswered(
          questionId: 'q1',
          isCorrect: true,
        ),
      ).called(1);
    });

    // Answers every question, correctly or not per [correct], and lands on
    // the finished screen. Options are found by their own text rather than
    // index, since the cubit reshuffles them on every load().
    Future<void> answerAll(
      WidgetTester tester, {
      required List<bool> correct,
    }) async {
      for (var i = 0; i < correct.length; i++) {
        await tester.pump();
        final question = i == 0 ? questionA : questionB;
        final answered = correct[i]
            ? question.options[question.correctIndex]
            : question.options[(question.correctIndex + 1) %
                  question.options.length];
        await tester.tap(find.text(answered));
        await tester.pump();
        await tester.pump();
        final isLast = i == correct.length - 1;
        await tester.tap(find.text(isLast ? 'Ver resultado' : 'Próxima'));
        await tester.pump();
      }
      // Lets the reward-await chain (XP/streak/daily-goal) and the
      // reaction-resolve setState settle.
      await tester.pumpAndSettle();
    }

    testWidgets('a five-option question shows letters A-E, grades the fifth '
        'option and fits 360px with long texts', (tester) async {
      final long = 'Alternativa muito longa ' * 8;
      final five = Question(
        id: 'q5',
        prompt: 'Cinco alternativas? ${'texto ' * 40}',
        options: ['${long}A', '${long}B', '${long}C', '${long}D', '${long}E'],
        correctIndex: 4,
      );
      when(
        () => questionRepository.getQuestions(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => Success([five]));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpQuiz(tester);
      await tester.pump();

      for (final letter in ['A', 'B', 'C', 'D', 'E']) {
        expect(find.text(letter), findsOneWidget);
      }
      expect(find.text('F'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('${long}E'));
      await tester.pump();
      await tester.tap(find.text('${long}E'));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      verify(
        () => progressRepository.registerQuestionAnswered(
          questionId: 'q5',
          isCorrect: true,
        ),
      ).called(1);
    });

    testWidgets('a 1,500-character prompt at 2x system text scale never '
        'cuts the text and keeps both footer buttons on screen', (
      tester,
    ) async {
      final prompt = 'Enunciado extremamente longo. ' * 50;
      final q = Question(
        id: 'qlong',
        prompt: prompt,
        options: ['um', 'dois', 'três', 'quatro'],
        correctIndex: 0,
      );
      when(
        () => questionRepository.getQuestions(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => Success([q]));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await pumpQuiz(tester);
      await tester.pump();

      expect(find.text(prompt), findsOneWidget); // whole text, not truncated
      expect(find.text('Anterior'), findsOneWidget);
      expect(find.text('Ver resultado'), findsOneWidget);
      final prev = tester.getRect(find.byType(OutlinedButton));
      final next = tester.getRect(find.byType(ElevatedButton));
      expect(prev.height, next.height);
      expect(prev.width, closeTo(next.width, 0.5));
      expect(next.bottom, lessThanOrEqualTo(640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('10/10 (all correct) plays perfectFarmAura', (tester) async {
      await pumpQuiz(tester);
      await answerAll(tester, correct: [true, true]);

      expect(find.byType(AurudoFarmHandsAnimation), findsOneWidget);
      expect(find.text('Perfeito!'), findsOneWidget);
      verify(
        () => xpRepository.awardQuizXp(
          attemptId: any(named: 'attemptId'),
          correctCount: 2,
        ),
      ).called(1);
      verify(() => streakRepository.registerActivityCompletion()).called(1);
    });

    testWidgets('result screen: tall screens grow the mascot, short ones keep '
        'the base size, buttons always stay on screen', (tester) async {
      addTearDown(tester.view.reset);
      final mascot = <double>[];
      for (final h in [600.0, 700.0, 900.0]) {
        tester.view.physicalSize = Size(360, h);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(const SizedBox());
        await pumpQuiz(tester);
        await answerAll(tester, correct: [false, false]);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'altura $h');
        mascot.add(tester.getSize(find.byType(AurudoIllustration)).width);
        for (final label in ['Tentar novamente', 'Sair']) {
          final r = tester.getRect(find.text(label));
          expect(r.bottom, lessThanOrEqualTo(h), reason: '$label em $h');
        }
      }
      expect(mascot[2], greaterThan(mascot[0]));
      expect(mascot[2], lessThanOrEqualTo(176 * 1.01));
    });

    testWidgets('a non-perfect result never claims perfectFarmAura', (
      tester,
    ) async {
      await pumpQuiz(tester);
      await answerAll(tester, correct: [true, false]);

      expect(find.byType(AurudoFarmHandsAnimation), findsNothing);
    });

    testWidgets('a weak result never uses frustrated, and reaches studying', (
      tester,
    ) async {
      await pumpQuiz(tester);
      await answerAll(tester, correct: [false, false]);

      expect(
        find.byWidgetPredicate(
          (w) => w is AurudoIllustration && w.pose == AurudoPose.frustrated,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is AurudoIllustration && w.pose == AurudoPose.studying,
        ),
        findsOneWidget,
      );
    });

    testWidgets('perfect + level up shows the level-up badge alongside it', (
      tester,
    ) async {
      when(
        () => xpRepository.awardQuizXp(
          attemptId: any(named: 'attemptId'),
          correctCount: any(named: 'correctCount'),
        ),
      ).thenAnswer((_) async => const Success(UserXp(totalXp: 720)));
      // Before: level 7 (690 XP). After the award above: level 8 (720 XP).
      xpCubit.emit(const XpLoaded(UserXp(totalXp: 690)));

      await pumpQuiz(tester);
      await answerAll(tester, correct: [true, true]);

      expect(find.text('Perfeito!'), findsOneWidget);
      expect(find.text('Nível 8'), findsOneWidget);
    });

    testWidgets(
      'a correction-mode (error review) session never awards rewards or shows badges',
      (tester) async {
        await pumpQuiz(
          tester,
          awardsRewards: false,
          isCorrectionMode: true,
          trackProgress: true,
        );
        await answerAll(tester, correct: [true, true]);

        expect(find.text('Revisão concluída!'), findsOneWidget);
        expect(find.byType(AurudoFarmHandsAnimation), findsOneWidget);
        verifyNever(
          () => xpRepository.awardQuizXp(
            attemptId: any(named: 'attemptId'),
            correctCount: any(named: 'correctCount'),
          ),
        );
        verifyNever(() => streakRepository.registerActivityCompletion());
      },
    );

    testWidgets('reduced motion shows the final state almost immediately', (
      tester,
    ) async {
      await tester.pumpApp(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MultipleChoiceView(
            catalogNodeId: 'node-1',
            onEmpty: (_) => const Text('vazio'),
            repository: questionRepository,
          ),
        ),
        providers: [
          BlocProvider<XpCubit>.value(value: xpCubit),
          BlocProvider<StreakCubit>.value(value: streakCubit),
        ],
      );
      await answerAll(tester, correct: [true, true]);

      expect(find.text('Perfeito!'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets(
      'marks the attempt as celebrated in the current user\'s reaction ledger',
      (tester) async {
        await pumpQuiz(tester);
        await answerAll(tester, correct: [true, true]);

        final raw = prefs.getString('aurudo_reaction_ledger_v1_user-1');
        expect(raw, isNotNull);
        final data = jsonDecode(raw!) as Map<String, dynamic>;
        expect((data['recentAttempts'] as List), isNotEmpty);
      },
    );

    testWidgets('retrying starts a new attempt and reaches finished again', (
      tester,
    ) async {
      await pumpQuiz(tester);
      await answerAll(tester, correct: [false, false]);

      await tester.ensureVisible(find.text('Tentar novamente'));
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      await answerAll(tester, correct: [true, true]);

      expect(find.text('Perfeito!'), findsOneWidget);
    });
  });
}
