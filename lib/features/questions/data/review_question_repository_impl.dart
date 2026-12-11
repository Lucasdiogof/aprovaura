import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/content_category/data/category_rpc.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';

// Same questions table/shape as QuestionRepositoryImpl, but sourced from
// get_wrong_questions_for_node() -- only the caller's currently-wrong
// questions for that topic, not its full bank. difficulty is accepted to
// satisfy the interface but unused: review sessions aren't filtered by it.
class ReviewQuestionRepositoryImpl implements QuestionRepository {
  // These sources are small, fixed decks: no paging.
  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async => null;

  ReviewQuestionRepositoryImpl(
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

  @override
  Future<Result<List<Question>>> getQuestions(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
  }) async {
    final locale = _localeCubit.state.databaseLocale;
    final category = _categorySource();
    final result = await _cache.rowsWithFallback(
      _cache.userKey(
        _client.auth.currentUser?.id ?? 'anon',
        'review.$locale.$catalogNodeId.${category?.dbValue ?? 'all'}',
      ),
      () => categoryRpc(_client, 'get_wrong_questions_for_node', {
        'p_catalog_node_id': catalogNodeId,
        'p_locale': locale,
      }, category),
    );
    return switch (result) {
      Success(:final data) => Success(
        data.map(_fromJson).toList(growable: false),
      ),
      Error(:final failure) => Error(failure),
    };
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
