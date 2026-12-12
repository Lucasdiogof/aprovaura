import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';

class DossierQuestionRepositoryImpl implements QuestionRepository {
  // Fixed dossier decks: no paging.
  @override
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async => null;

  DossierQuestionRepositoryImpl(this._client, this._localeCubit);

  final SupabaseClient _client;
  final LocaleCubit _localeCubit;

  @override
  Future<Result<List<Question>>> getQuestions(
    String dossierId, {
    QuestionDifficulty? difficulty,
  }) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'get_dossier_questions',
        params: {
          'p_dossier_id': dossierId,
          'p_locale': _localeCubit.state.databaseLocale,
        },
      );
      return Success(
        rows
            .cast<Map<String, dynamic>>()
            .map(_fromJson)
            .toList(growable: false),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  Question _fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    options: (json['options'] as List<dynamic>).cast<String>(),
    correctIndex: json['correct_index'] as int,
    explanation: json['explanation'] as String?,
  );
}
