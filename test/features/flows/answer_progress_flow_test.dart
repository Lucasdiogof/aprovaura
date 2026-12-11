import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/home/presentation/pages/home_shell_page.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/questions/presentation/widgets/quiz_answer_option.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/shared/widgets/app_button.dart';

import '../../../integration_test/perf/perf_support.dart';

/// The person opens a subject, answers a whole topic and goes back: every
/// screen that shows progress must show the new numbers, without a restart.
/// Server state is simulated (answers are recorded, counts derive from them).
void main() {
  testWidgets('answering a topic updates topic bars, Home counts and stats', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final backend = FakeBackend(latency: const Duration(milliseconds: 20));
    final answered = <String, bool>{}; // question id -> correct
    String topicOf(String qid) => qid.split('|').first;
    backend.hook = (name, p) {
      switch (name) {
        case 'catalog_children':
        case 'catalog_children_with_difficulty':
          return p['p_parent'] == null
              ? [
                  {'id': 'T1', 'title': 'Tema 1', 'description': null},
                  {'id': 'T2', 'title': 'Tema 2', 'description': null},
                ]
              : <dynamic>[];
        case 'get_catalog_questions':
          final t = p['p_catalog_node_id'] as String;
          return [
            for (var i = 0; i < 4; i++)
              {
                ...FakeBackend.question(i),
                'id': '$t|q$i',
                'prompt': 'Pergunta $i?',
                'options': ['alfa', 'beta', 'gama', 'delta', 'epsilon'],
                'catalog_node_id': t,
                'correct_index': i < 2 ? 0 : 1, // option 0: 2 right, 2 wrong
              },
          ];
        case 'register_question_answered':
          answered[p['p_question_id'] as String] = p['p_is_correct'] as bool;
          return <dynamic>[];
        case 'catalog_node_progress':
        case 'catalog_node_progress_by_category':
          return [
            for (final id in p['p_node_ids'] as List)
              {
                'node_id': id,
                'completed': answered.keys
                    .where((q) => topicOf(q) == id)
                    .length,
                'total': 4,
              },
          ];
        case 'get_daily_question_count':
          return answered.length;
        case 'get_profile_stats':
          return [
            {
              'total_answered': answered.length,
              'correct_answered': answered.values.where((c) => c).length,
            },
          ];
        case 'list_pending_error_topics':
          final wrong = answered.entries.where((e) => !e.value).length;
          return wrong == 0
              ? <dynamic>[]
              : [
                  {
                    'catalog_node_id': 'T1',
                    'subject': 'portugues',
                    'title': 'Tema 1',
                    'parent_title': null,
                    'wrong_count': wrong,
                  },
                ];
      }
      return null;
    };

    await bootstrap(backend);
    sl
      ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
      ..registerLazySingleton<AppBlockingLoadingCubit>(
        AppBlockingLoadingCubit.new,
      )
      ..registerLazySingleton<StreakCubit>(
        () => StreakCubit(sl<StreakRepository>()),
      )
      ..registerLazySingleton<XpCubit>(() => XpCubit(sl<XpRepository>()))
      ..registerLazySingleton<HomeSummaryCubit>(
        () => HomeSummaryCubit(
          sl<DailyGoalRepository>(),
          sl<ErrorReviewRepository>(),
          sl<FavoritesRepository>(),
          sl<MockExamRepository>(),
        ),
      );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: sl<ThemeCubit>()),
          BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
          BlocProvider.value(value: sl<StreakCubit>()),
          BlocProvider.value(value: sl<XpCubit>()),
          BlocProvider.value(value: sl<AccessCubit>()),
          BlocProvider.value(value: sl<AppBlockingLoadingCubit>()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          navigatorObservers: [appRouteObserver],
          home: const HomeShellPage(
            user: AppUser(id: 'u1', email: 'a@b.c'),
          ),
        ),
      ),
    );
    Future<void> settle([int ms = 600]) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle(1500);

    // Practice tab -> first subject -> first topic.
    await tester.tap(find.text('Praticar').last);
    await settle();
    await tester.tap(find.byType(SubjectCard).first, warnIfMissed: false);
    await settle(1200);
    expect(find.text('Tema 1'), findsOneWidget);
    await tester.tap(find.text('Tema 1'));
    await settle(1200);

    // Answer the 4 questions picking the stored first option ('alfa') each
    // time. The options are shuffled on screen, so it is found by its text,
    // never by position (the position made the number of wrong answers random).
    for (var i = 0; i < 4; i++) {
      final opt = find.widgetWithText(QuizAnswerOption, 'alfa');
      expect(opt, findsWidgets, reason: 'question ${i + 1} should be shown');
      await tester.ensureVisible(opt.first);
      await tester.tap(opt.first);
      await settle(400);
      // "Próxima" / "Ver resultado"
      final next = find.byType(AppButton);
      await tester.tap(next.last, warnIfMissed: false);
      await settle(800);
    }
    expect(answered.length, 4, reason: 'every answer was sent to the server');

    // Back out to the topic list, then to Home.
    for (var i = 0; i < 4; i++) {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (!nav.canPop()) break;
      nav.pop();
      await settle(700);
      if (find.text('Tema 1').evaluate().isNotEmpty) break;
    }
    expect(find.text('Tema 1'), findsOneWidget);
    // Tema 1 is complete (4 of 4) -> "Concluído"; Tema 2 untouched.
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    expect(texts.where((t) => t == 'Concluído').length, 1, reason: '$texts');

    // Leave the subject; the shell refreshes Home on return.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await settle(1200);
    final home = sl<HomeSummaryCubit>().state as HomeSummaryLoaded;
    expect(home.dailyGoal!.answered, 4, reason: 'daily goal after answering');
    expect(home.pendingErrorsCount, 2, reason: 'two wrong answers pending');
  });
}
