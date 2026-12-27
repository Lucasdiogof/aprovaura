import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/subjects/domain/entities/server_subject.dart';

/// Keeps [serverSubjects] filled: saved copy first, then the server.
class ServerSubjectsLoader {
  ServerSubjectsLoader(this._client, this._cache);

  final SupabaseClient _client;
  final OfflineCache _cache;

  static const _ttl = Duration(hours: 1);
  DateTime? _loadedAt;
  Future<void>? _inflight;

  /// Never throws. All languages at once, so switching works offline too.
  Future<void> load() {
    final at = _loadedAt;
    if (at != null && DateTime.now().difference(at) < _ttl) {
      return Future.value();
    }
    return _inflight ??= _loadAll().whenComplete(() => _inflight = null);
  }

  Future<void> _loadAll() async {
    final answered = await Future.wait([
      for (final l in AppLanguage.values) _loadLanguage(l),
    ]);
    if (answered.every((ok) => ok)) _loadedAt = DateTime.now();
  }

  /// Whether the server answered (having the function or not); false means
  /// offline or slow, so the next [load] tries again.
  Future<bool> _loadLanguage(AppLanguage language) async {
    final key = _cache.publicKey('catalog_subjects.${language.databaseLocale}');
    if (!serverSubjects.containsKey(language)) {
      _apply(language, _cache.read(key));
    }
    try {
      final rows = await _client
          .rpc<List<dynamic>>(
            'list_catalog_subjects',
            params: {'p_locale': language.databaseLocale},
          )
          .withRequestTimeout();
      if (rows.isNotEmpty) {
        _apply(language, rows);
        await _cache.write(key, rows);
      }
      return true;
    } on PostgrestException {
      return true; // older database, without the function
    } catch (_) {
      return false;
    }
  }

  /// A malformed row is skipped, never the whole list.
  static void _apply(AppLanguage language, Object? rows) {
    if (rows is! List) return;
    serverSubjects[language] = {
      for (final row in rows)
        if (row case {
          'code': final String code,
          'name': final String name,
        } when code.isNotEmpty && name.isNotEmpty)
          code: (
            area: _text(row['area']),
            icon: _text(row['icon']),
            color: _text(row['color']),
            name: name,
            description: _text(row['description']),
          ),
    };
  }

  static String? _text(Object? v) => v is String && v.isNotEmpty ? v : null;
}
