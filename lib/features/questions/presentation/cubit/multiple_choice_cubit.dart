import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/utils/id_generator.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_state.dart';

class MultipleChoiceCubit extends Cubit<MultipleChoiceState> {
  MultipleChoiceCubit(
    this._repository,
    this._progressRepository,
    this._favoritesRepository, {
    required this.catalogNodeId,
    this.difficulty,
    this.trackProgress = true,
    this.attemptIdGenerator = generateAttemptId,
    ConnectionMonitor? monitor,
    this.now = DateTime.now,
  }) : // a private field cannot be a named parameter
       // ignore: prefer_initializing_formals
       _monitor = monitor,
       super(const MultipleChoiceLoading()) {
    _monitor?.addListener(_onConnectionChanged);
    load();
  }

  final ConnectionMonitor? _monitor;
  // Overridable so tests can move the clock past the retry pause.
  final DateTime Function() now;
  final QuestionRepository _repository;
  final ProgressRepository _progressRepository;
  final FavoritesRepository _favoritesRepository;
  final String catalogNodeId;
  final QuestionDifficulty? difficulty;
  // False for content (like Atualidades dossiers) that isn't part of the
  // catalog_nodes/questions tree that progress/favorites are tracked
  // against.
  final bool trackProgress;
  // Overridable only so tests can assert on a deterministic
  // MultipleChoiceFinished.attemptId instead of a random UUID. Not
  // private: a named initializing formal for a private field can't be
  // passed by name from another library, which is exactly what tests
  // need to do.
  final String Function() attemptIdGenerator;
  // Set fresh on every load() (including a retry), so award_quiz_xp()
  // treats each attempt as its own idempotency key.
  String _attemptId = '';

  /// Questions per block and how many must remain before the next block is
  /// requested (so it is already here when the person gets to it).
  static const pageSize = 20;
  static const prefetchAhead = 5;

  /// After a failed background block, wait this long before trying again on
  /// their own (tapping "next" at the end of the loaded questions still asks).
  static const prefetchRetryPause = Duration(seconds: 6);

  QuestionCursor? _next;
  DateTime? _lastPrefetchFailure;

  // Back online: the block that could not be prefetched is asked again.
  void _onConnectionChanged() {
    if (isClosed || !(_monitor?.isOnline ?? true)) return;
    _lastPrefetchFailure = null;
    _maybePrefetch();
  }

  @override
  Future<void> close() {
    _monitor?.removeListener(_onConnectionChanged);
    _epoch++; // blocks still in flight are dropped when they arrive
    return super.close();
  }

  Future<void>? _inflight;
  int _epoch = 0;

  /// Answers whose save is still in flight. [MultipleChoicePlaying.isPersisting]
  /// is true while this is above zero, so a slow save of question 1 can't
  /// clear the flag of question 2.
  int _pendingSaves = 0;

  Future<void> load() async {
    _attemptId = attemptIdGenerator();
    emit(const MultipleChoiceLoading());
    _next = null;
    _epoch++;
    final paged = await _repository.getQuestionPage(
      catalogNodeId,
      difficulty: difficulty,
      limit: pageSize,
    );
    if (isClosed) return;
    switch (paged) {
      case Success<QuestionPage>(:final data):
        if (data.questions.isEmpty) {
          emit(const MultipleChoiceEmpty());
          return;
        }
        final questions = data.questions.map(_withShuffledOptions).toList();
        final favoriteIds = trackProgress
            ? await _loadFavoriteIds(questions)
            : const <String>{};
        if (isClosed) return;
        _next = data.next;
        emit(
          MultipleChoicePlaying(
            questions: questions,
            currentIndex: 0,
            correctCount: 0,
            favoriteQuestionIds: favoriteIds,
            totalCount: data.hasMore
                ? _totalWhileMore(data.totalCount, questions.length)
                : null,
          ),
        );
        _maybePrefetch();
        return;
      case Error<QuestionPage>(:final failure):
        emit(MultipleChoiceError(failure.message));
        return;
      case null:
        break; // server without paging: whole deck below
    }
    final result = await _repository.getQuestions(
      catalogNodeId,
      difficulty: difficulty,
    );
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        if (data.isEmpty) {
          emit(const MultipleChoiceEmpty());
          return;
        }
        final questions = data.map(_withShuffledOptions).toList();
        final favoriteIds = trackProgress
            ? await _loadFavoriteIds(questions)
            : const <String>{};
        if (isClosed) return;
        emit(
          MultipleChoicePlaying(
            questions: questions,
            currentIndex: 0,
            correctCount: 0,
            favoriteQuestionIds: favoriteIds,
          ),
        );
      case Error(:final failure):
        emit(MultipleChoiceError(failure.message));
    }
  }

  Future<Set<String>> _loadFavoriteIds(List<Question> questions) async {
    final result = await _favoritesRepository.getFavoriteQuestionIds(
      questions.map((q) => q.id).toList(growable: false),
    );
    return switch (result) {
      Success(:final data) => data,
      Error() => const {},
    };
  }

  // Most of the question bank has correct_index hardcoded to the same
  // position in the database, so the on-screen order is re-randomized here
  // on every load instead of trusting the stored order -- except for the
  // questions whose options depend on it.
  Question _withShuffledOptions(Question question) {
    if (question.preserveOptionOrder) return question;
    final order = List<int>.generate(question.options.length, (i) => i)
      ..shuffle();
    return Question(
      id: question.id,
      prompt: question.prompt,
      options: [for (final i in order) question.options[i]],
      correctIndex: order.indexOf(question.correctIndex),
      explanation: question.explanation,
      difficulty: question.difficulty,
      subject: question.subject,
    );
  }

  // Emits the answer immediately (so tapping an option always feels
  // instant), then awaits the persist call before clearing isPersisting.
  // next() moves on at once to a question that is already loaded (the save
  // finishes in the background), but refuses to FINISH the deck or fetch
  // another block while a save is in flight, so the end of the session --
  // and whatever reloads after it (quick practice's "Mais questões") --
  // is still strictly after every answer is confirmed saved.
  Future<void> selectOption(int index) async {
    final current = state;
    if (current is! MultipleChoicePlaying || current.hasAnswered) return;

    final isCorrect = index == current.currentQuestion.correctIndex;
    final questionId = current.currentQuestion.id;
    emit(
      current.copyWith(
        answers: {...current.answers, current.currentIndex: index},
        correctCount: isCorrect ? current.correctCount + 1 : null,
        isPersisting: trackProgress,
      ),
    );
    if (!trackProgress) return;

    _pendingSaves++;
    final saved = await _progressRepository.registerQuestionAnswered(
      questionId: questionId,
      isCorrect: isCorrect,
    );
    _pendingSaves--;
    if (isClosed) return;
    final settled = state;
    if (settled is MultipleChoicePlaying) {
      emit(
        settled.copyWith(
          isPersisting: _pendingSaves > 0,
          queuedAnswerCount:
              saved is Error && saved.failure is QueuedOfflineFailure
              ? settled.queuedAnswerCount + 1
              : null,
          unsavedAnswerCount:
              saved is Error && saved.failure is! QueuedOfflineFailure
              ? settled.unsavedAnswerCount + 1
              : null,
        ),
      );
    }
  }

  void next() {
    final current = state;
    if (current is! MultipleChoicePlaying || !current.hasAnswered) return;
    final hasLoadedNext = current.currentIndex + 1 < current.questions.length;
    if (current.isPersisting && (current.isLastQuestion || !hasLoadedNext)) {
      return;
    }

    if (current.isLastQuestion) {
      emit(
        MultipleChoiceFinished(
          correctCount: current.correctCount,
          totalCount: current.total,
          attemptId: _attemptId,
        ),
      );
      return;
    }
    if (current.currentIndex + 1 >= current.questions.length) {
      // Next block not here yet: wait for it (rare, only on a slow network).
      if (current.isLoadingMore) return;
      emit(current.copyWith(isLoadingMore: true));
      _advanceWhenLoaded();
      return;
    }
    emit(current.copyWith(currentIndex: current.currentIndex + 1));
    _maybePrefetch();
  }

  Future<void> _advanceWhenLoaded() async {
    await _fetchNext();
    if (isClosed) return;
    final s = state;
    if (s is! MultipleChoicePlaying) return;
    if (s.currentIndex + 1 < s.questions.length) {
      emit(s.copyWith(currentIndex: s.currentIndex + 1, isLoadingMore: false));
      _maybePrefetch();
    } else if (_next == null && s.isLastQuestion) {
      // The next block came back empty (questions left the deck meanwhile):
      // the session ends here, counting only what was presented.
      emit(
        MultipleChoiceFinished(
          correctCount: s.correctCount,
          totalCount: s.total,
          attemptId: _attemptId,
        ),
      );
    } else {
      // Fetch failed: leave the button usable so a tap retries.
      emit(s.copyWith(isLoadingMore: false));
    }
  }

  void _maybePrefetch() {
    final s = state;
    if (_next == null || s is! MultipleChoicePlaying) return;
    // Background work never competes with a person who is offline, and a
    // failed block is not hammered on every tap.
    if (!(_monitor?.isOnline ?? true)) return;
    final failed = _lastPrefetchFailure;
    if (failed != null && now().difference(failed) < prefetchRetryPause) return;
    if (s.questions.length - s.currentIndex <= prefetchAhead) {
      _fetchNext();
    }
  }

  // One block in flight at a time; callers share it.
  Future<void> _fetchNext() => _inflight ??= _loadNext().whenComplete(() {
    _inflight = null;
  });

  Future<void> _loadNext() async {
    final cursor = _next;
    if (cursor == null) return;
    final epoch = _epoch;
    final result = await _repository.getQuestionPage(
      catalogNodeId,
      difficulty: difficulty,
      after: cursor,
      limit: pageSize,
    );
    if (isClosed || epoch != _epoch) return;
    if (result is! Success<QuestionPage>) {
      _lastPrefetchFailure = now(); // keeps _next: retried later
      return;
    }
    _lastPrefetchFailure = null;
    final page = result.data;
    _next = page.next;
    // A question that moved (reordered) or was repeated is never shown twice.
    final known = {
      for (final q
          in (state is MultipleChoicePlaying
              ? (state as MultipleChoicePlaying).questions
              : const <Question>[]))
        q.id,
    };
    final more = [
      for (final q in page.questions)
        if (!known.contains(q.id)) _withShuffledOptions(q),
    ];
    final favoriteIds = trackProgress && more.isNotEmpty
        ? await _loadFavoriteIds(more)
        : const <String>{};
    if (isClosed || epoch != _epoch) return;
    final s = state;
    if (s is! MultipleChoicePlaying) return;
    final all = [...s.questions, ...more];
    emit(
      s.copyWith(
        questions: all,
        favoriteQuestionIds: {...s.favoriteQuestionIds, ...favoriteIds},
        // The end of the deck is where the server stopped, whatever the
        // count said (a question may have left the deck meanwhile).
        totalCount: page.hasMore
            ? _totalWhileMore(page.totalCount, all.length)
            : all.length,
      ),
    );
  }

  // While the server says more is coming, the deck never claims to end at (or
  // before) the last loaded question, whatever its count was when it was read
  // (a question added meanwhile must not end the session early).
  int _totalWhileMore(int serverTotal, int loaded) =>
      serverTotal > loaded ? serverTotal : loaded + 1;

  void previous() {
    final current = state;
    if (current is! MultipleChoicePlaying || current.isFirstQuestion) return;
    emit(current.copyWith(currentIndex: current.currentIndex - 1));
  }

  void toggleFavorite() {
    if (!trackProgress) return;
    final current = state;
    if (current is! MultipleChoicePlaying) return;

    final questionId = current.currentQuestion.id;
    final isFavorited = current.favoriteQuestionIds.contains(questionId);
    final updatedIds = {...current.favoriteQuestionIds};
    if (isFavorited) {
      updatedIds.remove(questionId);
    } else {
      updatedIds.add(questionId);
    }
    emit(current.copyWith(favoriteQuestionIds: updatedIds));

    if (isFavorited) {
      _favoritesRepository.removeFavorite(questionId);
    } else {
      _favoritesRepository.addFavorite(questionId);
    }
  }
}
