import 'package:aura/core/error/failures.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/presentation/flashcard_history_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Client extends Mock implements SupabaseClient {}

class _Access extends AccessRepository {
  AccessStatus status = AccessStatus.open;
  @override
  Future<Result<AccessStatus>> refresh() async => Success(status);
  @override
  Future<AccessContext> loadContext() async => const AccessContext();
  @override
  Future<void> clear() async {}
}

class _Repo extends Mock implements FlashcardRepository {}

Flashcard _card({required String front, required bool served}) => Flashcard(
  id: 'FC-loc-1',
  nodeId: 'n',
  subject: 'matematica',
  front: front,
  back: 'back',
  schedule: const FlashcardSchedule(),
  requestedLocaleServed: served,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Repo repo;
  late _Access entitlement;
  late AccessCubit access;
  late ConnectionMonitor monitor;
  late FlashcardRuntime runtime;
  const owner = 'fixture-user';

  Future<void> boot(List<Flashcard> deck) async {
    SharedPreferences.setMockInitialValues({});
    registerFallbackValue(const FlashcardScope());
    repo = _Repo();
    when(() => repo.userId).thenReturn(owner);
    when(() => repo.accountChanges).thenAnswer((_) => const Stream.empty());
    when(() => repo.locale).thenReturn('en');
    when(() => repo.localeChanges).thenAnswer((_) => const Stream.empty());
    when(
      () => repo.validateSession(any()),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => Error(NetworkFailure()));
    when(() => repo.session(any())).thenAnswer((_) async => Success(deck));
    when(
      () => repo.history(
        before: any(named: 'before'),
        beforeId: any(named: 'beforeId'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => Success([
        {
          'id': 'h1',
          'reviewed_at': DateTime.utc(2027, 1, 10, 15).toIso8601String(),
          'grade': 3,
          'flashcard_id': 'FC-x',
        },
      ]),
    );
    entitlement = _Access();
    access = AccessCubit(entitlement, version: '1.0.0');
    monitor = ConnectionMonitor(_Client());
    runtime = FlashcardRuntime(
      repo,
      await SharedPreferences.getInstance(),
      access,
      monitor,
      entitlement,
    );
    await runtime.authorize(owner);
  }

  Widget app(AppLanguage lang, Widget child) => BlocProvider<LocaleCubit>(
    create: (_) => LocaleCubit()..emit(lang),
    child: MaterialApp(
      locale: lang.locale,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR'), Locale('en'), Locale('es')],
      theme: AppTheme.light,
      home: child,
    ),
  );

  Widget session() => BlocProvider(
    create: (_) =>
        FlashcardSessionCubit(runtime, const FlashcardScope(category: 'enem'))
          ..load(),
    child: const FlashcardSessionPage(),
  );

  tearDown(() async {
    await access.close();
    monitor.dispose();
  });

  testWidgets(
    'traducao aprovada: mostra o texto em ingles e nao avisa fallback',
    (t) async {
      await t.runAsync(
        () => boot([_card(front: 'TRANSLATED FRONT', served: true)]),
      );
      await t.pumpWidget(app(AppLanguage.english, session()));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('TRANSLATED FRONT'), findsOneWidget);
      expect(
        find.text(FlashcardStrings(AppLanguage.english).fallback),
        findsNothing,
      );
    },
  );

  testWidgets('sem traducao aprovada: cai para o portugues e avisa', (t) async {
    await t.runAsync(
      () => boot([_card(front: 'FRENTE EM PORTUGUES', served: false)]),
    );
    await t.pumpWidget(app(AppLanguage.english, session()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('FRENTE EM PORTUGUES'), findsOneWidget);
    expect(
      find.text(FlashcardStrings(AppLanguage.english).fallback),
      findsOneWidget,
    );
  });

  for (final (lang, expected) in [
    (AppLanguage.portuguese, 'jan.'),
    (AppLanguage.english, 'Jan'),
    (AppLanguage.spanish, 'ene'),
  ]) {
    testWidgets('historico formata a data em ${lang.name}', (t) async {
      await t.runAsync(() => boot([]));
      await t.pumpWidget(app(lang, FlashcardHistoryPage(runtime: runtime)));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 300));
      final sub = find.textContaining('·');
      expect(sub, findsOneWidget);
      final text = (t.widget(sub) as Text).data!;
      expect(text, contains(expected));
      if (lang != AppLanguage.english) expect(text, isNot(contains('Sun')));
    });
  }
}
