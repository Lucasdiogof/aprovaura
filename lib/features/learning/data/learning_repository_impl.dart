import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/content_category/data/category_rpc.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/learning/data/learning_models.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';

class LearningRepositoryImpl implements LearningRepository {
  LearningRepositoryImpl(
    this._client,
    this._localeCubit,
    this._cache, {
    ContentCategory? Function()? categorySource,
  }) : _categorySource = categorySource ?? _noCategory;

  static ContentCategory? _noCategory() => null;

  /// The objective being studied; null = no filter.
  final ContentCategory? Function() _categorySource;

  final SupabaseClient _client;
  final LocaleCubit _localeCubit;
  final OfflineCache _cache;

  String get _locale => _localeCubit.state.databaseLocale;
  String get _category => _categorySource()?.dbValue ?? 'all';
  String? get _uid => _client.auth.currentUser?.id;

  Future<Object?> _rpc(String fn, Map<String, dynamic> params) =>
      categoryRpcOf<Object?>(_client, fn, {
        ...params,
        'p_locale': _locale,
      }, _categorySource()).withRequestTimeout();

  static List<Map<String, dynamic>> _rows(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List) throw const FormatException('esperava lista');
    return [for (final r in raw) Map<String, dynamic>.from(r as Map)];
  }

  /// Linhas malformadas são ignoradas: uma ficha ruim não derruba a lista.
  static List<T> _parseRows<T>(
    List<Map<String, dynamic>> rows,
    T Function(Map<String, dynamic>) parse,
  ) => [
    for (final r in rows)
      ?(() {
        try {
          return parse(r);
        } on FormatException {
          return null;
        }
      })(),
  ];

  // ---- Teoria: conteúdo público em cache; marcas de leitura/favorito por conta.

  String _listKey(String? nodeId, String? subject, String kind) =>
      _cache.publicKey(
        'theory.$_locale.list.${nodeId ?? 'all'}.${subject ?? 'all'}.$kind.'
        '$_category',
      );

  String _sheetKey(String slug) =>
      _cache.publicKey('theory.$_locale.sheet.$slug.$_category');

  Map<String, dynamic> _stripFlags(Map<String, dynamic> row) => {...row}
    ..remove('is_read')
    ..remove('is_favorite');

  String? get _flagsKey {
    final uid = _uid;
    return uid == null ? null : _cache.userKey(uid, 'theory.flags');
  }

  Map<String, dynamic> _flags() {
    final key = _flagsKey;
    final raw = key == null ? null : _cache.read(key);
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  Future<void> _saveFlags(Map<String, dynamic> flags) async {
    final key = _flagsKey;
    if (key != null) await _cache.write(key, flags);
  }

  Future<void> _rememberFlags(Iterable<TheorySheetSummary> sheets) async {
    final flags = _flags();
    for (final s in sheets) {
      flags[s.id] = [s.isRead, s.isFavorite];
    }
    await _saveFlags(flags);
  }

  Future<void> _setFlag(String id, {bool? read, bool? favorite}) async {
    final flags = _flags();
    final old = flags[id];
    final r = old is List && old.length == 2 ? old : [false, false];
    flags[id] = [read ?? r[0], favorite ?? r[1]];
    await _saveFlags(flags);
  }

  TheorySheetSummary _overlay(TheorySheetSummary s) {
    final f = _flags()[s.id];
    if (f is! List || f.length != 2) return s;
    return s.copyWith(isRead: f[0] == true, isFavorite: f[1] == true);
  }

  @override
  Future<List<TheorySheetSummary>?> cachedSheets({
    String? catalogNodeId,
    String? subject,
  }) async {
    final raw = _cache.read(_listKey(catalogNodeId, subject, 'all'));
    if (raw is! List || raw.isEmpty) return null;
    try {
      final rows = _rows(raw);
      return [
        for (final s in _parseRows(rows, theorySummaryFromJson)) _overlay(s),
      ];
    } catch (_) {
      return null;
    }
  }

  @override
  Future<TheorySheet?> cachedSheet(String slug) async {
    final raw = _cache.read(_sheetKey(slug));
    if (raw is! Map) return null;
    try {
      final sheet = theorySheetFromJson(Map<String, dynamic>.from(raw));
      return TheorySheet(
        summary: _overlay(sheet.summary),
        bodyMd: sheet.bodyMd,
        nodeTitle: sheet.nodeTitle,
        references: sheet.references,
        referenceDate: sheet.referenceDate,
        expiresAt: sheet.expiresAt,
        previousSlug: sheet.previousSlug,
        nextSlug: sheet.nextSlug,
        questionCount: sheet.questionCount,
        requestedLocaleServed: sheet.requestedLocaleServed,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<List<TheorySheetSummary>>> listSheets({
    String? catalogNodeId,
    String? subject,
    TheoryKind? kind,
  }) async {
    try {
      final rows = _rows(
        await _rpc('list_theory_sheets', {
          'p_catalog_node_id': catalogNodeId,
          'p_subject': subject,
          'p_kind': kind == null ? null : theoryKindToWire(kind),
        }),
      );
      final sheets = _parseRows(rows, theorySummaryFromJson);
      // Resposta vazia não é gravada: esconderia conteúdo que o servidor
      // voltou a oferecer.
      if (sheets.isNotEmpty) {
        await _cache.writeBounded(
          _listKey(
            catalogNodeId,
            subject,
            kind == null ? 'all' : theoryKindToWire(kind),
          ),
          [for (final r in rows) _stripFlags(r)],
          prefix: _cache.publicKey('theory.$_locale.list.'),
          max: 40,
        );
        await _rememberFlags(sheets);
      }
      return Success(sheets);
    } catch (error) {
      return Error(failureFromError(error));
    }
  }

  @override
  Future<Result<TheorySheet>> getSheet(String slug) async {
    try {
      final raw = await _rpc('get_theory_sheet', {'p_slug': slug});
      if (raw is! Map) return Error(ServerFailure());
      final json = Map<String, dynamic>.from(raw);
      final sheet = theorySheetFromJson(json);
      if (sheet.bodyMd.isNotEmpty) {
        await _cache.writeBounded(
          _sheetKey(slug),
          _stripFlags(json),
          prefix: _cache.publicKey('theory.$_locale.sheet.'),
          max: 60,
        );
      }
      await _rememberFlags([sheet.summary]);
      return Success(sheet);
    } catch (error) {
      return Error(failureFromError(error));
    }
  }

  Future<Result<void>> _write(
    String fn,
    Map<String, dynamic> params, [
    Future<void> Function()? onSuccess,
  ]) async {
    try {
      await _client.rpc<Object?>(fn, params: params).withRequestTimeout();
      await onSuccess?.call();
      return const Success(null);
    } catch (error) {
      return Error(failureFromError(error));
    }
  }

  @override
  Future<Result<void>> touchSheet(String sheetId, {double? progress}) => _write(
    'touch_theory_sheet',
    {'p_sheet_id': sheetId, 'p_progress': ?progress},
  );

  @override
  Future<Result<void>> markSheetRead(String sheetId) => _write(
    'mark_theory_read',
    {'p_sheet_id': sheetId},
    () => _setFlag(sheetId, read: true),
  );

  @override
  Future<Result<void>> setSheetFavorite(
    String sheetId, {
    required bool value,
  }) => _write('set_theory_favorite', {
    'p_sheet_id': sheetId,
    'p_value': value,
  }, () => _setFlag(sheetId, favorite: value));

  // ---- Trilhas: dependem da conta (matrícula/progresso), cache por usuário.

  /// Rede primeiro; só falha de conexão cai na cópia salva da conta.
  Future<Result<T>> _userRead<T>(
    String keyName,
    String prefixName,
    Future<Object?> Function() fetch,
    T Function(Object? raw) parse,
  ) async {
    final uid = _uid;
    final key = uid == null ? null : _cache.userKey(uid, keyName);
    try {
      final raw = await fetch();
      final result = parse(raw);
      final empty = raw == null || (raw is List && raw.isEmpty);
      if (key != null && !empty) {
        await _cache.writeBounded(
          key,
          raw,
          prefix: _cache.userKey(uid!, prefixName),
          max: 30,
        );
      }
      return Success(result);
    } catch (error) {
      final failure = failureFromError(error);
      if (key != null && isConnectionFailure(failure)) {
        final saved = _cache.read(key);
        if (saved != null) {
          try {
            return Success(parse(saved));
          } catch (_) {}
        }
      }
      return Error(failure);
    }
  }

  @override
  Future<Result<List<LearningTrackSummary>>> listTracks({
    String? subject,
    bool allCategories = false,
  }) => _userRead(
    'learning.tracks.$_locale.${subject ?? 'all'}.${allCategories ? 'any' : _category}',
    'learning.tracks.',
    () => allCategories
        ? _client
              .rpc<Object?>(
                'list_learning_tracks',
                params: {'p_subject': subject, 'p_locale': _locale},
              )
              .withRequestTimeout()
        : _rpc('list_learning_tracks', {'p_subject': subject}),
    (raw) => _parseRows(_rows(raw), trackSummaryFromJson),
  );

  @override
  Future<Result<LearningTrackDetail>> getTrack(String slug) => _userRead(
    'learning.track.$_locale.$slug.$_category',
    'learning.track.',
    () => _rpc('get_learning_track', {'p_slug': slug}),
    (raw) {
      if (raw is! Map) throw const FormatException('esperava objeto');
      return trackDetailFromJson(Map<String, dynamic>.from(raw));
    },
  );

  @override
  Future<Result<void>> startTrack(String trackId) =>
      _write('start_learning_track', {'p_track_id': trackId});

  @override
  Future<Result<TrackStep>> recordStepProgress(
    String stepId, {
    required String event,
  }) async {
    try {
      // Mesmo idioma/objetivo de get_learning_track: a etapa devolvida
      // substitui a da tela (título e contagem de prática).
      // 'study_done': etapas flashcards/error_review; o servidor confere o criterio.
      final raw = event == 'study_done'
          ? await _rpc('complete_study_step', {'p_step_id': stepId})
          : await _rpc('record_track_step_progress', {
              'p_step_id': stepId,
              'p_event': event,
            });
      if (raw is! Map) return Error(ServerFailure());
      return Success(trackStepFromJson(Map<String, dynamic>.from(raw)));
    } catch (error) {
      return Error(failureFromError(error));
    }
  }

  @override
  Future<Result<String?>> nextPracticeNode(
    String stepId,
    List<String> nodeIds,
  ) async {
    try {
      final raw = await _rpc('next_practice_node', {'p_step_id': stepId});
      if (raw is Map) {
        final id = raw['node_id'];
        return Success(id is String && id.isNotEmpty ? id : null);
      }
    } catch (_) {
      // sem rede ou servidor sem a função: rodízio local abaixo
    }
    final uid = _uid;
    if (uid == null || nodeIds.isEmpty) {
      return Success(nodeIds.isEmpty ? null : nodeIds.first);
    }
    final key = _cache.userKey(uid, 'practice.rr.$stepId');
    final last = _cache.read(key);
    final next = (last is int ? last + 1 : 0) % nodeIds.length;
    await _cache.write(key, next);
    return Success(nodeIds[next]);
  }

  @override
  Future<Result<ContinueLearning?>> continueLearning() => _userRead(
    'learning.continue.$_locale',
    'learning.continue.',
    () => _rpc('get_continue_learning', {}),
    (raw) => raw is Map
        ? continueLearningFromJson(Map<String, dynamic>.from(raw))
        : null,
  );

  String get _availabilityKey => 'learning.availability.$_category';

  @override
  String? availabilityScope() => '${_uid ?? '-'}|$_category';

  @override
  LearningAvailability? cachedAvailability() {
    final uid = _uid;
    if (uid == null) return null;
    final raw = _cache.read(_cache.userKey(uid, _availabilityKey));
    if (raw is! Map) return null;
    try {
      return availabilityFromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<LearningAvailability>> availability() => _userRead(
    _availabilityKey,
    'learning.availability.',
    // Sem p_locale: a RPC só recebe p_category.
    () => categoryRpcOf<Object?>(
      _client,
      'get_learning_availability',
      {},
      _categorySource(),
    ).withRequestTimeout(),
    (raw) {
      if (raw is! Map) throw const FormatException('esperava objeto');
      return availabilityFromJson(Map<String, dynamic>.from(raw));
    },
  );
}
