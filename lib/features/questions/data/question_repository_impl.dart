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

  // Rows of the deck being paged, to save the complete deck for offline use
  // once its last block arrives (same key and format as [getQuestions]).
  String? _accKey;
  final _acc = <Map<String, dynamic>>[];

  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async {
    if (!_pagingSupported) return null;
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
      final last = rows.isEmpty ? null : rows.last;
      final next = rows.length < limit || last == null
          ? null
          : QuestionCursor(
              (last['order_index'] as num).toInt(),
              last['id'] as String,
            );
      await _remember(
        catalogNodeId,
        difficulty,
        after == null,
        rows,
        next == null,
      );
      return Success(
        QuestionPage(
          questions: rows.map(_fromJson).toList(growable: false),
          totalCount: total,
          next: next,
        ),
      );
    } on PostgrestException catch (e) {
      // PGRST202 / 42883: not deployed yet -> whole-deck path.
      if (e.code == 'PGRST202' || e.code == '42883') {
        _pagingSupported = false;
        return null;
      }
      return _pageFailure(e, catalogNodeId, difficulty, after);
    } catch (error) {
      return _pageFailure(error, catalogNodeId, difficulty, after);
    }
  }

  Result<QuestionPage> _pageFailure(
    Object error,
    String nodeId,
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
  ) {
    final failure = failureFromError(error);
    // Offline on the first block: the full deck saved earlier is still valid.
    if (after == null && isConnectionFailure(failure)) {
      final cached = _readCached(nodeId, difficulty);
      if (cached != null) {
        return Success(
          QuestionPage(questions: cached, totalCount: cached.length),
        );
      }
    }
    return Error(failure);
  }

  Future<void> _remember(
    String nodeId,
    QuestionDifficulty? difficulty,
    bool first,
    List<Map<String, dynamic>> rows,
    bool last,
  ) async {
    final key = _cacheKey(nodeId, difficulty);
    if (first || _accKey != key) {
      _accKey = key;
      _acc.clear();
    }
    _acc.addAll(rows);
    if (!last) return;
    // Complete deck: same bounded entry the whole-deck path writes.
    if (_acc.isNotEmpty) {
      await _cache.writeBounded(
        key,
        List<Map<String, dynamic>>.of(_acc),
        prefix: _cache.publicKey('questions.'),
        max: maxCachedDecks,
      );
    }
    _acc.clear();
    _accKey = null;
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
