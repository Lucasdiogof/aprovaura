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
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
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

  FlashcardNodeOverview row({int total = 5, int fresh = 5, int due = 0}) =>
      FlashcardNodeOverview(
        subject: 'test',
        nodeId: 'node',
        nodeTitle: 'Controle e desempenho',
        studied: total - fresh,
        total: total,
        due: due,
        newAvailable: fresh,
        learned: 0,
      );

  // Regressão do tópico "0/5": o overview conta 5 novos, mas a cota diária de
  // novos (já consumida por outra matéria) faz o servidor devolver 0 cartões.
  test(
    'empty deck with new cards left is explained as the daily limit',
    () async {
      deck = [];
      when(
        () => repo.overview(category: 'enem'),
      ).thenAnswer((_) async => Success([row()]));
      final cubit = FlashcardSessionCubit(runtime, scope);
      await cubit.load();
      final s = cubit.state as FlashcardSessionEmpty;
      expect(s.reason, FlashcardEmptyReason.dailyLimit);
      expect(s.newAvailable, 5);
      await cubit.close();
    },
  );

  test('empty deck with every card studied is not a daily limit', () async {
    deck = [];
    when(
      () => repo.overview(category: 'enem'),
    ).thenAnswer((_) async => Success([row(fresh: 0)]));
    final cubit = FlashcardSessionCubit(runtime, scope);
    await cubit.load();
    expect(
      (cubit.state as FlashcardSessionEmpty).reason,
      FlashcardEmptyReason.allNewStudied,
    );
    await cubit.close();
  });

  test('finished session reports only what was done in it', () async {
    final cubit = FlashcardSessionCubit(runtime, scope);
    await cubit.load();
    await cubit.reveal();
    await cubit.grade(FlashcardGrade.easy);
    await cubit.reveal();
    await cubit.grade(FlashcardGrade.again);
    final s = (cubit.state as FlashcardSessionFinished).summary;
    expect(s.studied, 2);
    expect(s.newCards, 2);
    expect(s.reviewed, 0);
    expect(s.learned, 1);
    expect(s.grades[FlashcardGrade.easy], 1);
    expect(s.grades[FlashcardGrade.again], 1);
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

  Future<FlashcardSessionCubit> twoReviews() async {
    var n = 0;
    final cubit = FlashcardSessionCubit(
      runtime,
      scope,
      eventId: () => 'fixture-${++n}',
    );
    await cubit.load();
    for (var i = 0; i < 2; i++) {
      await cubit.reveal();
      await cubit.grade(FlashcardGrade.good);
    }
    return cubit;
  }

  Future<List<String>> pendingIds() async => [
    for (final e in await runtime.storeForCurrentUser()!.pending()) e.id,
  ];

  test(
    'timeout, partial response and replay never lose or duplicate an event',
    () async {
      final cubit = await twoReviews();
      await cubit.close();
      // 1) timeout/offline: nothing acknowledged, both events stay queued.
      await runtime.sync();
      expect(await pendingIds(), ['fixture-2', 'fixture-3']);
      // 2) partial answer: only the named UUID leaves the queue.
      when(() => repo.submit(any())).thenAnswer(
        (_) async => const Success(
          FlashcardReviewReceipt(
            accepted: {'fixture-2'},
            duplicates: {},
            rejected: {},
          ),
        ),
      );
      await runtime.sync();
      expect(await pendingIds(), ['fixture-3']);
      // 3) the server already has it (lost response): duplicate = acknowledged.
      when(() => repo.submit(any())).thenAnswer(
        (_) async => const Success(
          FlashcardReviewReceipt(
            accepted: {},
            duplicates: {'fixture-3'},
            rejected: {},
          ),
        ),
      );
      await runtime.sync();
      expect(await pendingIds(), isEmpty);
    },
  );

  test(
    'a permanent rejection is kept visible, never silently dropped',
    () async {
      final cubit = await twoReviews();
      await cubit.close();
      when(() => repo.submit(any())).thenAnswer(
        (_) async => const Success(
          FlashcardReviewReceipt(
            accepted: {'fixture-2'},
            duplicates: {},
            rejected: {'fixture-3': 'flashcard_unavailable'},
          ),
        ),
      );
      await runtime.sync();
      final store = runtime.storeForCurrentUser()!;
      expect(await store.pending(), isEmpty);
      expect((await store.rejected()).keys, ['fixture-3']);
    },
  );

  test(
    'losing Premium removes the card bodies but keeps the reviews',
    () async {
      final cubit = await twoReviews();
      await cubit.close();
      final store = runtime.storeForCurrentUser()!;
      when(
        () => repo.submit(any()),
      ).thenAnswer((_) async => Error(PremiumRequiredFailure()));
      await runtime.sync();
      expect(await store.readSession('pt-BR'), isNull);
      expect(await pendingIds(), ['fixture-2', 'fixture-3']);
    },
  );

  test(
    'logout removes the deck; the same account gets its queue back',
    () async {
      final cubit = await twoReviews();
      await cubit.close();
      runtime.wire();
      final store = runtime.storeForCurrentUser()!;
      owner = null;
      accounts.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      owner = 'fixture-user';
      expect(await store.readSession('pt-BR'), isNull);
      expect(await pendingIds(), ['fixture-2', 'fixture-3']);
    },
  );

  test('another account never sees the queue or the deck', () async {
    final cubit = await twoReviews();
    await cubit.close();
    owner = 'different-user';
    final other = runtime.storeForCurrentUser()!;
    expect(await other.pending(), isEmpty);
    expect(await other.readSession('pt-BR'), isNull);
  });
}
