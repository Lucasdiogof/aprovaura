import 'dart:async';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const scope = FlashcardScope(category: 'enem');
  final card = Flashcard(
    id: 'FC-test-1',
    nodeId: 'node',
    subject: 'test',
    front: 'SYNTHETIC FRONT',
    back: 'SYNTHETIC BACK',
    schedule: const FlashcardSchedule(),
    requestedLocaleServed: true,
  );
  late _Repo repo;
  late _Access entitlement;
  late AccessCubit access;
  late ConnectionMonitor monitor;
  late FlashcardRuntime runtime;
  late StreamController<String?> accounts;
  late StreamController<String> languages;
  late String? owner;
  late List<Flashcard> deck;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    owner = 'fixture-user';
    deck = [
      card,
      Flashcard.fromJson({...card.toJson(), 'id': 'FC-test-2'}),
    ];
    accounts = StreamController<String?>.broadcast();
    languages = StreamController<String>.broadcast();
    repo = _Repo();
    when(() => repo.userId).thenAnswer((_) => owner);
    when(() => repo.accountChanges).thenAnswer((_) => accounts.stream);
    when(() => repo.locale).thenReturn('pt-BR');
    when(() => repo.localeChanges).thenAnswer((_) => languages.stream);
    when(() => repo.session(scope)).thenAnswer((_) async => Success(deck));
    when(
      () => repo.validateSession(any()),
    ).thenAnswer((_) async => const Success(true));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => Error(NetworkFailure()));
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
  });
  tearDown(() async {
    await runtime.sync();
    await access.close();
    monitor.dispose();
    await accounts.close();
    await languages.close();
  });

  test(
    'grade requires reveal; network failure keeps original UUID; reopen resumes',
    () async {
      var counter = 0;
      final cubit = FlashcardSessionCubit(
        runtime,
        scope,
        eventId: () => 'fixture-${++counter}',
      );
      await cubit.load();
      expect(cubit.state, isA<FlashcardSessionActive>());
      await cubit.grade(FlashcardGrade.good);
      expect(await runtime.storeForCurrentUser()!.pending(), isEmpty);
      await cubit.reveal();
      await cubit.grade(FlashcardGrade.good);
      await runtime.sync();
      final pending = await runtime.storeForCurrentUser()!.pending();
      expect(pending.single.id, 'fixture-2');
      await cubit.close();
      monitor.reportFailure(NetworkFailure());
      final restored = FlashcardSessionCubit(runtime, scope);
      await restored.load();
      expect((restored.state as FlashcardSessionActive).index, 1);
      expect(
        (await runtime.storeForCurrentUser()!.pending()).single.id,
        'fixture-2',
      );
      await restored.close();
    },
  );

  test('empty server deck yields completed empty state', () async {
    deck = [];
    final cubit = FlashcardSessionCubit(runtime, scope);
    await cubit.load();
    expect((cubit.state as FlashcardSessionFinished).reviewed, 0);
    await cubit.close();
  });

  test('denied entitlement never loads card bodies', () async {
    entitlement.status = const AccessStatus(enforced: true, allowed: false);
    final cubit = FlashcardSessionCubit(runtime, scope);
    await cubit.load();
    expect(cubit.state, isA<FlashcardSessionError>());
    verifyNever(() => repo.session(scope));
    await cubit.close();
  });

  test('account switch immediately invalidates visible deck', () async {
    final cubit = FlashcardSessionCubit(runtime, scope);
    await cubit.load();
    owner = 'different-user';
    accounts.add(owner);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isA<FlashcardSessionError>());
    await cubit.close();
  });
}
