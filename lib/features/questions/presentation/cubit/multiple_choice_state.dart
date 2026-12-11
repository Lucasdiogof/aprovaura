import 'package:equatable/equatable.dart';
import 'package:aura/features/questions/domain/entities/question.dart';

sealed class MultipleChoiceState extends Equatable {
  const MultipleChoiceState();

  @override
  List<Object?> get props => [];
}

class MultipleChoiceLoading extends MultipleChoiceState {
  const MultipleChoiceLoading();
}

class MultipleChoiceError extends MultipleChoiceState {
  const MultipleChoiceError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class MultipleChoiceEmpty extends MultipleChoiceState {
  const MultipleChoiceEmpty();
}

class MultipleChoicePlaying extends MultipleChoiceState {
  const MultipleChoicePlaying({
    required this.questions,
    required this.currentIndex,
    required this.correctCount,
    this.answers = const {},
    this.favoriteQuestionIds = const {},
    this.isPersisting = false,
    this.unsavedAnswerCount = 0,
    this.queuedAnswerCount = 0,
    this.totalCount,
    this.isLoadingMore = false,
  });

  final List<Question> questions;
  // Questions in the whole deck when only a first block was downloaded (the
  // rest arrives while the person answers); null = [questions] is the deck.
  final int? totalCount;
  // The next block is still on its way and the person asked for it.
  final bool isLoadingMore;
  int get total => totalCount ?? questions.length;
  final int currentIndex;
  final int correctCount;
  // Question index -> selected option index, so navigating back to an
  // earlier question still shows what was picked there.
  final Map<int, int> answers;
  final Set<String> favoriteQuestionIds;
  // True while the current answer's registerQuestionAnswered() call is in
  // flight. next() refuses to advance (and the UI disables its button)
  // until this clears, so the answer is guaranteed persisted before the
  // question changes or the deck finishes -- see selectOption()'s comment
  // for why that matters for quick practice's "Mais questões".
  final bool isPersisting;
  // Answers in this session the server did not confirm (no connection).
  // They are not queued: no offline write path exists, so they count for
  // nothing in progress and the screen says so instead of faking a sync.
  final int unsavedAnswerCount;
  // Answers kept on the device while offline; they are sent when the
  // connection returns (see PendingSyncQueue).
  final int queuedAnswerCount;

  Question get currentQuestion => questions[currentIndex];
  int? get selectedIndex => answers[currentIndex];
  bool get hasAnswered => selectedIndex != null;
  bool get isFirstQuestion => currentIndex == 0;
  bool get isLastQuestion => currentIndex == total - 1;
  bool get isCurrentFavorited =>
      favoriteQuestionIds.contains(currentQuestion.id);

  MultipleChoicePlaying copyWith({
    List<Question>? questions,
    int? totalCount,
    bool? isLoadingMore,
    int? currentIndex,
    int? correctCount,
    Map<int, int>? answers,
    Set<String>? favoriteQuestionIds,
    bool? isPersisting,
    int? unsavedAnswerCount,
    int? queuedAnswerCount,
  }) => MultipleChoicePlaying(
    questions: questions ?? this.questions,
    totalCount: totalCount ?? this.totalCount,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    currentIndex: currentIndex ?? this.currentIndex,
    correctCount: correctCount ?? this.correctCount,
    answers: answers ?? this.answers,
    favoriteQuestionIds: favoriteQuestionIds ?? this.favoriteQuestionIds,
    isPersisting: isPersisting ?? this.isPersisting,
    unsavedAnswerCount: unsavedAnswerCount ?? this.unsavedAnswerCount,
    queuedAnswerCount: queuedAnswerCount ?? this.queuedAnswerCount,
  );

  @override
  List<Object?> get props => [
    questions,
    totalCount,
    isLoadingMore,
    currentIndex,
    correctCount,
    answers,
    favoriteQuestionIds,
    isPersisting,
    unsavedAnswerCount,
    queuedAnswerCount,
  ];
}

class MultipleChoiceFinished extends MultipleChoiceState {
  const MultipleChoiceFinished({
    required this.correctCount,
    required this.totalCount,
    required this.attemptId,
  });

  final int correctCount;
  final int totalCount;
  // Identifies this attempt for award_quiz_xp()'s idempotency check: the
  // same id for two calls (a rebuild, a retried request) is a no-op on
  // the server, so XP is never double-awarded for one attempt.
  final String attemptId;

  @override
  List<Object?> get props => [correctCount, totalCount, attemptId];
}
