import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart'
    show InMemorySharedPreferencesStore;
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// Backing store shared by two "tabs" with real asynchronous latency, so the
/// read-modify-write windows of both tabs genuinely interleave.
class _SlowStore extends SharedPreferencesStorePlatform {
  _SlowStore(this._rng);
  final Random _rng;
  final _inner = InMemorySharedPreferencesStore.empty();
  Future<void> _lag() =>
      Future<void>.delayed(Duration(microseconds: 200 + _rng.nextInt(1500)));
  @override
  Future<bool> clear() async => _inner.clear();
  @override
  Future<Map<String, Object>> getAll() async {
    await _lag();
    return _inner.getAll();
  }

  @override
  Future<bool> remove(String key) async {
    await _lag();
    return _inner.remove(key);
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await _lag();
    return _inner.setValue(valueType, key, value);
  }
}

/// Stand-in for navigator.locks: one exclusive queue per name across tabs.
class _Locks {
  final _tails = <String, Future<void>>{};
  Future<T> call<T>(String name, Future<T> Function() action) {
    final prev = _tails[name] ?? Future<void>.value();
    final run = prev.then((_) => action());
    _tails[name] = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}

Flashcard _card(String id) => Flashcard(
  id: id,
  nodeId: 'fixture-node',
  subject: 'fixture',
  front: 'synthetic-front',
  back: 'synthetic-back',
  schedule: const FlashcardSchedule(),
  requestedLocaleServed: true,
);

FlashcardReviewEvent _event(String id, String card, String owner) =>
    FlashcardReviewEvent(
      id: id,
      cardId: card,
      grade: FlashcardGrade.good,
      reviewedAt: DateTime.utc(2026),
      ownerId: owner,
    );

FlashcardReviewReceipt _ack(Iterable<String> ids) => FlashcardReviewReceipt(
  accepted: ids.toSet(),
  duplicates: const {},
  rejected: const {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const owner = 'fixture-A';
  late _Locks locks;
  late FlashcardOfflineStore tabA, tabB;
  late FlashcardSavedSession session;

  Future<void> boot({required bool lock, int seed = 1}) async {
    SharedPreferencesStorePlatform.instance = _SlowStore(Random(seed));
    locks = _Locks();
    SharedPreferences.resetStatic();
    final a = await SharedPreferences.getInstance();
    SharedPreferences.resetStatic();
    final b = await SharedPreferences.getInstance();
    FlashcardOfflineStore make(SharedPreferences p, String o) =>
        FlashcardOfflineStore(
          p,
          o,
          reloadBeforeEach: true,
          tabLock: lock ? locks.call : null,
        );
    tabA = make(a, owner);
    tabB = make(b, owner);
    session = FlashcardSavedSession(
      id: 's1',
      locale: 'pt-BR',
      scope: const FlashcardScope(category: 'enem'),
      cards: [for (var i = 1; i <= 8; i++) _card('FC-$i')],
      createdAt: DateTime.utc(2026),
    );
    await tabA.start(session, allowed: () => true);
  }

  Future<FlashcardSavedSession> reviewOne(
    FlashcardOfflineStore tab,
    FlashcardSavedSession s,
    String id,
  ) async {
    await tab.reveal(s);
    await tab.record(
      s,
      _event(id, 'FC-${s.index + 1}', owner),
      allowed: () => true,
    );
    return s.cursor(s.index + 1, false);
  }

  test(
    'sync in one tab never resurrects or loses events recorded in another',
    () async {
      for (var trial = 0; trial < 25; trial++) {
        await boot(lock: true, seed: trial);
        var s = session;
        for (var i = 1; i <= 5; i++) {
          s = await reviewOne(tabA, s, 'e$i');
        }
        // Tab A syncs (acks e1..e3) while tab B records a new review at once.
        await Future.wait([
          tabA.reconcile(_ack(['e1', 'e2', 'e3'])),
          reviewOne(tabB, s, 'e6'),
        ]);
        final ids = [for (final e in await tabB.pending()) e.id];
        expect(ids, ['e4', 'e5', 'e6'], reason: 'trial $trial');
      }
    },
  );

  test(
    'two tabs grading the same card: exactly one wins, none is lost',
    () async {
      for (var trial = 0; trial < 25; trial++) {
        await boot(lock: true, seed: 100 + trial);
        await tabA.reveal(session);
        final results = await Future.wait([
          tabA
              .record(
                session,
                _event('a$trial', 'FC-1', owner),
                allowed: () => true,
              )
              .then((_) => 'ok', onError: (Object e) => '$e'),
          tabB
              .record(
                session,
                _event('b$trial', 'FC-1', owner),
                allowed: () => true,
              )
              .then((_) => 'ok', onError: (Object e) => '$e'),
        ]);
        expect(results.where((r) => r == 'ok').length, 1, reason: '$results');
        expect((await tabA.pending()).length, 1);
      }
    },
  );

  test(
    'simultaneous syncs and receipts in different orders converge',
    () async {
      await boot(lock: true, seed: 7);
      var s = session;
      for (var i = 1; i <= 6; i++) {
        s = await reviewOne(tabA, s, 'e$i');
      }
      await Future.wait([
        tabA.reconcile(_ack(['e1', 'e2', 'e3'])),
        tabB.reconcile(_ack(['e3', 'e4'])),
        tabB.reconcile(_ack(['e1'])),
        tabA.reconcile(_ack(['e4', 'e2'])),
      ]);
      expect([for (final e in await tabA.pending()) e.id], ['e5', 'e6']);
    },
  );

  test(
    'a tab closed mid-sync leaves its events pending for the other tab',
    () async {
      await boot(lock: true, seed: 9);
      var s = session;
      for (var i = 1; i <= 3; i++) {
        s = await reviewOne(tabA, s, 'e$i');
      }
      // Tab A "dies" after sending: no reconcile is ever called by it.
      expect([for (final e in await tabB.pending()) e.id], ['e1', 'e2', 'e3']);
      await tabB.reconcile(_ack(['e1', 'e2', 'e3']));
      expect(await tabB.pending(), isEmpty);
    },
  );

  test(
    'logout (clearDeck) racing a review keeps the journal, drops the deck',
    () async {
      for (var trial = 0; trial < 15; trial++) {
        await boot(lock: true, seed: 200 + trial);
        await tabA.reveal(session);
        await Future.wait([
          tabB.clearDeck(),
          tabA.record(
            session,
            _event('x$trial', 'FC-1', owner),
            allowed: () => true,
          ),
        ]);
        expect([for (final e in await tabA.pending()) e.id], ['x$trial']);
        expect(await tabA.readSession('pt-BR'), isNull);
      }
    },
  );

  test(
    'account switch: two accounts in two tabs never share a journal',
    () async {
      await boot(lock: true, seed: 3);
      final other = FlashcardOfflineStore(
        (await SharedPreferences.getInstance()),
        'fixture-B',
        reloadBeforeEach: true,
        tabLock: locks.call,
      );
      final sessionB = FlashcardSavedSession(
        id: 'sB',
        locale: 'pt-BR',
        scope: const FlashcardScope(category: 'enem'),
        cards: [_card('FC-1')],
        createdAt: DateTime.utc(2026),
      );
      await other.start(sessionB, allowed: () => true);
      await tabA.reveal(session);
      await other.reveal(sessionB);
      await Future.wait([
        tabA.record(session, _event('a1', 'FC-1', owner), allowed: () => true),
        other.record(
          sessionB,
          _event('b1', 'FC-1', 'fixture-B'),
          allowed: () => true,
        ),
      ]);
      expect([for (final e in await tabA.pending()) e.id], ['a1']);
      expect([for (final e in await other.pending()) e.id], ['b1']);
    },
  );

  test(
    'diario local pre-existente (formato do commit 7bac991a) e lido e continua valido com o lock',
    () async {
      SharedPreferences.setMockInitialValues({
        '${FlashcardOfflineStore.journalPrefix}legacy-A': jsonEncode({
          'pending': [
            {
              'id': 'old-1',
              'flashcard_id': 'FC-x-1',
              'grade': 3,
              'reviewed_at': '2027-01-01T10:00:00.000Z',
              'content_version': 1,
              'owner_id': 'legacy-A',
            },
            {
              'id': 'old-2',
              'flashcard_id': 'FC-x-2',
              'grade': 1,
              'reviewed_at': '2027-01-01T10:01:00.000Z',
              'content_version': 1,
              'owner_id': 'legacy-A',
            },
          ],
          'rejected': {
            'old-0': {
              'reason': 'flashcard_unavailable',
              'event': {'id': 'old-0'},
            },
          },
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final store = FlashcardOfflineStore(
        prefs,
        'legacy-A',
        reloadBeforeEach: true,
        tabLock: _Locks().call,
      );
      expect([for (final e in await store.pending()) e.id], ['old-1', 'old-2']);
      expect((await store.rejected()).keys, ['old-0']);
      await store.reconcile(
        const FlashcardReviewReceipt(
          accepted: {'old-1'},
          duplicates: {},
          rejected: {},
        ),
      );
      expect([for (final e in await store.pending()) e.id], ['old-2']);
      expect((await store.rejected()).keys, [
        'old-0',
      ], reason: 'rejeicao nunca some');
    },
  );
}
