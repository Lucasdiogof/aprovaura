import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';

/// Which subjects an objective offers, as `catalog_nodes.subject` keys.
abstract class SubjectCatalogRepository {
  Future<List<String>> subjectKeys(ContentCategory category);

  /// Unique questions of [subject] in [category], once loaded; null if unknown.
  int? countOf(ContentCategory category, String subject) => null;
}

class SubjectCatalogRepositoryImpl implements SubjectCatalogRepository {
  SubjectCatalogRepositoryImpl(this._client, this._cache);

  final SupabaseClient _client;
  final OfflineCache _cache;
  final _counts = <ContentCategory, Map<String, int>>{};

  @override
  int? countOf(ContentCategory category, String subject) =>
      _counts[category]?[subject];

  /// Subjects that are not question banks in `catalog_nodes` (essay and
  /// current events); they belong to the school objectives.
  static const _extras = ['atualidades', 'redacao'];

  String _key(ContentCategory c) =>
      _cache.publicKey('category_subjects.${c.dbValue}');

  /// Without server data: the 16 classics for ENEM and Vestibulares,
  /// nothing for Concursos (no silent fallback across objectives).
  static List<String> fallback(ContentCategory category) =>
      category == ContentCategory.concurso
      ? const []
      : [for (final s in Subject.values) s.key];

  /// Known subjects first (enum order), then new ones as the server sent them.
  static List<String> ordered(ContentCategory category, List<String> keys) {
    final all = {...keys, if (category != ContentCategory.concurso) ..._extras};
    final known = [
      for (final s in Subject.values)
        if (all.contains(s.key)) s.key,
    ];
    return [...known, ...all.where((k) => Subject.fromKey(k) == null)];
  }

  /// Subjects of every objective, to tell objective-specific ones from the
  /// generic ones that appear everywhere. Filled as RPC/cache answers arrive.
  final _known = <ContentCategory, Set<String>>{};

  /// What [category] offers: server answer (also cached), else the cache, else
  /// null. Updates [_counts] only from the server.
  Future<List<String>?> _load(ContentCategory category) async {
    try {
      final rows = await _client
          .rpc<List<dynamic>>(
            'content_category_subjects',
            params: {'p_category': category.dbValue},
          )
          .withRequestTimeout();
      final keys = [for (final row in rows) (row as Map)['subject'] as String];
      if (keys.isEmpty) return null;
      _counts[category] = {
        for (final row in rows)
          (row as Map)['subject'] as String:
              ((row['question_count'] ?? row['count'] ?? 0) as num).toInt(),
      };
      await _cache.write(_key(category), keys);
      return keys;
    } catch (_) {
      // Offline, slow, or RPC not deployed yet: last good answer.
      final cached = _cache.read(_key(category));
      return cached is List && cached.isNotEmpty ? cached.cast<String>() : null;
    }
  }

  /// What the person has answered per subject in [category]; empty when
  /// signed out, offline, or `my_subject_activity` is not deployed yet.
  Future<Map<String, SubjectActivity>> _activity(
    ContentCategory category,
  ) async {
    try {
      final rows = await _client
          .rpc<List<dynamic>>(
            'my_subject_activity',
            params: {'p_category': category.dbValue},
          )
          .withRequestTimeout();
      return {
        for (final row in rows)
          (row as Map)['subject'] as String: (
            answered: ((row['answered'] ?? 0) as num).toInt(),
            last: DateTime.tryParse('${row['last_answered_at']}'),
          ),
      };
    } catch (_) {
      return const {};
    }
  }

  /// Grid order: what the person has been studying (answered in the last
  /// [recentDays] first, then most answered), then the subjects specific to
  /// the objective (offered by fewer objectives), then more questions, then
  /// key. Redação is always last.
  static List<String> prioritize(
    List<String> keys, {
    Map<String, int> counts = const {},
    Map<String, int> spread = const {},
    Map<String, SubjectActivity> activity = const {},
    DateTime? now,
    int recentDays = 30,
  }) {
    final since = (now ?? DateTime.now()).subtract(Duration(days: recentDays));
    SubjectActivity? studied(String k) {
      final a = activity[k];
      return a != null && a.answered > 0 ? a : null;
    }

    int tier(String k) => studied(k) == null
        ? 2
        : (studied(k)!.last?.isAfter(since) ?? false)
        ? 0
        : 1;
    int cmp(String a, String b) {
      var r = tier(a).compareTo(tier(b));
      if (r != 0) return r;
      if (tier(a) < 2) {
        r = studied(b)!.answered.compareTo(studied(a)!.answered);
        if (r != 0) return r;
      }
      r = (spread[a] ?? 0).compareTo(spread[b] ?? 0);
      if (r != 0) return r;
      r = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      return r != 0 ? r : a.compareTo(b);
    }

    final sorted = keys.where((k) => k != 'redacao').toList()..sort(cmp);
    return [...sorted, ...keys.where((k) => k == 'redacao')];
  }

  @override
  Future<List<String>> subjectKeys(ContentCategory category) async {
    final results = await Future.wait([
      for (final c in ContentCategory.values) _load(c),
      _activity(category),
    ]);
    for (final (i, c) in ContentCategory.values.indexed) {
      final keys = results[i] as List<String>?;
      if (keys != null) _known[c] = keys.toSet();
    }
    final keys = results[ContentCategory.values.indexOf(category)];
    if (keys == null) return fallback(category);
    return prioritize(
      ordered(category, keys as List<String>),
      counts: _counts[category] ?? const {},
      spread: {
        for (final k in keys)
          k: _known.values.where((s) => s.contains(k)).length,
      },
      activity: results.last as Map<String, SubjectActivity>,
    );
  }
}

/// Answers a person has given in one subject of one objective.
typedef SubjectActivity = ({int answered, DateTime? last});
