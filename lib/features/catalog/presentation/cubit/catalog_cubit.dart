import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/catalog/domain/entities/catalog_node.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/catalog/presentation/cubit/catalog_state.dart';
import 'package:aura/features/progress/domain/entities/topic_progress.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(
    this._repository,
    this._progressRepository, {
    required this.subject,
    this.parentId,
    this.difficulty,
    this._monitor,
  }) : super(const CatalogLoading()) {
    _monitor?.addListener(_onConnectionChanged);
    load();
  }

  final ConnectionMonitor? _monitor;

  // Back online while showing saved data or an error: ask the server again
  // without the person having to tap retry.
  void _onConnectionChanged() {
    if (isClosed || !(_monitor?.isOnline ?? false)) return;
    final current = state;
    final needsRefresh =
        current is CatalogError ||
        (current is CatalogLoaded && current.offlineMessage != null);
    if (needsRefresh) refresh();
  }

  @override
  Future<void> close() {
    _monitor?.removeListener(_onConnectionChanged);
    return super.close();
  }

  final CatalogRepository _repository;
  final ProgressRepository _progressRepository;
  final String subject;
  final String? parentId;
  QuestionDifficulty? difficulty;

  // Bumped on every load/refresh/filter change. A response that comes back
  // after a newer request started (slow network, quick filter taps) is
  // dropped, so it can never overwrite the list of the filter now selected.
  int _requestId = 0;

  Future<void> setDifficulty(QuestionDifficulty? value) async {
    if (difficulty == value) return;
    difficulty = value;
    await load();
  }

  // Shows the last saved copy right away (if any) and asks the server in the
  // background; with nothing saved, shows the loading state instead.
  Future<void> load() => _fetch(showLoading: true);

  // Reloads in place, without the CatalogLoading flash — used when returning
  // to this screen from a finished activity, so the progress bars update
  // without the list disappearing for a moment.
  //
  // A list that loaded fine online keeps its nodes (the structure does not
  // change while someone studies); only the progress is asked again.
  Future<void> refresh() {
    final current = state;
    if (current is CatalogLoaded &&
        current.offlineMessage == null &&
        current.nodes.isNotEmpty) {
      return _refreshProgress(current);
    }
    return _fetch(showLoading: false);
  }

  Future<void> _refreshProgress(CatalogLoaded current) async {
    final requestId = ++_requestId;
    final result = await _progressRepository.getBatchProgress(
      current.nodes.map((node) => node.id).toList(growable: false),
      difficulty: difficulty,
    );
    if (isClosed || requestId != _requestId) return;
    if (result case Success(:final data)) {
      emit(CatalogLoaded(current.nodes, data));
    }
  }

  Future<void> _fetch({required bool showLoading}) async {
    final requestId = ++_requestId;
    final requested = difficulty;
    bool stale() => isClosed || requestId != _requestId;

    List<CatalogNode>? shown;
    Map<String, TopicProgress> shownProgress = const {};
    if (showLoading) {
      shown = await _repository.cachedChildren(
        subject: subject,
        parentId: parentId,
        difficulty: requested,
      );
      if (stale()) return;
      if (shown != null) {
        shownProgress =
            await _progressRepository.cachedBatchProgress(
              shown.map((node) => node.id).toList(growable: false),
              difficulty: requested,
            ) ??
            const {};
        if (stale()) return;
        emit(CatalogLoaded(shown, shownProgress));
      } else {
        emit(const CatalogLoading());
      }
    } else if (state case CatalogLoaded(
      :final nodes,
      :final progressByNodeId,
    )) {
      shown = nodes;
      shownProgress = progressByNodeId;
    }

    // One request for the list and its progress; null = older server, use
    // the two-step path below.
    final overview = await _repository.getOverview(
      subject: subject,
      parentId: parentId,
      difficulty: requested,
    );
    if (stale()) return;
    final fast = overview;
    if (fast is Success<CatalogOverview>) {
      final ids = fast.data.nodes.map((n) => n.id).toList(growable: false);
      await _progressRepository.storeBatchProgress(
        ids,
        fast.data.progress,
        difficulty: requested,
      );
      if (stale()) return;
      emit(CatalogLoaded(fast.data.nodes, fast.data.progress));
      return;
    }
    final Result<List<CatalogNode>> result = switch (fast) {
      Error(:final failure) => Error(failure),
      _ => await _repository.getChildren(
        subject: subject,
        parentId: parentId,
        difficulty: requested,
      ),
    };
    if (stale()) return;
    switch (result) {
      case Success(:final data):
        final progressResult = await _progressRepository.getBatchProgress(
          data.map((node) => node.id).toList(growable: false),
          difficulty: requested,
        );
        if (stale()) return;
        final progress = switch (progressResult) {
          Success(data: final progressMap) => progressMap,
          Error() =>
            data.any((node) => shownProgress.containsKey(node.id))
                ? shownProgress
                : const <String, TopicProgress>{},
        };
        emit(CatalogLoaded(data, progress));
      case Error(:final failure):
        if (shown != null) {
          // Keep the last good data instead of wiping it; just say why it
          // may be out of date.
          emit(
            CatalogLoaded(
              shown,
              shownProgress,
              offlineMessage: failure.message,
            ),
          );
        } else {
          emit(
            CatalogError(
              failure.message,
              isConnection: isConnectionFailure(failure),
            ),
          );
        }
    }
  }
}
