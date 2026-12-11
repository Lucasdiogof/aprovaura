import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/content_category/data/category_rpc.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';

class QuestionRepositoryImpl implements QuestionRepository {
  QuestionRepositoryImpl(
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

  // Question text is public content (the same for every account), cached
  // per language, topic and difficulty. Answers/progress are never cached
  // here.
  /// Decks kept for offline use; the least recently opened go first.
  static const maxCachedDecks = 40;

  String _cacheKey(
    String nodeId,
    QuestionDifficulty? difficulty,
  ) => _cache.publicKey(
    'questions.${_localeCubit.state.databaseLocale}.$nodeId.'
    '${difficulty?.dbValue ?? 'all'}.${_categorySource()?.dbValue ?? 'all'}',
  );

  List<Question>? _readCached(String nodeId, QuestionDifficulty? difficulty) {
    final raw = _cache.read(_cacheKey(nodeId, difficulty));
    if (raw is! List || raw.isEmpty) return null;
    try {
      return raw
          .map((row) => _fromJson(Map<String, dynamic>.from(row as Map)))
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<List<Question>>> getQuestions(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
  }) async {
    try {
      final rows = await categoryRpc(_client, 'get_catalog_questions', {
        'p_catalog_node_id': catalogNodeId,
        'p_difficulty': difficulty?.dbValue,
        'p_locale': _localeCubit.state.databaseLocale,
      }, _categorySource()).withRequestTimeout(const Duration(seconds: 8));
      final questions = rows
          .cast<Map<String, dynamic>>()
          .map(_fromJson)
          .toList(growable: false);
      if (rows.isNotEmpty) {
        await _cache.writeBounded(
          _cacheKey(catalogNodeId, difficulty),
          rows,
          prefix: _cache.publicKey('questions.'),
          max: maxCachedDecks,
        );
      }
      return Success(questions);
    } catch (error) {
      final failure = failureFromError(error);
      // Offline or too slow: the last questions fetched for this topic are
      // still valid content, so use them instead of an error.
      if (isConnectionFailure(failure)) {
        final cached = _readCached(catalogNodeId, difficulty);
        if (cached != null) return Success(cached);
      }
      return Error(failure);
    }
  }

  bool _pagingSupported = true;

  /// Blocks kept for offline use (one entry per block opened). A block is
  /// ~12 KB, so this holds a few thousand questions in total, and the least
  /// recently written blocks go first.
  static const maxCachedPages = 150;
  static const maxCachedPageChars = 2500000;

  String _pageKey(
    String nodeId,
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
  ) => _cache.publicKey(
    'qpages.${_localeCubit.state.databaseLocale}.$nodeId.'
    '${difficulty?.dbValue ?? 'all'}.${_categorySource()?.dbValue ?? 'all'}.'
    '${after == null ? 'first' : '${after.orderIndex}-${after.id}'}',
  );

  QuestionPage? _readPage(String key, int limit) {
    final raw = _cache.read(key);
    if (raw is! Map) return null;
    try {
      final rows = [
        for (final r in raw['rows'] as List)
          Map<String, dynamic>.from(r as Map),
      ];
      return _toPage(rows, (raw['total'] as num).toInt(), limit);
    } catch (_) {
      return null;
    }
  }

  QuestionPage _toPage(List<Map<String, dynamic>> rows, int total, int limit) {
    final last = rows.isEmpty ? null : rows.last;
    return QuestionPage(
      questions: rows.map(_fromJson).toList(growable: false),
      totalCount: total,
      next: rows.length < limit || last == null
          ? null
          : QuestionCursor(
              (last['order_index'] as num).toInt(),
              last['id'] as String,
            ),
    );
  }

  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async {
    if (!_pagingSupported) return null;
    final key = _pageKey(catalogNodeId, difficulty, after);
    try {
      final params = {
        'p_catalog_node_id': catalogNodeId,
        'p_difficulty': difficulty?.dbValue,
        'p_locale': _localeCubit.state.databaseLocale,
        'p_category': _categorySource()?.dbValue,
        'p_after_order': after?.orderIndex,
        'p_after_id': after?.id,
        'p_limit': limit,
      };
      final rows =
          (await _client
                  .rpc<List<dynamic>>(
                    'get_catalog_questions_page',
                    params: params,
                  )
                  .withRequestTimeout(const Duration(seconds: 8)))
              .cast<Map<String, dynamic>>();
      final total = rows.isEmpty
          ? 0
          : (rows.first['total_count'] as num).toInt();
      // Network first: the saved block is only a fallback, so it is never
      // served while the server answers (no stale content when online).
      if (rows.isNotEmpty) {
        await _cache.writeBounded(
          key,
          {'rows': rows, 'total': total},
          prefix: _cache.publicKey('qpages.'),
          max: maxCachedPages,
          maxChars: maxCachedPageChars,
        );
      }
      return Success(_toPage(rows, total, limit));
    } on PostgrestException catch (e) {
      // PGRST202 / 42883: not deployed yet -> whole-deck path.
      if (e.code == 'PGRST202' || e.code == '42883') {
        _pagingSupported = false;
        return null;
      }
      return _pageFailure(e, catalogNodeId, difficulty, after, limit, key);
    } catch (error) {
      return _pageFailure(error, catalogNodeId, difficulty, after, limit, key);
    }
  }

  Result<QuestionPage> _pageFailure(
    Object error,
    String nodeId,
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit,
    String key,
  ) {
    final failure = failureFromError(error);
    if (isConnectionFailure(failure)) {
      // Offline: the block read before, else (first block only) a full deck
      // saved by the older whole-deck path.
      final page = _readPage(key, limit);
      if (page != null) return Success(page);
      if (after == null) {
        final cached = _readCached(nodeId, difficulty);
        if (cached != null) {
          return Success(
            QuestionPage(questions: cached, totalCount: cached.length),
          );
        }
      }
    }
    return Error(failure);
  }

  Question _fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    options: (json['options'] as List<dynamic>).cast<String>(),
    correctIndex: json['correct_index'] as int,
    explanation: json['explanation'] as String?,
    difficulty: QuestionDifficulty.fromDb(json['difficulty'] as String?),
  );
}
