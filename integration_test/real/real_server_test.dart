import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/config/env_config.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/home/presentation/pages/home_shell_page.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/presentation/widgets/quiz_answer_option.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/main.dart' show auraClientHeader, auraOptionsMaxHeader;
import 'package:aura/shared/widgets/app_button.dart';

/// Runs the real screens against the real server with a QA account.
/// The session is a refresh token pushed to /data/local/tmp/qa_session.json
/// (see docs/PERFORMANCE.md); nothing here ever sees a password.
/// Writes real progress for that account (answers one topic).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('real server flows', (tester) async {
    final out = <String, Object>{};
    final session =
        jsonDecode(File('/data/local/tmp/qa_session.json').readAsStringSync())
            as Map<String, dynamic>;
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    final client = Supabase.instance.client;
    client.rest.headers[auraClientHeader] = '1';
    client.rest.headers[auraOptionsMaxHeader] = '5';
    await client.auth.setSession(session['refresh_token'] as String);
    final user = client.auth.currentUser!;

    sl.registerSingleton<SharedPreferences>(
      await SharedPreferences.getInstance(),
    );
    sl
      ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
      ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
      ..registerLazySingleton<AppBlockingLoadingCubit>(
        AppBlockingLoadingCubit.new,
      );
    registerSupabaseDependencies();
    wireOfflineSupport();
    wireAccessSupport();
    sl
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

    Future<double> until(Finder f, {int ms = 20000}) async {
      final sw = Stopwatch()..start();
      while (f.evaluate().isEmpty && sw.elapsedMilliseconds < ms) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return sw.elapsedMicroseconds / 1000;
    }

    Future<void> settle([int ms = 700]) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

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
          home: HomeShellPage(
            user: AppUser(id: user.id, email: 'qa'),
          ),
        ),
      ),
    );
    await settle(2500);
    final summary0 = sl<HomeSummaryCubit>().state;
    out['home_loaded'] = summary0 is HomeSummaryLoaded;
    out['home_goal_answered_before'] = summary0 is HomeSummaryLoaded
        ? summary0.dailyGoal?.answered ?? -1
        : -2;

    // Practice tab, each objective: time until the subject cards show.
    final nb = find.byType(NavigationBar);
    final tabIcons = find.descendant(
      of: nb.evaluate().isEmpty ? find.byType(Scaffold) : nb,
      matching: find.byType(InkResponse),
    );
    await tester.tap(tabIcons.at(1));
    await settle(300);
    final cards = find.byType(SubjectCard);
    final practice = <String, Object>{};
    for (final c in ContentCategory.values) {
      final sw = Stopwatch()..start();
      await sl<ContentCategoryCubit>().select(c);
      await tester.pump();
      await until(cards);
      practice[c.dbValue] = {
        'ms_to_cards': sw.elapsedMilliseconds,
        'cards_built': cards.evaluate().length,
      };
      await settle(600);
    }
    out['practice_by_objective'] = practice;

    // Subjects of the current objective: open, time to first topic, back.
    await sl<ContentCategoryCubit>().select(ContentCategory.enem);
    await settle(1200);
    final subjects = <Object>[];
    final tiles = find.byWidgetPredicate(
      (w) => w.runtimeType.toString().startsWith('CatalogNodeTile'),
    );
    for (var i = 0; i < 4; i++) {
      final card = cards.at(i);
      await tester.ensureVisible(card);
      await settle(200);
      final sw = Stopwatch()..start();
      await tester.tap(card, warnIfMissed: false);
      await tester.pump();
      final first = await until(tiles, ms: 15000);
      final shown = tiles.evaluate().isNotEmpty;
      await settle(500);
      subjects.add({
        'index': i,
        'first_visit_ms': first.round(),
        'tiles': shown,
      });
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (nav.canPop()) nav.pop();
      await settle(500);
      final sw2 = Stopwatch()..start();
      await tester.tap(card, warnIfMissed: false);
      await tester.pump();
      final again = await until(tiles, ms: 15000);
      subjects.add({'index': i, 'return_visit_ms': again.round()});
      sw.stop();
      sw2.stop();
      await settle(500);
      if (nav.canPop()) nav.pop();
      await settle(500);
    }
    out['subjects'] = subjects;

    // Answer a topic of the first subject: drill down to a question.
    final rootIds = switch (await sl<CatalogRepository>().getChildren(
      subject: 'portugues',
    )) {
      Success(:final data) => [for (final n in data) n.id],
      _ => <String>[],
    };
    Future<int> completedSum() async =>
        switch (await sl<ProgressRepository>().getBatchProgress(rootIds)) {
          Success(:final data) => data.values.fold<int>(
            0,
            (sum, p) => sum + p.completed,
          ),
          _ => -1,
        };

    out['portugues_root_topics'] = rootIds.length;
    final completedBefore = await completedSum();
    final statsBefore = await sl<ProgressRepository>().getProfileStats();

    await tester.tap(cards.first, warnIfMissed: false);
    await settle(2000);
    final opt = find.byType(QuizAnswerOption);
    var depth = 0;
    while (opt.evaluate().isEmpty && depth < 5) {
      final tile = find.byWidgetPredicate(
        (w) =>
            w.runtimeType.toString().startsWith('Catalog') &&
            w.runtimeType.toString().endsWith('Tile'),
      );
      if (tile.evaluate().isEmpty) break;
      await tester.tap(tile.first, warnIfMissed: false);
      await settle(2500);
      depth++;
    }
    out['reached_question'] = opt.evaluate().isNotEmpty;
    out['depth'] = depth;
    var answered = 0;
    if (opt.evaluate().isNotEmpty) {
      for (var i = 0; i < 6; i++) {
        if (opt.evaluate().isEmpty) break;
        await tester.ensureVisible(opt.first);
        await tester.tap(opt.first, warnIfMissed: false);
        answered++;
        await settle(500);
        final next = find.byType(AppButton);
        if (next.evaluate().isEmpty) break;
        await tester.tap(next.last, warnIfMissed: false);
        await settle(1200);
      }
    }
    out['answered_in_ui'] = answered;
    await settle(2000);

    // Back to the shell: Home refreshes on its own.
    for (var i = 0; i < 8; i++) {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (!nav.canPop()) break;
      nav.pop();
      await settle(900);
    }
    await settle(3000);
    final summary1 = sl<HomeSummaryCubit>().state;
    out['home_goal_answered_after'] = summary1 is HomeSummaryLoaded
        ? summary1.dailyGoal?.answered ?? -1
        : -2;
    out['completed_before'] = completedBefore;
    out['completed_after'] = await completedSum();
    final statsAfter = await sl<ProgressRepository>().getProfileStats();
    int total(Object? r) =>
        r is Success ? (r.data as dynamic).totalAnswered as int : -1;
    out['stats_total_before'] = total(statsBefore);
    out['stats_total_after'] = total(statsAfter);

    binding.reportData = out;
  });
}
