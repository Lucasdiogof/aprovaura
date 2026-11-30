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

  @override
  Future<List<String>> subjectKeys(ContentCategory category) async {
    try {
      final rows = await _client
          .rpc<List<dynamic>>(
            'content_category_subjects',
            params: {'p_category': category.dbValue},
          )
          .withRequestTimeout();
      final keys = [for (final row in rows) (row as Map)['subject'] as String];
      if (keys.isEmpty) return fallback(category);
      _counts[category] = {
        for (final row in rows)
          (row as Map)['subject'] as String:
              ((row['question_count'] ?? row['count'] ?? 0) as num).toInt(),
      };
      await _cache.write(_key(category), keys);
      return ordered(category, keys);
    } catch (_) {
      // Offline, slow, or RPC not deployed yet: last good answer, else fallback.
      final cached = _cache.read(_key(category));
      if (cached is List && cached.isNotEmpty) {
        return ordered(category, cached.cast<String>());
      }
      return fallback(category);
    }
  }
}
