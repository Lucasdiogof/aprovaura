import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

Flashcard card(String id) => Flashcard(
  id: id,
  nodeId: 'fixture-node',
  subject: 'fixture',
  front: 'synthetic-front',
  back: 'synthetic-back',
  schedule: const FlashcardSchedule(),
  requestedLocaleServed: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late FlashcardOfflineStore store;
  late FlashcardSavedSession session;
  final at = DateTime.utc(2026, 1, 1);
  FlashcardReviewEvent event(
    String id,
    String cardId, {
    String owner = 'fixture-A',
  }) => FlashcardReviewEvent(
    id: id,
    cardId: cardId,
    grade: FlashcardGrade.good,
    reviewedAt: at,
    ownerId: owner,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = FlashcardOfflineStore(prefs, 'fixture-A');
    session = FlashcardSavedSession(
      id: 'session-1',
      locale: 'pt-BR',
      scope: const FlashcardScope(category: 'enem'),
      cards: [card('FC-1'), card('FC-2'), card('FC-3')],
      createdAt: at,
    );
    await store.start(session, allowed: () => true);
  });

  test(
    'reveal, review and restart recover cursor and original event',
    () async {
      await store.reveal(session);
      final reopened = FlashcardOfflineStore(prefs, 'fixture-A');
      expect((await reopened.readSession('pt-BR'))!.revealed, isTrue);
      await reopened.record(
        session,
        event('event-1', 'FC-1'),
        allowed: () => true,
      );
      final resumed = (await FlashcardOfflineStore(
        prefs,
        'fixture-A',
      ).readSession('pt-BR'))!;
      expect(resumed.index, 1);
      expect(resumed.revealed, isFalse);
      expect(resumed.ratings.single.id, 'event-1');
      expect((await reopened.pending()).single.id, 'event-1');
      await reopened.reconcile(
        const FlashcardReviewReceipt(
          accepted: {},
          duplicates: {'event-1'},
          rejected: {},
        ),
      );
      expect(await reopened.pending(), isEmpty);
      expect(
        (await reopened.readSession('pt-BR'))!.ratings.single.id,
        'event-1',
      );
    },
  );

  test(
    'partial response acknowledges only named events and preserves rejection',
    () async {
      var current = session;
      for (var i = 0; i < 3; i++) {
        await store.reveal(current);
        await store.record(
          current,
          event('event-$i', 'FC-${i + 1}'),
          allowed: () => true,
        );
        current = current.cursor(i + 1, false);
      }
      await store.reconcile(
        const FlashcardReviewReceipt(
          accepted: {'event-0'},
          duplicates: {},
          rejected: {'event-1': 'flashcard_version_changed'},
        ),
      );
      expect((await store.pending()).single.id, 'event-2');
      expect(
        (await store.rejected())['event-1']['reason'],
        'flashcard_version_changed',
      );
      await store.reconcile(
        const FlashcardReviewReceipt(
          accepted: {},
          duplicates: {},
          rejected: {'event-2': 'retry_later'},
        ),
      );
      expect((await store.pending()).single.id, 'event-2');
    },
  );

  test(
    'no cross-account, wrong locale or wrong scope; protected purge retains queue',
    () async {
      await store.reveal(session);
      await store.record(
        session,
        event('event-1', 'FC-1'),
        allowed: () => true,
      );
      final other = FlashcardOfflineStore(prefs, 'fixture-B');
      expect(await other.readSession('pt-BR'), isNull);
      expect(await other.pending(), isEmpty);
      expect(await store.readSession('en'), isNull);
      expect(
        await store.readSession(
          'pt-BR',
          scope: const FlashcardScope(category: 'oab'),
        ),
        isNull,
      );
      final journal = prefs.getString(
        '${FlashcardOfflineStore.journalPrefix}fixture-A',
      )!;
      expect(journal, isNot(contains('synthetic-back')));
      final cache = OfflineCache(prefs);
      await cache.syncContentVersion(1);
      await cache.syncContentVersion(2);
      expect(await store.readSession('pt-BR'), isNotNull);
      await cache.clearProtectedContent();
      expect(await store.readSession('pt-BR'), isNull);
      expect((await store.pending()).single.id, 'event-1');
    },
  );

  test(
    'same cursor cannot record twice, revoked access cannot record',
    () async {
      await store.reveal(session);
      await expectLater(
        store.record(session, event('denied', 'FC-1'), allowed: () => false),
        throwsStateError,
      );
      final a = store.record(
        session,
        event('event-1', 'FC-1'),
        allowed: () => true,
      );
      final b = store.record(
        session,
        event('event-2', 'FC-1'),
        allowed: () => true,
      );
      await Future.wait([a, expectLater(b, throwsStateError)]);
      expect((await store.pending()).single.id, 'event-1');
    },
  );

  test('delete removes deck and journal, denies late writes', () async {
    final deleted = FlashcardOfflineStore(prefs, 'fixture-deleted');
    await deleted.start(session, allowed: () => true);
    await deleted.reveal(session);
    await deleted.record(
      session,
      event('event-1', 'FC-1', owner: 'fixture-deleted'),
      allowed: () => true,
    );
    await deleted.deleteAccountData();
    expect(
      prefs.getKeys().where((k) => k.contains('fixture-deleted')),
      isEmpty,
    );
    await expectLater(deleted.pending(), throwsStateError);
  });

  group('várias abas Web (armazenamento compartilhado)', () {
    // Simula outra aba: grava no armazenamento da plataforma, por fora do
    // cache em memória desta instância.
    Future<void> otherTabAddsEvent() async {
      final j =
          jsonDecode(prefs.getString('offline.v1.fc.journal.fixture-A')!)
              as Map<String, dynamic>;
      (j['pending'] as List).add(event('event-other-tab', 'FC-9').toJson());
      await SharedPreferencesStorePlatform.instance.setValue(
        'String',
        'flutter.offline.v1.fc.journal.fixture-A',
        jsonEncode(j),
      );
    }

    test('com recarga, o evento da outra aba é preservado', () async {
      final web = FlashcardOfflineStore(
        prefs,
        'fixture-A',
        reloadBeforeEach: true,
      );
      await web.reveal(session);
      await web.record(session, event('event-1', 'FC-1'), allowed: () => true);
      await otherTabAddsEvent();
      await web.reveal(session.cursor(1, false));
      await web.record(
        session.cursor(1, false),
        event('event-2', 'FC-2'),
        allowed: () => true,
      );
      final ids = [for (final e in await web.pending()) e.id];
      expect(ids, ['event-1', 'event-other-tab', 'event-2']);
    });

    test(
      'sem recarga (mobile) a outra aba não é vista: por isso o web recarrega',
      () async {
        await store.reveal(session);
        await store.record(
          session,
          event('event-1', 'FC-1'),
          allowed: () => true,
        );
        await otherTabAddsEvent();
        expect([for (final e in await store.pending()) e.id], ['event-1']);
      },
    );
  });

  test(
    'study preferences persist per account, clamp, and die with the account',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final a = FlashcardOfflineStore(prefs, 'prefs-A');
      final b = FlashcardOfflineStore(prefs, 'prefs-B');
      expect((await a.prefs()).limit, 20);
      await a.savePrefs(
        const FlashcardPrefs().copyWith(limit: 999, newLimit: -3),
      );
      expect((await a.prefs()).limit, 100);
      expect((await a.prefs()).newLimit, 0);
      expect((await b.prefs()).limit, 20);
      await a.deleteAccountData();
      expect((await a.prefs()).limit, 20);
    },
  );

  test(
    'offline round-robin visits every topic of a step, per account',
    () async {
      final a = FlashcardOfflineStore(prefs, 'rr-A');
      final b = FlashcardOfflineStore(prefs, 'rr-B');
      final seen = [
        for (var i = 0; i < 6; i++) await a.nextRoundRobin('step-1', 3),
      ];
      expect(seen, [0, 1, 2, 0, 1, 2]);
      expect(await b.nextRoundRobin('step-1', 3), 0);
      await a.deleteAccountData();
      expect(await a.nextRoundRobin('step-1', 3), 0);
    },
  );
}
