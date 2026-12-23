import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/progress/domain/entities/profile_stats.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/progress/presentation/cubit/profile_stats_state.dart';

/// Feeds the lifetime "N questões, X% de acerto" line on Profile. Scoped
/// to ProfilePage (created once since Profile is one of the always-alive
/// IndexedStack tabs in HomeShellPage), not an app-level singleton like
/// StreakCubit/XpCubit -- Profile only ever renders once there's a
/// session, so there's no auth-boundary reason to delay loading.
class ProfileStatsCubit extends Cubit<ProfileStatsState> {
  // Profile is now a route pushed from Home (not a permanent IndexedStack
  // tab), so a fresh cubit -- and a fresh loading flash -- is created every
  // time someone opens it. Keeping the last numbers here, across instances,
  // means a reopen shows them immediately and refreshes quietly behind
  // them, instead of blanking the row out first. Cleared on sign-out.
  static ProfileStats? _cached;

  ProfileStatsCubit(this._repository)
    : super(
        _cached == null
            ? const ProfileStatsLoading()
            : ProfileStatsLoaded(_cached!),
      ) {
    if (_cached == null) {
      load();
    } else {
      refresh();
    }
  }

  final ProgressRepository _repository;

  static void clearCache() => _cached = null;

  Future<void> load() async {
    emit(const ProfileStatsLoading());
    final result = await _repository.getProfileStats();
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        _cached = data;
        emit(ProfileStatsLoaded(data));
      case Error():
        emit(const ProfileStatsError());
    }
  }

  /// Re-reads the numbers without going back to the loading state, so the
  /// row doesn't flicker; a failed refresh keeps what is on screen.
  Future<void> refresh() async {
    final result = await _repository.getProfileStats();
    if (isClosed) return;
    if (result case Success(:final data)) {
      _cached = data;
      emit(ProfileStatsLoaded(data));
    }
  }
}
