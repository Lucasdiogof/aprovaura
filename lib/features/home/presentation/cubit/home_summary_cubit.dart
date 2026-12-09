import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/entities/daily_goal.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';

/// Feeds Home's daily-goal card and the pending/favorites counts on its
/// practice shortcuts. Lives above the auth boundary like StreakCubit and
/// XpCubit, so load() is triggered explicitly once a session exists
/// (HomeShellPage) instead of eagerly here.
class HomeSummaryCubit extends Cubit<HomeSummaryState> {
  HomeSummaryCubit(
    this._dailyGoalRepository,
    this._errorReviewRepository,
    this._favoritesRepository,
    this._mockExamRepository,
  ) : super(const HomeSummaryLoading());

  final DailyGoalRepository _dailyGoalRepository;
  final ErrorReviewRepository _errorReviewRepository;
  final FavoritesRepository _favoritesRepository;
  final MockExamRepository _mockExamRepository;

  Future<void>? _inflight;
  bool _again = false;

  /// Calls that arrive while one is running share it, but a call made after
  /// the running one started (an answer was just saved) asks for one more
  /// round when it ends: it never settles for numbers fetched before.
  Future<void> load() {
    final running = _inflight;
    if (running != null) {
      _again = true;
      return running;
    }
    return _inflight = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        await _load();
      } while (_again);
    } finally {
      _inflight = null;
    }
  }

  Future<void> _load() async {
    final (
      dailyGoalResult,
      pendingResult,
      favoritesResult,
      activeMockExamResult,
    ) = await (
      _dailyGoalRepository.getTodayAnsweredCount(),
      _errorReviewRepository.listPendingTopics(),
      _favoritesRepository.listFavoriteTopics(),
      _mockExamRepository.getActiveMockExam(),
    ).wait;
    if (isClosed) return;

    final answeredToday = switch (dailyGoalResult) {
      Success(:final data) => data,
      Error() => null,
    };
    final pendingErrorsCount = switch (pendingResult) {
      Success(:final data) => data.fold(
        0,
        (sum, topic) => sum + topic.wrongCount,
      ),
      Error() => null,
    };
    final favoritesCount = switch (favoritesResult) {
      Success(:final data) => data.fold(
        0,
        (sum, topic) => sum + topic.favoriteCount,
      ),
      Error() => null,
    };

    emit(
      HomeSummaryLoaded(
        dailyGoal: answeredToday == null
            ? null
            : DailyGoal(answered: answeredToday),
        pendingErrorsCount: pendingErrorsCount,
        favoritesCount: favoritesCount,
        activeMockExam: switch (activeMockExamResult) {
          Success(:final data) => data,
          Error() => null,
        },
      ),
    );
  }

  // Called when Home regains focus after a pushed screen pops (a finished
  // practice session, a resolved error, an unfavorited question) so the
  // counts don't go stale without a full navigation round trip.
  Future<void> refresh() => load();
}
