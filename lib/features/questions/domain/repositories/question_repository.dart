import 'package:aura/core/error/result.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';

/// Position after the last question received: the next block starts after it.
class QuestionCursor {
  const QuestionCursor(this.orderIndex, this.id);

  final int orderIndex;
  final String id;
}

/// One block of a topic's questions plus what the whole topic holds.
class QuestionPage {
  const QuestionPage({
    required this.questions,
    required this.totalCount,
    this.next,
  });

  final List<Question> questions;

  /// Questions in the whole topic (from the server's counters), so the screen
  /// can say "Question 1 of 555" without downloading them all.
  final int totalCount;

  /// Where the following block starts; null when this was the last one.
  final QuestionCursor? next;

  bool get hasMore => next != null;
}

abstract class QuestionRepository {
  Future<Result<List<Question>>> getQuestions(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
  });

  /// A block of up to [limit] questions after [after] (the first block when
  /// null), in the same order as [getQuestions]. Returns null when the server
  /// has no paging yet, so callers load the whole deck with [getQuestions].
  Future<Result<QuestionPage>?> getQuestionPage(
    String catalogNodeId, {
    QuestionDifficulty? difficulty,
    QuestionCursor? after,
    int limit = 20,
  }) async => null;
}
