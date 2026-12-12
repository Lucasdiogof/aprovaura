import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';

sealed class TheoryListState extends Equatable {
  const TheoryListState();

  @override
  List<Object?> get props => [];
}

class TheoryListLoading extends TheoryListState {
  const TheoryListLoading();
}

class TheoryListLoaded extends TheoryListState {
  const TheoryListLoaded(this.sheets, {this.offlineReason});

  final List<TheorySheetSummary> sheets;

  /// Não nulo quando [sheets] é a última cópia salva porque o servidor
  /// não respondeu.
  final LearningErrorKind? offlineReason;

  @override
  List<Object?> get props => [sheets, offlineReason];
}

class TheoryListError extends TheoryListState {
  const TheoryListError(this.kind);

  final LearningErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// Fichas de um tópico (descendentes incluídos) ou de uma matéria.
class TheoryListCubit extends Cubit<TheoryListState> {
  TheoryListCubit(
    this._repository, {
    this.catalogNodeId,
    this.subject,
    this._monitor,
  }) : super(const TheoryListLoading()) {
    _monitor?.addListener(_onConnectionChanged);
    load();
  }

  final LearningRepository _repository;
  final String? catalogNodeId;
  final String? subject;
  final ConnectionMonitor? _monitor;
  int _requestId = 0;

  void _onConnectionChanged() {
    if (isClosed || !(_monitor?.isOnline ?? false)) return;
    final s = state;
    if (s is TheoryListError ||
        (s is TheoryListLoaded && s.offlineReason != null)) {
      refresh();
    }
  }

  @override
  Future<void> close() {
    _monitor?.removeListener(_onConnectionChanged);
    return super.close();
  }

  Future<void> load() => _fetch(showLoading: true);

  /// Recarrega sem piscar o loading (ex.: ao voltar da leitura).
  Future<void> refresh() => _fetch(showLoading: false);

  Future<void> _fetch({required bool showLoading}) async {
    final id = ++_requestId;
    bool stale() => isClosed || id != _requestId;

    List<TheorySheetSummary>? shown;
    if (showLoading) {
      shown = await _repository.cachedSheets(
        catalogNodeId: catalogNodeId,
        subject: subject,
      );
      if (stale()) return;
      emit(shown == null ? const TheoryListLoading() : TheoryListLoaded(shown));
    } else if (state case TheoryListLoaded(:final sheets)) {
      shown = sheets;
    }

    final result = await _repository.listSheets(
      catalogNodeId: catalogNodeId,
      subject: subject,
    );
    if (stale()) return;
    switch (result) {
      case Success(:final data):
        emit(TheoryListLoaded(data));
      case Error(:final failure):
        final kind = LearningErrorKind.from(failure);
        emit(
          shown != null
              ? TheoryListLoaded(shown, offlineReason: kind)
              : TheoryListError(kind),
        );
    }
  }
}
