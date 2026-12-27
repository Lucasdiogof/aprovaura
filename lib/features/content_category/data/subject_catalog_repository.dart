import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';

/// Which subjects an objective offers, as `catalog_nodes.subject` keys.
abstract class SubjectCatalogRepository {
  Future<List<String>> subjectKeys(ContentCategory category);

  /// Last ordered answer of [subjectKeys] held in memory, so a screen can open
  /// with it while [refreshSubjectKeys] runs. Null until the first answer.
  List<String>? peekSubjectKeys(ContentCategory category) => null;

  /// Like [subjectKeys] but asks the server again for [category] (the other
  /// objectives only feed the "spread" ranking and keep their own TTL).
  Future<List<String>> refreshSubjectKeys(ContentCategory category) =>
      subjectKeys(category);

  /// Unique questions of [subject] in [category], once loaded; null if unknown.
  int? countOf(ContentCategory category, String subject) => null;
}

class SubjectCatalogRepositoryImpl implements SubjectCatalogRepository {
  SubjectCatalogRepositoryImpl(this._client, this._cache, {this.describe});

  /// Loads what the server says about its subjects (name, icon, area), so a new
  /// one is already described when it first shows up in a list.
  final Future<void> Function()? describe;

  final SupabaseClient _client;
  final OfflineCache _cache;
  final _counts = <ContentCategory, Map<String, int>>{};

  /// Server answers (raw order) and when they arrived; ordered results and
  /// calls already in flight, so identical requests share one round trip.
  final _raw = <ContentCategory, List<String>>{};
  final _rawAt = <ContentCategory, DateTime>{};
  final _ordered = <ContentCategory, ({List<String> keys, DateTime at})>{};
  final _inflight = <ContentCategory, Future<List<String>>>{};

  /// A memoised answer younger than this is served without any request;
  /// the data only changes when questions are published or the person
  /// answers, and the screen revalidates in the background anyway.
  static const _ttl = Duration(minutes: 2);
  static const _otherTtl = Duration(minutes: 10);

  String? _memoUser;

  /// The order depends on what the signed-in person answered: another
  /// account (or a sign-out) never sees the previous one's memo.
  void _guardUser() {
    final id = _client.auth.currentUser?.id;
    if (id == _memoUser) return;
    _memoUser = id;
    _ordered.clear();
  }

  @override
  List<String>? peekSubjectKeys(ContentCategory category) {
    _guardUser();
    final memo = _ordered[category];
    if (memo != null) return memo.keys;
    // Objective never opened in this session, but its subjects are known
    // (they were fetched to rank the others): show them now, without the
    // person's activity ordering, which arrives right after.
    final raw = _raw[category];
    return raw == null ? null : _rank(category, raw, const {});
  }

  List<String> _rank(
    ContentCategory category,
    List<String> keys,
    Map<String, SubjectActivity> activity,
  ) => prioritize(
    ordered(category, keys),
    counts: _counts[category] ?? const {},
    spread: {
      for (final k in keys) k: _known.values.where((s) => s.contains(k)).length,
    },
    activity: activity,
  );

  @override
  int? countOf(ContentCategory category, String subject) =>
      _counts[category]?[subject];

  /// Subjects that are not question banks in `catalog_nodes` (essay and
  /// current events); they belong to the school objectives.
  static const _extras = ['atualidades', 'redacao'];

  String _key(ContentCategory c) =>
      _cache.publicKey('category_subjects.${c.dbValue}');

  /// Without server data: the 16 classics for ENEM and Vestibulares,
  /// nothing for the others (no silent fallback across objectives).
  static List<String> fallback(ContentCategory category) =>
      category.isSchool ? [for (final s in Subject.values) s.key] : const [];

  /// Known subjects first (enum order), then new ones as the server sent them.
  static List<String> ordered(ContentCategory category, List<String> keys) {
    final all = {...keys, if (category.isSchool) ..._extras};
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
  Future<List<String>?> _load(
    ContentCategory category, {
    bool force = false,
  }) async {
    final at = _rawAt[category];
    if (!force &&
        at != null &&
        DateTime.now().difference(at) < _otherTtl &&
        _raw[category] != null) {
      return _raw[category];
    }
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
      _raw[category] = keys;
      _rawAt[category] = DateTime.now();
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
  Future<List<String>> subjectKeys(ContentCategory category) {
    _guardUser();
    final memo = _ordered[category];
    if (memo != null && DateTime.now().difference(memo.at) < _ttl) {
      return Future.value(memo.keys);
    }
    return _fetch(category, force: false);
  }

  @override
  Future<List<String>> refreshSubjectKeys(ContentCategory category) {
    _guardUser();
    return _fetch(category, force: true);
  }

  Future<List<String>> _fetch(ContentCategory category, {required bool force}) {
    final pending = _inflight[category];
    if (pending != null) return pending;
    final run = Future.wait([
      _compute(category, force: force),
      if (describe case final describe?)
        describe().then((_) => const <String>[]),
    ]).then((r) => r.first);
    _inflight[category] = run;
    return run.whenComplete(() => _inflight.remove(category));
  }

  /// `practice_overview` answers all objectives and the person's
  /// activity in one request; false once the server turned out not to have it
  /// (older deployment), so the legacy calls below are used without retrying.
  bool _overviewSupported = true;

  /// Content version of the last overview; it moves when questions change.
  int? contentVersion;

  /// Fills subjects/counts of all objectives from one `practice_overview`
  /// call and returns the activity of [category]; null when unusable.
  Future<Map<String, SubjectActivity>?> _overview(
    ContentCategory category,
  ) async {
    if (!_overviewSupported) return null;
    try {
      final data = await _client
          .rpc<dynamic>('practice_overview')
          .withRequestTimeout();
      if (data is! Map) {
        _overviewSupported = false;
        return null;
      }
      final subjects = (data['subjects'] as Map?) ?? const {};
      for (final c in ContentCategory.values) {
        final rows = subjects[c.dbValue];
        if (rows is! List || rows.isEmpty) continue;
        final keys = [for (final r in rows) (r as Map)['subject'] as String];
        _counts[c] = {
          for (final r in rows)
            (r as Map)['subject'] as String: ((r['count'] ?? 0) as num).toInt(),
        };
        _raw[c] = keys;
        _rawAt[c] = DateTime.now();
        await _cache.write(_key(c), keys);
      }
      contentVersion = (data['version'] as num?)?.toInt();
      await _cache.syncContentVersion(contentVersion);
      final activity = ((data['activity'] as Map?)?[category.dbValue]) as List?;
      return {
        for (final r in activity ?? const [])
          (r as Map)['subject'] as String: (
            answered: ((r['answered'] ?? 0) as num).toInt(),
            last: DateTime.tryParse('${r['last']}'),
          ),
      };
    } on PostgrestException catch (e) {
      // PGRST202 / 42883: function not deployed yet.
      if (e.code == 'PGRST202' || e.code == '42883') _overviewSupported = false;
      return null;
    } catch (_) {
      return null; // offline or slow: the legacy path falls back to the cache
    }
  }

  Future<List<String>> _compute(
    ContentCategory category, {
    required bool force,
  }) async {
    final activity = await _overview(category);
    if (activity != null) {
      for (final c in ContentCategory.values) {
        final k = _raw[c];
        if (k != null) _known[c] = k.toSet();
      }
      final keys = _raw[category];
      if (keys == null) return fallback(category);
      final result = _rank(category, keys, activity);
      _ordered[category] = (keys: result, at: DateTime.now());
      return result;
    }
    final results = await Future.wait([
      for (final c in ContentCategory.values)
        _load(c, force: force && c == category),
      _activity(category),
    ]);
    for (final (i, c) in ContentCategory.values.indexed) {
      final keys = results[i] as List<String>?;
      if (keys != null) _known[c] = keys.toSet();
    }
    final keys = results[ContentCategory.values.indexOf(category)];
    if (keys == null) return fallback(category);
    final result = _rank(
      category,
      keys as List<String>,
      results.last as Map<String, SubjectActivity>,
    );
    _ordered[category] = (keys: result, at: DateTime.now());
    return result;
  }
}

/// Answers a person has given in one subject of one objective.
typedef SubjectActivity = ({int answered, DateTime? last});
