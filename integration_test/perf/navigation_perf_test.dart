import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/catalog/presentation/pages/catalog_list_page.dart';
import 'package:aura/features/error_review/presentation/pages/error_review_list_page.dart';
import 'package:aura/features/favorites/presentation/pages/favorites_list_page.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/pages/home_shell_page.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';

import 'perf_support.dart';

/// 100 alternating navigations between the shell tabs and pushed screens
/// (topics, favorites, error review), watching memory, requests and frames.
/// Run with `PERF_NAME=navigation` (see docs/PERFORMANCE.md).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('navigation perf', (tester) async {
    final backend = FakeBackend();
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

    final nav = GlobalKey<NavigatorState>();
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
          navigatorKey: nav,
          theme: AppTheme.light,
          home: const HomeShellPage(
            user: AppUser(id: 'u1', email: 'a@b.c'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final out = <String, Object>{};
    final tabs = ['Início', 'Praticar', 'Perfil'];
    Future<void> tab(int i) async {
      final nb = find.byType(NavigationBar);
      final icons = find.descendant(
        of: nb.evaluate().isEmpty ? find.byType(Scaffold) : nb,
        matching: find.byType(InkResponse),
      );
      if (icons.evaluate().length > i) await tester.tap(icons.at(i));
      await tester.pump(const Duration(milliseconds: 120));
    }

    Future<void> push(Widget page) async {
      nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => page));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> pop() async {
      nav.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 350));
    }

    // Idle cost per tab: frames drawn in 3 s with nothing happening. A tab
    // that keeps drawing while the others sit hidden shows up here.
    final idle = <String, Object>{};
    for (var t = 0; t < 3; t++) {
      await tab(t);
      await tester.pump(const Duration(seconds: 1));
      idle[tabs[t]] = await frames(
        () => Future<void>.delayed(const Duration(seconds: 3)),
      );
    }
    out['idle_3s_per_tab'] = idle;

    final rss = <int>[];
    backend.calls.clear();
    final stats0 = rssMb();
    out['frames'] = await frames(() async {
      for (var i = 0; i < 100; i++) {
        switch (i % 5) {
          case 0:
            await tab(i ~/ 5 % 3);
          case 1:
            await push(const FavoritesListPage());
            await pop();
          case 2:
            await push(const ErrorReviewListPage());
            await pop();
          case 3:
            await push(
              CatalogListPage(
                subject: subjectFromKey('portugues'),
                title: 'Português',
              ),
            );
            await pop();
          default:
            await tab((i ~/ 5 + 1) % 3);
        }
        if (i % 10 == 9) rss.add(rssMb());
      }
    });
    out['tabs_label'] = tabs;
    out['rss_mb'] = {'start': stats0, 'every_10_cycles': rss, 'end': rssMb()};
    out['requests_total_100_cycles'] = backend.snapshotCalls();
    binding.reportData = out;
  });
}
