import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/admin_pages.dart';
import 'package:aura/features/portal/presentation/pages/dashboard_page.dart';
import 'package:aura/features/portal/presentation/pages/portal_gate.dart';

class _MockApi extends Mock implements PortalApi {}

class _MockSession extends MockCubit<PortalSessionState>
    implements PortalSession {}

class _Loc extends LocaleCubit {
  _Loc() {
    emit(AppLanguage.portuguese);
  }
}

Map<String, dynamic> _dashboard() => {
  'users': {
    'total': 1200,
    'new_in_period': 40,
    'active_in_period': 300,
    'paid_active': 80,
    'trial_active': 50,
    'courtesy_active': 5,
    'premium_active': 140,
    'trials_total': 200,
    'paid_users_ever': 60,
    'students_with_referral': 30,
    'students_without_referral': 1170,
    'partners_active': 4,
    'partners_inactive': 1,
    'verified_emails': 900,
    'trials_expired': 20,
    'subscriptions_expired': 8,
  },
  'study': <String, dynamic>{},
  'finance': {'lucksrei_cents': 123456},
  'series': [
    for (var i = 1; i <= 14; i++)
      {
        'date': '2026-01-${i.toString().padLeft(2, '0')}',
        'signups': i,
        'answers': i * 40,
        'gross_cents': i * 1000,
        'active': i * 3,
        'answered': i * 40,
      },
  ],
};

/// The overview is hosted exactly like in the app: a ShellRoute whose child
/// lives inside PortalShell's scroll view. A bounded Column anywhere in
/// there shows up as an overflow, so this sweeps the window sizes.
void main() {
  const sizes = <(String, Size)>[
    ('phone-small', Size(320, 568)),
    ('phone', Size(390, 844)),
    ('phone-landscape', Size(844, 390)),
    ('tablet', Size(768, 1024)),
    ('laptop', Size(1280, 720)),
    ('desktop', Size(1920, 1080)),
    ('ultrawide', Size(2560, 1080)),
    ('short', Size(1000, 300)),
  ];

  for (final (name, size) in sizes) {
    // 300 px de altura com texto 1,6x não cabe nem a barra lateral: fora do
    // suportado, só 1,0x nessa janela.
    for (final scale in name == 'short' ? [1.0] : [1.0, 1.6]) {
      testWidgets('overview $name x$scale lays out without overflow', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final problems = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (d) {
          final text = d.toString();
          final at = RegExp(r'(lib/[^\n:]*:\d+)').firstMatch(text)?.group(1);
          problems.add('${d.exception.toString().split('\n').first} @ $at');
        };
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final api = _MockApi();
        when(
          () => api.dashboard(any(), any()),
        ).thenAnswer((_) async => _dashboard());
        final session = _MockSession();
        when(() => session.state).thenReturn(
          const PortalSessionState(PortalRole.admin, email: 'a@b.c'),
        );
        final router = GoRouter(
          initialLocation: '/partners',
          routes: [
            ShellRoute(
              builder: (context, state, child) => PortalShell(
                location: state.matchedLocation,
                admin: true,
                signOut: () async {},
                child: child,
              ),
              routes: [
                GoRoute(
                  path: '/partners',
                  builder: (_, _) => const DashboardPage(),
                ),
              ],
            ),
          ],
        );
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>(create: (_) => _Loc()),
              BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
              RepositoryProvider<PortalApi>.value(value: api),
              BlocProvider<PortalSession>.value(value: session),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(DashboardPage), findsOneWidget);
        FlutterError.onError = previous;
        expect(problems.toSet(), isEmpty);
      });
    }
  }

  testWidgets('commercial settings show their fields on a phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(411, 923);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = _MockSession();
    when(
      () => session.state,
    ).thenReturn(const PortalSessionState(PortalRole.admin, email: 'a@b.c'));
    final api = _MockApi();
    when(api.config).thenAnswer(
      (_) async => {
        'enforcement_enabled': true,
        'emergency_disable': false,
        'launch_marker': '2026-12-23T15:44:20Z',
        'trial_hours': 72,
        'essay_min_interval_seconds': 20,
        'offline_ttl_hours_user': 168,
        'offline_ttl_hours_staff': 24,
        'default_commission_bps': 5000,
        'email_verification_required': false,
        'prices': {'monthly_cents': 1990, 'annual_cents': 18990},
        'payout_day': 1,
      },
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LocaleCubit>(create: (_) => _Loc()),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          RepositoryProvider<PortalApi>.value(value: api),
          BlocProvider<PortalSession>.value(value: session),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: PortalShell(
            location: '/partners/settings',
            admin: true,
            signOut: () async {},
            child: const SettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Comissão padrão'), findsOneWidget);
    expect(
      tester
          .getSize(find.widgetWithText(ElevatedButton, 'Salvar alterações'))
          .width,
      lessThan(300),
    );
  });

  testWidgets('overview inside a bounded height scrolls instead of '
      'overflowing', (tester) async {
    tester.view.physicalSize = const Size(411, 923);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = _MockApi();
    when(
      () => api.dashboard(any(), any()),
    ).thenAnswer((_) async => _dashboard());
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LocaleCubit>(create: (_) => _Loc()),
          RepositoryProvider<PortalApi>.value(value: api),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          // Bounded on purpose: no scroll view above, like a bare route.
          home: const Scaffold(body: DashboardPage()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
