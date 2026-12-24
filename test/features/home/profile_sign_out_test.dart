import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/pages/home_shell_page.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/profile/presentation/pages/profile_page.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';

import '../../../integration_test/perf/perf_support.dart';
import '../../helpers/fakes.dart';

class _Auth extends FakeAuthRepository {
  var signedOut = false;
  @override
  Future<void> signOut() async => signedOut = true;
}

/// O Perfil é aberto por cima da Home, como no app: só a rota /home tem o AuthCubit.
void main() {
  testWidgets('Sair pelo Perfil aberto na Home encerra a sessão', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await bootstrap(FakeBackend(latency: Duration.zero));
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
    final auth = _Auth();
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
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: GoRouter(
            initialLocation: '/home',
            observers: [appRouteObserver],
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => BlocProvider(
                  create: (_) => AuthCubit(auth),
                  child: const HomeShellPage(
                    user: AppUser(id: 'u1', email: 'a@b.c'),
                  ),
                ),
              ),
              GoRoute(path: '/login', builder: (_, _) => const Text('LOGIN')),
            ],
          ),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    await tester.tap(find.byIcon(Icons.person_outline).first);
    await settle();
    expect(find.byType(ProfilePage), findsOneWidget);
    await tester.ensureVisible(find.text('Sair').first);
    await settle();
    await tester.tap(find.text('Sair').first);
    await settle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sair'));
    await settle();
    expect(tester.takeException(), isNull);
    expect(auth.signedOut, isTrue);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
