import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';
import 'package:aura/features/profile/domain/entities/user_profile.dart';
import 'package:aura/features/profile/domain/repositories/profile_repository.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/features/profile/presentation/pages/goal_settings_page.dart';
import 'package:aura/features/profile/presentation/pages/my_account_page.dart';
import 'package:aura/features/profile/presentation/pages/profile_page.dart';
import 'package:aura/features/profile/presentation/pages/settings_page.dart';
import 'package:aura/features/profile/presentation/widgets/delete_account_tile.dart';
import 'package:aura/features/profile/presentation/widgets/profile_photo.dart';
import 'package:aura/features/profile/presentation/widgets/settings_group.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/shared/widgets/app_loading_overlay.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import '../../../../helpers/fakes.dart';
import 'package:aura/features/partners/domain/repositories/partners_repository.dart';

class _FakePicker extends ImagePickerPlatform {
  _FakePicker(this.bytes);

  final Uint8List? bytes;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => bytes == null ? null : XFile.fromData(bytes!);
}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProgressRepository extends Mock implements ProgressRepository {}

class _MockXpRepository extends Mock implements XpRepository {}

class _MockStreakRepository extends Mock implements StreakRepository {}

const _authUser = AppUser(id: 'u1', email: 'estudante@exemplo.com');

const _profile = UserProfile(
  id: 'u1',
  name: 'Estudante',
  username: 'estudante',
  goal: Goal.enem,
);

void main() {
  late ProfileRepository profileRepository;
  late AuthRepository authRepository;
  late AuthCubit authCubit;
  late String location;

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    location = '/perfil';

    profileRepository = _MockProfileRepository();
    authRepository = _MockAuthRepository();
    authCubit = AuthCubit(authRepository);

    when(
      () => profileRepository.getCurrent(),
    ).thenAnswer((_) async => const Success(_profile));
    when(() => authRepository.signOut()).thenAnswer((_) async {});
    when(
      () => authRepository.deleteAccount(),
    ).thenAnswer((_) async => const Success(null));

    // The page's own stats/XP/streak blocks only render once loaded; these
    // never resolve, so the tests are about the settings half below them.
    final progress = _MockProgressRepository();
    when(() => progress.getProfileStats()).thenAnswer((_) => Future.any([]));
    sl.registerLazySingleton<ProgressRepository>(() => progress);
    sl.registerLazySingleton<PartnersRepository>(FakePartnersRepository.new);
    sl.registerLazySingleton<AuthRepository>(FakeAuthRepository.new);
  });

  tearDown(() => authCubit.close());

  Future<void> pumpProfile(
    WidgetTester tester, {
    ThemeData? theme,
    Size size = const Size(390, 844),
    double textScale = 1,
    AccessCubit? access,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final xp = _MockXpRepository();
    final streak = _MockStreakRepository();
    final router = GoRouter(
      initialLocation: '/perfil',
      routes: [
        GoRoute(path: '/perfil', builder: (_, _) => const ProfilePage()),
        GoRoute(
          path: '/login',
          builder: (_, _) {
            location = '/login';
            return const Scaffold(body: Text('tela de login'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AccessCubit>(create: (_) => access ?? fakeAccessCubit()),
          BlocProvider<LocaleCubit>(
            create: (_) => LocaleCubit()..emit(AppLanguage.portuguese),
          ),
          BlocProvider<ProfileCubit>(
            create: (_) => ProfileCubit(profileRepository, _authUser),
          ),
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<XpCubit>(create: (_) => XpCubit(xp)),
          BlocProvider<StreakCubit>(create: (_) => StreakCubit(streak)),
          // SettingsPage reads it; in the app it lives above the shell.
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<AppBlockingLoadingCubit>(
            create: (_) => AppBlockingLoadingCubit(),
          ),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          // MaterialApp.router has no `home`, so the text size is applied
          // around whatever the router builds. AppLoadingOverlay mirrors
          // App.build's real placement: above everything the router shows.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Stack(children: [?child, const AppLoadingOverlay()]),
          ),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('foto de perfil', () {
    // PNG 1x1.
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );

    void stubSave(Result<void> result) => when(
      () => profileRepository.updateProfile(avatarUrl: any(named: 'avatarUrl')),
    ).thenAnswer((_) async => result);

    ImageProvider? shown(WidgetTester tester) =>
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage;

    testWidgets('escolher mostra e salva; tocar de novo permite remover', (
      tester,
    ) async {
      ImagePickerPlatform.instance = _FakePicker(png);
      stubSave(const Success(null));
      await pumpProfile(tester);
      expect(shown(tester), isNull);

      await tester.tap(find.bySemanticsLabel('Adicionar foto de perfil'));
      await tester.pumpAndSettle();
      expect(shown(tester), isA<MemoryImage>());
      final saved = verify(
        () => profileRepository.updateProfile(
          avatarUrl: captureAny(named: 'avatarUrl'),
        ),
      ).captured.single;
      expect(saved, startsWith('data:image/png;base64,'));

      await tester.tap(find.bySemanticsLabel('Foto de perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover foto'));
      await tester.pumpAndSettle();
      expect(shown(tester), isNull);
      verify(() => profileRepository.updateProfile(avatarUrl: '')).called(1);
    });

    testWidgets('falha ao salvar avisa e volta ao que era', (tester) async {
      ImagePickerPlatform.instance = _FakePicker(png);
      stubSave(Error(ServerFailure()));
      await pumpProfile(tester);
      await tester.tap(find.bySemanticsLabel('Adicionar foto de perfil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Não foi possível salvar'), findsOneWidget);
      expect(shown(tester), isNull);
    });

    testWidgets('arquivo que não é imagem não é salvo; cancelar não avisa', (
      tester,
    ) async {
      ImagePickerPlatform.instance = _FakePicker(utf8.encode('<svg></svg>'));
      await pumpProfile(tester);
      await tester.tap(find.bySemanticsLabel('Adicionar foto de perfil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Não deu para usar'), findsOneWidget);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();

      ImagePickerPlatform.instance = _FakePicker(null);
      await tester.tap(find.bySemanticsLabel('Adicionar foto de perfil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Não deu para usar'), findsNothing);
      verifyNever(
        () =>
            profileRepository.updateProfile(avatarUrl: any(named: 'avatarUrl')),
      );
    });

    test('recusa arquivo grande demais e texto inválido', () {
      final big = Uint8List(301 * 1024)..setAll(0, [0xFF, 0xD8, 0xFF]);
      expect(encodeProfilePhoto(big), isNull);
      expect(profilePhoto('data:image/png;base64,***'), isNull);
      expect(profilePhoto(''), isNull);
      expect(profilePhoto('https://x.com/a.png'), isA<NetworkImage>());
    });
  });

  group(ProfilePage, () {
    testWidgets('one card per row, and none without a subscription to show', (
      tester,
    ) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();

      // Objetivo, Configurações, Sair -- "Excluir minha conta" is plain text.
      expect(find.byType(SettingsGroup), findsNWidgets(3));
      expect(find.text('Estudos'), findsNothing);
      expect(find.text('Minha conta'), findsNothing);
    });

    testWidgets('account and subscription are separate cards with a gap', (
      tester,
    ) async {
      final access = fakeAccessCubit(
        const AccessStatus(enforced: true, allowed: true, isAdmin: true),
      );
      await access.refresh();
      await pumpProfile(tester, size: const Size(390, 1600), access: access);
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      Finder card(String title) => find.ancestor(
        of: find.text(title),
        matching: find.byType(SettingsGroup),
      );
      expect(
        tester.getTopLeft(card('Minha assinatura')).dy -
            tester.getBottomLeft(card('Minha conta')).dy,
        AppSpacing.md,
      );
    });

    testWidgets('each row says what is behind it', (tester) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Configurações'), 200);

      // The current value, not just the row's name.
      expect(find.text('ENEM'), findsOneWidget);
      expect(find.text('Conta, assinatura, tema e idioma'), findsOneWidget);
    });

    testWidgets('the goal row opens the goal screen', (tester) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Meu objetivo'), 200);
      await tester.tap(find.text('Meu objetivo'));
      await tester.pumpAndSettle();

      expect(find.byType(GoalSettingsPage), findsOneWidget);
    });

    testWidgets('tapping a goal selects it and saves it', (tester) async {
      when(
        () => profileRepository.updateProfile(goal: Goal.vestibular),
      ).thenAnswer((_) async => const Success(null));
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Meu objetivo'), 200);
      await tester.tap(find.text('Meu objetivo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Vestibular'));
      await tester.pumpAndSettle();

      verify(
        () => profileRepository.updateProfile(goal: Goal.vestibular),
      ).called(1);
      final tile = find.ancestor(
        of: find.text('Vestibular'),
        matching: find.byType(InkWell),
      );
      expect(
        find.descendant(of: tile, matching: find.byIcon(Icons.check_circle)),
        findsOneWidget,
      );
    });

    testWidgets('the account row opens the account screen', (tester) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Configurações'), 200);
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minha conta'));
      await tester.pumpAndSettle();

      expect(find.byType(MyAccountPage), findsOneWidget);
    });

    testWidgets('the settings gear in the app bar opens settings', (
      tester,
    ) async {
      await pumpProfile(tester);
      await tester.tap(find.bySemanticsLabel('Configurações').first);
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
    });
  });

  group('signing out', () {
    testWidgets('asks first, and cancelling keeps the session', (tester) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Sair'), 200);
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();

      expect(find.text('Sair da sua conta?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(() => authRepository.signOut());
      expect(location, '/perfil');
    });

    testWidgets('confirming signs out and lands on the login screen', (
      tester,
    ) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Sair'), 200);
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sair'));
      await tester.pumpAndSettle();

      verify(() => authRepository.signOut()).called(1);
      expect(find.text('tela de login'), findsOneWidget);
    });
  });

  group('deleting the account', () {
    Future<void> openConfirmation(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();
    }

    testWidgets('sits apart from signing out, and says what it does', (
      tester,
    ) async {
      await pumpProfile(tester);
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();

      // Centered red text, not a card.
      final label = find.text('Excluir minha conta');
      expect(
        find.ancestor(of: label, matching: find.byType(SettingsGroup)),
        findsNothing,
      );
      expect(
        find.ancestor(of: label, matching: find.byType(TextButton)),
        findsOneWidget,
      );
      final context = tester.element(label);
      expect(tester.widget<Text>(label).style?.color, context.colors.error);
    });

    testWidgets('asks before doing anything', (tester) async {
      await pumpProfile(tester);
      await openConfirmation(tester);

      expect(find.text('Excluir sua conta?'), findsOneWidget);
      expect(find.textContaining('não pode ser desfeita'), findsOneWidget);
      verifyNever(() => authRepository.deleteAccount());
    });

    testWidgets('cancelling deletes nothing', (tester) async {
      await pumpProfile(tester);
      await openConfirmation(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(() => authRepository.deleteAccount());
      expect(find.text('Excluir minha conta'), findsOneWidget);
    });

    testWidgets('confirming deletes once and goes to the login screen', (
      tester,
    ) async {
      await pumpProfile(tester);
      await openConfirmation(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Excluir conta'));
      await tester.pumpAndSettle();

      verify(() => authRepository.deleteAccount()).called(1);
      expect(find.text('tela de login'), findsOneWidget);
    });

    testWidgets('a second tap while it runs does not delete twice', (
      tester,
    ) async {
      // Never completes: the row stays in its loading state, which is
      // exactly the window a double tap would land in.
      when(
        () => authRepository.deleteAccount(),
      ).thenAnswer((_) => Future.any([]));

      await pumpProfile(tester);
      await openConfirmation(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Excluir conta'));
      await tester.pump();

      // The label turns into a spinner; tapping the button again is a no-op.
      expect(find.byType(AppAuraLoader), findsWidgets);
      await tester.tap(
        find.descendant(
          of: find.byType(DeleteAccountTile),
          matching: find.byType(TextButton),
        ),
        warnIfMissed: false,
      );
      await tester.pump();

      verify(() => authRepository.deleteAccount()).called(1);
    });

    testWidgets('a failure keeps the user signed in and says so', (
      tester,
    ) async {
      when(
        () => authRepository.deleteAccount(),
      ).thenAnswer((_) async => Error(ServerFailure()));

      await pumpProfile(tester);
      await openConfirmation(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Excluir conta'));
      await tester.pumpAndSettle();

      // Still here, still signed in, with an explanation.
      expect(find.text('tela de login'), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir minha conta'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('fits 360px', (tester) async {
      await pumpProfile(tester, size: const Size(360, 640));
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders on dark', (tester) async {
      await pumpProfile(tester, theme: AppTheme.dark);
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('survives a larger text size', (tester) async {
      await pumpProfile(tester, size: const Size(360, 640), textScale: 1.5);
      await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200);
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
