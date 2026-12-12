import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/request_guard.dart';

/// Small JSON cache over [SharedPreferences] for content the person has
/// already fetched once, so it can be shown again without a connection.
///
/// Two kinds of entries, kept apart by key prefix:
///  * public content (catalog nodes, question text) — not tied to an
///    account, so it survives a sign-out and is shared by whoever signs in;
///  * personal data (progress bars) — keyed by user id and removed by
///    [clearUserData] on sign-out, so nobody sees another account's numbers.
///
/// Invalidation: every successful online fetch overwrites its entry, so the
/// cache is always the last good answer. [version] is part of every key —
/// bump it to discard all saved entries when a stored shape changes.
/// Reads never throw: a missing or unreadable entry is just a miss.
class OfflineCache {
  OfflineCache(this._prefs);

  static const int version = 1;
  static const String _publicPrefix = 'offline.v$version.pub.';
  static const String _userPrefix = 'offline.v$version.usr.';

  final SharedPreferences _prefs;

  String publicKey(String key) => '$_publicPrefix$key';
  String userKey(String userId, String key) => '$_userPrefix$userId.$key';

  Object? read(String fullKey) {
    try {
      final raw = _prefs.getString(fullKey);
      if (raw == null) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String fullKey, Object value) async {
    try {
      await _prefs.setString(fullKey, jsonEncode(value));
    } catch (_) {
      // Storage full or unavailable: the cache is an optimization, never a
      // reason to fail the screen that just loaded fine.
    }
  }

  static const String _indexPrefix = 'offline.v$version.idx.';

  /// [write] for entries that pile up (one per topic opened): keeps only the
  /// [max] most recently written keys under [prefix], and no more than
  /// [maxBytes] UTF-8 bytes of stored text in total (a deck of 3,000 questions weighs far more
  /// than one of 30), removing the oldest first. The entry just written is
  /// never evicted, so a single huge deck still works for its own topic.
  Future<void> writeBounded(
    String fullKey,
    Object value, {
    required String prefix,
    int max = 40,
    int maxBytes = 3000000,
  }) async {
    await write(fullKey, value);
    try {
      final indexKey = '$_indexPrefix$prefix';
      final order = [
        ...(_prefs.getStringList(indexKey) ?? keysWithPrefix(prefix)).where(
          (k) => k != fullKey,
        ),
        fullKey,
      ];
      var bytes = 0;
      for (final k in order) {
        bytes += _byteLength(_prefs.getString(k));
      }
      while (order.length > 1 && (order.length > max || bytes > maxBytes)) {
        final oldest = order.removeAt(0);
        bytes -= _byteLength(_prefs.getString(oldest));
        await _prefs.remove(oldest);
      }
      await _prefs.setStringList(indexKey, order);
    } catch (_) {}
  }

  // UTF-8 size of the stored text (what the limit means). The platform may
  // store it with some overhead of its own (escaping), so the file on disk can
  // be somewhat larger than this.
  static int _byteLength(String? text) =>
      text == null ? 0 : utf8.encode(text).length;

  static const _protectedPrefixes = ['questions.', 'qpages.'];
  static const _contentVersionKey = 'offline.v$version.contentversion';

  /// Removes the saved question text (old whole decks and 20-question
  /// blocks). It is public content, but it is what a person could keep using
  /// offline: it is dropped when the account leaves (sign-out, deletion) or
  /// the server confirms access was lost, so it never outlives the right to
  /// read it. Online, it is simply downloaded again when a topic is opened.
  Future<void> clearProtectedContent() async {
    final prefixes = [for (final p in _protectedPrefixes) publicKey(p)];
    for (final key in _prefs.getKeys().toList()) {
      if (RegExp(r'^offline\.v1\.usr\.[^.]+\.fc\.session
          prefixes.any((p) => key == '$_indexPrefix$p')) {
        await _prefs.remove(key);
      }
    }
  }

  /// Saved questions belong to one content version of the server (it moves
  /// when questions are published, removed, quarantined or changed). When the
  /// server reports another one, what was saved may include a question that
  /// no longer exists, so it is dropped; the first version seen only records.
  Future<void> syncContentVersion(int? serverVersion) async {
    if (serverVersion == null) return;
    final known = _prefs.getInt(_contentVersionKey);
    if (known == serverVersion) return;
    if (known != null) await clearProtectedContent();
    await _prefs.setInt(_contentVersionKey, serverVersion);
  }

  /// Removes every personal entry (all accounts). Public content stays.
  Future<void> clearUserData() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(_userPrefix)) await _prefs.remove(key);
    }
  }

  /// Flashcard review journal contains no card bodies; keep it on logout,
  /// purge only when the account is deleted. Owner must be captured before
  /// the deletion request changes the auth session.
  Future<void> clearFlashcardJournal(String userId) async {
    await _prefs.remove('offline.v1.fc.journal.$userId');
  }

  /// Every full key that starts with [prefix] (used to find saved decks).
  List<String> keysWithPrefix(String prefix) => [
    for (final key in _prefs.getKeys())
      if (key.startsWith(prefix)) key,
  ];

  /// Network first, saved copy as the fallback: returns fresh [fetch] rows
  /// (and saves them) or, when the failure is the connection itself, the
  /// last saved rows under [fullKey]. Any other failure (server refused,
  /// unexpected) is returned as is, so real errors are never hidden behind
  /// stale data. Empty answers are returned but not saved.
  Future<Result<List<Map<String, dynamic>>>> rowsWithFallback(
    String fullKey,
    Future<List<dynamic>> Function() fetch, {
    Duration timeout = kRequestTimeout,
  }) async {
    try {
      final rows = (await fetch().timeout(
        timeout,
      )).cast<Map<String, dynamic>>();
      if (rows.isNotEmpty) await write(fullKey, rows);
      return Success(rows);
    } catch (error) {
      final failure = failureFromError(error);
      if (isConnectionFailure(failure)) {
        final raw = read(fullKey);
        if (raw is List && raw.isNotEmpty) {
          try {
            return Success([
              for (final row in raw) Map<String, dynamic>.from(row as Map),
            ]);
          } catch (_) {}
        }
      }
      return Error(failure);
    }
  }
}
).hasMatch(key) ||
          prefixes.any(key.startsWith) ||
          prefixes.any((p) => key == '$_indexPrefix$p')) {
        await _prefs.remove(key);
      }
    }
  }

  /// Saved questions belong to one content version of the server (it moves
  /// when questions are published, removed, quarantined or changed). When the
  /// server reports another one, what was saved may include a question that
  /// no longer exists, so it is dropped; the first version seen only records.
  Future<void> syncContentVersion(int? serverVersion) async {
    if (serverVersion == null) return;
    final known = _prefs.getInt(_contentVersionKey);
    if (known == serverVersion) return;
    if (known != null) await clearProtectedContent();
    await _prefs.setInt(_contentVersionKey, serverVersion);
  }

  /// Removes every personal entry (all accounts). Public content stays.
  Future<void> clearUserData() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(_userPrefix)) await _prefs.remove(key);
    }
  }

  /// Every full key that starts with [prefix] (used to find saved decks).
  List<String> keysWithPrefix(String prefix) => [
    for (final key in _prefs.getKeys())
      if (key.startsWith(prefix)) key,
  ];

  /// Network first, saved copy as the fallback: returns fresh [fetch] rows
  /// (and saves them) or, when the failure is the connection itself, the
  /// last saved rows under [fullKey]. Any other failure (server refused,
  /// unexpected) is returned as is, so real errors are never hidden behind
  /// stale data. Empty answers are returned but not saved.
  Future<Result<List<Map<String, dynamic>>>> rowsWithFallback(
    String fullKey,
    Future<List<dynamic>> Function() fetch, {
    Duration timeout = kRequestTimeout,
  }) async {
    try {
      final rows = (await fetch().timeout(
        timeout,
      )).cast<Map<String, dynamic>>();
      if (rows.isNotEmpty) await write(fullKey, rows);
      return Success(rows);
    } catch (error) {
      final failure = failureFromError(error);
      if (isConnectionFailure(failure)) {
        final raw = read(fullKey);
        if (raw is List && raw.isNotEmpty) {
          try {
            return Success([
              for (final row in raw) Map<String, dynamic>.from(row as Map),
            ]);
          } catch (_) {}
        }
      }
      return Error(failure);
    }
  }
}
