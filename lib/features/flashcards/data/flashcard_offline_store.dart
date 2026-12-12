import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:aura/features/flashcards/data/flashcard_idb.dart';
import 'package:aura/features/flashcards/data/flashcard_journal_backend.dart';
import 'package:aura/features/flashcards/data/flashcard_tab_lock.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One active session per account, pinned to its locale/scope. Protected
/// bodies are separate from a single write-ahead journal containing only
/// event metadata and cursor. Never put Markdown in the journal.
class FlashcardSavedSession {
  const FlashcardSavedSession({
    required this.id,
    required this.locale,
    required this.scope,
    required this.cards,
    required this.createdAt,
    this.index = 0,
    this.revealed = false,
    this.ratings = const [],
  });
  final String id, locale;
  final FlashcardScope scope;
  final List<Flashcard> cards;
  final DateTime createdAt;
  final int index;
  final bool revealed;
  final List<FlashcardReviewEvent> ratings;

  FlashcardSavedSession cursor(
    int index,
    bool revealed, {
    FlashcardReviewEvent? rating,
  }) => FlashcardSavedSession(
    id: id,
    locale: locale,
    scope: scope,
    cards: cards,
    createdAt: createdAt,
    index: index,
    revealed: revealed,
    ratings: rating == null ? ratings : [...ratings, rating],
  );

  Map<String, dynamic> deckJson() => {
    'id': id,
    'locale': locale,
    'scope': scope.toJson(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'cards': cards.map((c) => c.toJson()).toList(),
  };
}

/// SharedPreferences follows the app's current offline storage pattern.
/// Unlike the generic best-effort cache, journal writes must succeed before
/// the UI advances. One instance per active account; operations serialized
/// with a process-wide per-owner lock (also covers multiple route instances).
class FlashcardOfflineStore {
  FlashcardOfflineStore(
    this._prefs,
    this.owner, {
    bool? reloadBeforeEach,
    Future<T> Function<T>(String name, Future<T> Function() action)? tabLock,
    FlashcardJournalBackend? journal,
  }) : _journalBackend = journal ?? _defaultJournal(_prefs),
       _reload = reloadBeforeEach ?? kIsWeb,
       _tabLock = tabLock ?? (kIsWeb ? withTabLock : _noLock);
  static Future<T> _noLock<T>(String name, Future<T> Function() action) =>
      action();
  final Future<T> Function<T>(String name, Future<T> Function() action)
  _tabLock;
  final SharedPreferences _prefs;
  final FlashcardJournalBackend _journalBackend;

  /// Web: IndexedDB (transacional, consistente entre abas) com migração do
  /// diário antigo; demais plataformas e Web sem IndexedDB: SharedPreferences.
  static FlashcardJournalBackend _defaultJournal(SharedPreferences prefs) {
    final kv = kIsWeb ? openFlashcardKv() : null;
    return kv == null
        ? PrefsJournalBackend(prefs)
        : MigratingJournalBackend(kv, prefs);
  }

  /// Web: other tabs write the same localStorage while this tab keeps an
  /// in-memory copy; without a refresh a read-modify-write of the journal
  /// would overwrite the other tab's events. Android uses commit() and one
  /// process, so it does not pay the cost of a reload per operation.
  final bool _reload;
  final String owner;
  static final Map<String, Future<void>> _tails = {};
  static const journalPrefix = flashcardJournalPrefix;
  static final Set<String> _deletedOwners = {};
  static String deckPrefixFor(String owner) =>
      'offline.v1.usr.$owner.fc.session.';
  static String deckKeyFor(String owner, String locale, String id) =>
      '${deckPrefixFor(owner)}$locale.$id';
  String _deckKey(String locale, String id) => deckKeyFor(owner, locale, id);
  static const prefsPrefix = 'offline.v1.fc.prefs.';
  static const rrPrefix = 'offline.v1.fc.rr.';

  /// Offline fallback for a multi-topic trail step: plain round-robin so no
  /// topic is ignored while there is no server to rank them. Not protected
  /// content (an index only); removed with the account.
  Future<int> nextRoundRobin(String stepId, int count) => _serial(() async {
    final key = '$rrPrefix$owner.$stepId';
    final next = ((_prefs.getInt(key) ?? -1) + 1) % count;
    await _prefs.setInt(key, next);
    return next;
  });

  /// Study sizes: not protected content, survives logout (like the journal),
  /// removed with the account. A corrupt value falls back to the defaults.
  Future<FlashcardPrefs> prefs() => _serial(() async {
    final raw = _prefs.getString('$prefsPrefix$owner');
    if (raw == null) return const FlashcardPrefs();
    try {
      return FlashcardPrefs.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const FlashcardPrefs();
    }
  });

  Future<void> savePrefs(FlashcardPrefs value) => _serial(() async {
    if (_deletedOwners.contains(owner)) {
      throw StateError('flashcard_account_deleted');
    }
    await _prefs.setString('$prefsPrefix$owner', jsonEncode(value.toJson()));
  });

  Future<T> _serial<T>(Future<T> Function() action) {
    // Chain per SharedPreferences instance (= per tab) and owner; the tab lock
    // then excludes other tabs for the whole reload + read-modify-write.
    final key = '${identityHashCode(_prefs)}:$owner';
    final previous = _tails[key] ?? Future<void>.value();
    final result = previous.then(
      (_) => _tabLock('aura-fc-journal:$owner', () async {
        if (_reload) await _prefs.reload();
        return action();
      }),
    );
    final tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    _tails[key] = tail;
    tail.whenComplete(() {
      if (identical(_tails[key], tail)) _tails.remove(key);
    });
    return result;
  }

  Future<Map<String, dynamic>> _readJournal() async {
    if (_deletedOwners.contains(owner))
      throw StateError('flashcard_account_deleted');
    final raw = await _journalBackend.read(owner);
    if (raw == null)
      return {'pending': <Object>[], 'rejected': <String, dynamic>{}};
    // A corrupt journal is NOT silently replaced; stop and surface a failure.
    final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (j['pending'] is! List || j['rejected'] is! Map)
      throw const FormatException('invalid_flashcard_journal');
    return j;
  }

  Future<void> _writeJournal(Map<String, dynamic> j) async {
    if (_deletedOwners.contains(owner))
      throw StateError('flashcard_account_deleted');
    await _journalBackend.write(owner, jsonEncode(j));
  }

  Future<FlashcardSavedSession?> readSession(
    String locale, {
    FlashcardScope? scope,
  }) => _serial(() async {
    final j = await _readJournal();
    final cursor = j['cursor'];
    if (cursor is! Map || cursor['locale'] != locale || cursor['id'] is! String)
      return null;
    final raw = _prefs.getString(_deckKey(locale, cursor['id'] as String));
    if (raw == null) return null;
    final deck = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (deck['owner'] != owner ||
        deck['locale'] != locale ||
        cursor['id'] != deck['id'])
      return null;
    final savedScope = FlashcardScope.fromJson(
      Map<String, dynamic>.from(deck['scope'] as Map),
    );
    if (scope != null && !scope.matches(savedScope)) return null;
    final cards = [
      for (final c in deck['cards'] as List)
        Flashcard.fromJson(Map<String, dynamic>.from(c as Map)),
    ];
    final index = cursor['index'] as int;
    if (cards.length > 100 || index < 0 || index >= cards.length) return null;
    return FlashcardSavedSession(
      id: deck['id'] as String,
      locale: locale,
      scope: savedScope,
      cards: cards,
      createdAt: DateTime.parse(deck['created_at'] as String),
      index: index,
      revealed: cursor['revealed'] == true,
      ratings: [
        for (final raw in (cursor['ratings'] as List? ?? const []))
          FlashcardReviewEvent.fromJson(Map<String, dynamic>.from(raw as Map)),
      ],
    );
  });

  Future<void> start(
    FlashcardSavedSession session, {
    required bool Function() allowed,
  }) => _serial(() async {
    if (!allowed()) throw StateError('flashcard_access_revoked');
    if (session.cards.isEmpty || session.cards.length > 100)
      throw ArgumentError('invalid_session_size');
    final encoded = jsonEncode({...session.deckJson(), 'owner': owner});
    if (utf8.encode(encoded).length > 1500000)
      throw StateError('flashcard_session_too_large');
    final key = _deckKey(session.locale, session.id);
    if (!await _prefs.setString(key, encoded))
      throw StateError('flashcard_cache_write_failed');
    try {
      if (!allowed()) throw StateError('flashcard_access_revoked');
      final j = await _readJournal();
      j['cursor'] = {
        'id': session.id,
        'locale': session.locale,
        'index': 0,
        'revealed': false,
        'ratings': <Object>[],
      };
      await _writeJournal(j);
      if (!allowed()) throw StateError('flashcard_access_revoked');
    } catch (_) {
      // If the journal was actually committed before an uncertain write
      // result, keep the deck for recovery (only if still authorized).
      final current = (await _readJournal())['cursor'];
      if (!allowed() || current is! Map || current['id'] != session.id)
        await _prefs.remove(key);
      rethrow;
    }
    // New deck -> journal pointer -> delete old deck. A crash before the
    // pointer switch does not overwrite a previously interrupted session.
    for (final k in _prefs.getKeys().toList()) {
      if (k.startsWith(deckPrefixFor(owner)) && k != key)
        await _prefs.remove(k);
    }
  });

  Future<void> reveal(FlashcardSavedSession session) => _serial(() async {
    final j = await _readJournal();
    _checkCursor(j, session);
    j['cursor'] = {
      ...Map<String, dynamic>.from(j['cursor'] as Map),
      'revealed': true,
    };
    await _writeJournal(j);
  });

  void _checkCursor(Map<String, dynamic> j, FlashcardSavedSession session) {
    final c = j['cursor'];
    if (c is! Map ||
        c['id'] != session.id ||
        c['locale'] != session.locale ||
        c['index'] != session.index)
      throw StateError('flashcard_session_changed');
  }

  /// Atomic journal replacement: append event AND advance cursor. On crash
  /// before/after this write, either neither or both are persisted.
  Future<void> record(
    FlashcardSavedSession session,
    FlashcardReviewEvent event, {
    required bool Function() allowed,
  }) => _serial(() async {
    if (!allowed() || event.ownerId != owner)
      throw StateError('flashcard_access_revoked');
    final j = await _readJournal();
    _checkCursor(j, session);
    final pending = List<Object?>.from(j['pending'] as List);
    if (pending.length >= 10000)
      throw StateError('flashcard_queue_full_sync_required');
    if (session.index >= session.cards.length ||
        event.cardId != session.cards[session.index].id ||
        event.contentVersion != session.cards[session.index].version ||
        (j['cursor'] as Map)['revealed'] != true) {
      throw StateError('flashcard_event_mismatch');
    }
    if (pending.any((r) => (r as Map)['id'] == event.id))
      throw StateError('flashcard_event_duplicate');
    pending.add(event.toJson());
    j['pending'] = pending;
    final cursor = Map<String, dynamic>.from(j['cursor'] as Map);
    j['cursor'] = {
      ...cursor,
      'index': session.index + 1,
      'revealed': false,
      'ratings': [...(cursor['ratings'] as List? ?? const []), event.toJson()],
    };
    await _writeJournal(j);
  });

  Future<List<FlashcardReviewEvent>> pending() => _serial(() async {
    final j = await _readJournal();
    return [
      for (final p in j['pending'] as List)
        FlashcardReviewEvent.fromJson(Map<String, dynamic>.from(p as Map)),
    ];
  });

  Future<Map<String, dynamic>> rejected() => _serial(
    () async =>
        Map<String, dynamic>.from((await _readJournal())['rejected'] as Map),
  );

  /// Remove only explicit acknowledgements. Permanent failures go into a
  /// visible rejection ledger, never silently dropped or retried forever.
  Future<void> reconcile(FlashcardReviewReceipt receipt) => _serial(() async {
    final j = await _readJournal();
    final rejected = Map<String, dynamic>.from(j['rejected'] as Map);
    final remaining = <Object?>[];
    for (final raw in j['pending'] as List) {
      final e = FlashcardReviewEvent.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      if (receipt.acknowledged(e.id)) continue;
      final reason = receipt.rejected[e.id];
      if (reason != null &&
          const {
            'flashcard_unavailable',
            'flashcard_version_changed',
            'invalid_review_time',
            'invalid_review',
            'event_id_conflict',
            'wrong_account',
          }.contains(reason)) {
        rejected[e.id] = {'reason': reason, 'event': raw};
      } else {
        remaining.add(raw);
      }
    }
    j['pending'] = remaining;
    j['rejected'] = rejected;
    await _writeJournal(j);
  });

  /// Logout/loss of access: remove protected bodies, keep owner-scoped journal.
  Future<void> clearDeck() => _serial(_clearDeck);
  Future<void> _clearDeck() async {
    for (final k in _prefs.getKeys().toList()) {
      if (k.startsWith(deckPrefixFor(owner)) ||
          k == 'offline.v1.usr.$owner.fc.session')
        await _prefs.remove(k);
    }
  }

  Future<void> complete(FlashcardSavedSession session) => _serial(() async {
    final cursor = (await _readJournal())['cursor'];
    if (cursor is Map &&
        cursor['id'] == session.id &&
        (cursor['index'] as int) >= session.cards.length) {
      await _prefs.remove(_deckKey(session.locale, session.id));
    }
  });
  Future<bool> hasRecorded(String sessionId, String eventId) =>
      _serial(() async {
        final cursor = (await _readJournal())['cursor'];
        return cursor is Map &&
            cursor['id'] == sessionId &&
            (cursor['ratings'] as List? ?? const []).any(
              (r) => (r as Map)['id'] == eventId,
            );
      });

  /// Account deletion only (call before the authenticated owner is lost).
  Future<void> deleteAccountData() {
    _deletedOwners.add(owner);
    return _serial(() async {
      await _clearDeck();
      await _prefs.remove('$prefsPrefix$owner');
      for (final k in _prefs.getKeys().toList()) {
        if (k.startsWith('$rrPrefix$owner.')) await _prefs.remove(k);
      }
      await _journalBackend.delete(owner);
    });
  }
}
