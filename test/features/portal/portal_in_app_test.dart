import 'dart:async';
import 'dart:convert';

import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/portal_gate.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';
import 'package:aura/shared/widgets/app_back_button.dart';
import 'package:aura/shared/widgets/app_splash.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide LocalStorage;

import '../../helpers/fakes.dart';

class _Auth extends FakeAuthRepository {
  AppUser? user = const AppUser(id: 'u1', email: 'a@b.c');
  @override
  AppUser? get currentUser => user;
  @override
  Future<void> signOut() async => user = null;
}

class _Loc extends LocaleCubit {
  _Loc() {
    emit(AppLanguage.portuguese);
  }
}

/// O servidor: papéis da conta e queda de rede.
class _Server {
  var roles = {'admin': true, 'partner': false};
  var online = true;
  var silent = false;
  final urls = <Uri>[];

  late final client = SupabaseClient(
    'https://x.supabase.co',
    'k',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((r) async {
      urls.add(r.url);
      if (!online) throw http.ClientException('offline');
      if (silent) await Completer<void>().future;
      final body = switch (r.url.pathSegments.last) {
        'get_my_access' => {'roles': roles},
        'admin_pending_change_count' => 0,
        'partner_me' => {'active': true},
        _ => null,
      };
      return http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json'},
        request: r,
      );
    }),
  );
}

void main() {
  late _Auth auth;
  late _Server server;
  late GoRouter router;

  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    auth = _Auth();
    await sl.reset();
    sl
      ..registerSingleton<AuthRepository>(auth)
      ..registerSingleton<SupabaseClient>(server.client)
      ..registerSingleton<AccessCubit>(fakeAccessCubit());
    addTearDown(sl.reset);
    router = GoRouter(
      initialLocation: '/home',
      observers: [appRouteObserver],
      redirect: (_, s) => authRedirect(
        hasSession: auth.currentUser != null,
        location: s.matchedLocation,
        fullLocation: s.uri.toString(),
        next: s.uri.queryParameters['next'],
      ),
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () => context.push<void>('/partners'),
                      child: const Text('ABRIR'),
                    ),
                  ),
                ),
              ),
              child: const Text('PERFIL'),
            ),
          ),
        ),
        GoRoute(path: '/login', builder: (_, _) => const Text('LOGIN')),
        ShellRoute(
          builder: (_, state, child) =>
              PortalGate(location: state.matchedLocation, child: child),
          routes: [
            GoRoute(
              path: '/partners',
              builder: (_, _) => const Text('INICIO', key: Key('p')),
            ),
            GoRoute(
              path: '/partners/users',
              builder: (context, _) => TextButton(
                onPressed: () => portalGo(context, '/partners/users/7'),
                child: const Text('LISTA'),
              ),
            ),
            GoRoute(
              path: '/partners/users/:id',
              builder: (context, s) => TextButton(
                onPressed: () => portalGo(context, '/partners/users'),
                child: Text('DETALHE ${s.pathParameters['id']}'),
              ),
            ),
            GoRoute(
              path: '/partners/profile',
              builder: (_, _) => const Text('MEU PERFIL'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LocaleCubit>(create: (_) => _Loc()),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.tap(find.text('PERFIL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ABRIR'));
    // O loader de brilhos anima sem parar: pumpAndSettle só depois dele.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip(RegExp(r'^Men[uú]$')));
    await settle(tester);
    await tester.tap(find.text(item));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Finder back() => find.byType(AppBackButton).hitTestable();

  setUp(() => server = _Server());

  testWidgets('abre por cima do Perfil, navega e volta página a página', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Portal administrativo'), findsOneWidget);
    expect(find.text('INICIO'), findsOneWidget);
    // Uma barra só: sem o cabeçalho da web (idioma, tema e conta).
    expect(find.byType(DropdownButton<AppLanguage>), findsNothing);

    await menu(tester, 'Usuários');
    await tester.tap(find.text('LISTA'));
    await settle(tester);
    expect(find.text('DETALHE 7'), findsOneWidget);

    await tester.tap(back());
    await settle(tester);
    expect(find.text('LISTA'), findsOneWidget);

    // Botão/gesto do sistema.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('INICIO'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(PortalGate), findsNothing);
    expect(find.text('ABRIR').hitTestable(), findsOneWidget);
    expect(auth.currentUser, isNotNull);

    // Reabrir não pede login.
    await tester.tap(find.text('ABRIR'));
    await settle(tester);
    expect(find.text('INICIO'), findsOneWidget);
    await close(tester);
  });

  testWidgets('barra e menu seguem o idioma do app', (tester) async {
    await open(tester);
    final locale = tester.element(find.byType(PortalGate)).read<LocaleCubit>();
    for (final (language, title, users) in [
      (AppLanguage.english, 'Admin portal', 'Users'),
      (AppLanguage.spanish, 'Portal administrativo', 'Usuarios'),
    ]) {
      await locale.setLanguage(language);
      await settle(tester);
      expect(find.text(title), findsOneWidget);
      await menu(tester, users);
      expect(find.text('LISTA'), findsOneWidget);
      await tester.tap(back());
      await settle(tester);
    }
    await close(tester);
  });

  testWidgets('voltar a uma página já visitada não cria vaivém', (
    tester,
  ) async {
    await open(tester);
    await menu(tester, 'Usuários');
    await tester.tap(find.text('LISTA'));
    await settle(tester);
    await tester.tap(find.text('DETALHE 7')); // "Voltar" da própria página
    await settle(tester);
    await tester.tap(back());
    await settle(tester);
    expect(find.text('INICIO'), findsOneWidget);
    await close(tester);
  });

  testWidgets('voltar do sistema com o menu aberto só fecha o menu', (
    tester,
  ) async {
    await open(tester);
    await menu(tester, 'Usuários');
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('LISTA'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
    await close(tester);
  });

  testWidgets('gesto do iOS volta uma página e depois ao Perfil', (
    tester,
  ) async {
    await open(tester);
    await menu(tester, 'Usuários');
    await tester.flingFrom(const Offset(4, 400), const Offset(300, 0), 1200);
    await settle(tester);
    expect(find.text('INICIO'), findsOneWidget);
    await tester.flingFrom(const Offset(4, 400), const Offset(300, 0), 1200);
    await settle(tester);
    expect(find.byType(PortalGate), findsNothing);
    await close(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('conta comum é barrada na rota e volta ao Perfil', (
    tester,
  ) async {
    server.roles = {'admin': false, 'partner': false};
    await open(tester);
    expect(find.text('Acesso restrito'), findsOneWidget);
    expect(find.text('INICIO'), findsNothing);
    await tester.tap(find.text('Abrir o aplicativo'));
    await settle(tester);
    expect(find.text('ABRIR').hitTestable(), findsOneWidget);
    await close(tester);
  });

  testWidgets('voltar do sistema antes de confirmar o papel volta ao Perfil', (
    tester,
  ) async {
    server.online = false;
    await open(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(PortalGate), findsNothing);
    expect(find.text('ABRIR').hitTestable(), findsOneWidget);
    await close(tester);
  });

  testWidgets('permissão retirada com o portal aberto fecha o portal', (
    tester,
  ) async {
    await open(tester);
    await menu(tester, 'Usuários');
    server.roles = {'admin': false, 'partner': false};
    await tester.pump(const Duration(minutes: 5));
    await settle(tester);
    expect(find.text('LISTA'), findsNothing);
    expect(find.text('Acesso restrito'), findsOneWidget);
    await close(tester);
  });

  testWidgets('sem conexão mostra erro e recupera ao tentar de novo', (
    tester,
  ) async {
    server.online = false;
    await open(tester);
    await settle(tester);
    expect(find.text('Sem conexão'), findsOneWidget);
    expect(back(), findsOneWidget);
    server.online = true;
    await tester.tap(find.text('Tentar de novo'));
    await settle(tester);
    expect(find.text('INICIO'), findsOneWidget);
    await close(tester);
  });

  testWidgets('servidor que não responde vira erro, não espera eterna', (
    tester,
  ) async {
    server.silent = true;
    await open(tester);
    expect(find.text('Sem conexão'), findsNothing);
    await tester.pump(kRequestTimeout);
    await settle(tester);
    expect(find.text('Sem conexão'), findsOneWidget);
    await close(tester);
  });

  test('falha de rede ao renovar o token não encerra a sessão', () async {
    var lost = 0;
    Object error = AuthRetryableFetchException();
    final api = PortalApi(
      SupabaseClient(
        'https://x.supabase.co',
        'k',
        accessToken: () async => throw error,
      ),
      onSessionLost: () => lost++,
    );
    await expectLater(api.me(), throwsA(isA<PortalException>()));
    expect(lost, 0);
    error = const AuthException('revoked');
    await expectLater(api.me(), throwsA(isA<PortalException>()));
    expect(lost, 1);
  });

  testWidgets('sair da conta vai ao login sem guardar o portal como destino', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.ensureVisible(find.text('Sair da conta'));
    await tester.tap(find.text('Sair da conta'));
    await settle(tester);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(router.state.uri.toString(), '/login');
    await close(tester);
  });

  testWidgets('nenhuma chamada do portal leva token na URL', (tester) async {
    await open(tester);
    expect(server.urls, isNotEmpty);
    for (final u in server.urls) {
      expect(u.toString().toLowerCase(), isNot(contains('token')));
    }
    await close(tester);
  });

  testWidgets('a splash não mexe no endereço pedido ao navegador', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (c) async {
        calls.add(c.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
    await tester.pumpWidget(const AppSplash());
    await tester.pump();
    expect(calls, isEmpty);
    await close(tester);
  });
}
