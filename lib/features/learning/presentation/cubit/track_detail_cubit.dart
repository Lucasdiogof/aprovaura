import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';

sealed class TrackDetailState extends Equatable {
  const TrackDetailState();

  @override
  List<Object?> get props => [];
}

class TrackDetailLoading extends TrackDetailState {
  const TrackDetailLoading();
}

class TrackDetailLoaded extends TrackDetailState {
  const TrackDetailLoaded(
    this.detail, {
    this.offlineReason,
    this.busy = false,
    this.actionError,
    this.ruleError,
  });

  final LearningTrackDetail detail;

  /// Cópia que não pôde ser atualizada (sem conexão ou erro do servidor).
  final LearningErrorKind? offlineReason;

  /// Uma ação de escrita (iniciar / registrar etapa) está em andamento.
  final bool busy;

  /// Falha da última ação de escrita.
  final LearningErrorKind? actionError;

  /// O servidor recusou a última ação por regra (etapa bloqueada, prática
  /// abaixo da meta...): a tela explica, sem tratar como erro genérico.
  final LearningRuleFailure? ruleError;

  @override
  List<Object?> get props => [
    detail,
    offlineReason,
    busy,
    actionError,
    ruleError,
  ];
}

class TrackDetailError extends TrackDetailState {
  const TrackDetailError(this.kind);

  final LearningErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

class TrackDetailCubit extends Cubit<TrackDetailState> {
  TrackDetailCubit(this._repository, {required this.slug})
    : super(const TrackDetailLoading()) {
    load();
  }

  final LearningRepository _repository;
  final String slug;

  Future<void> load() async {
    emit(const TrackDetailLoading());
    await _reload();
  }

  Future<void> refresh() => _reload();

  /// Busca o detalhe; em falha mantém o que já está na tela.
  Future<void> _reload({LearningErrorKind? actionError}) async {
    final result = await _repository.getTrack(slug);
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        emit(TrackDetailLoaded(data, actionError: actionError));
      case Error(:final failure):
        final kind = LearningErrorKind.from(failure);
        emit(switch (state) {
          TrackDetailLoaded(:final detail) => TrackDetailLoaded(
            detail,
            offlineReason: kind,
            actionError: actionError,
          ),
          _ => TrackDetailError(kind),
        });
    }
  }

  Future<void> start() async {
    final s = state;
    if (s is! TrackDetailLoaded || s.busy) return;
    emit(TrackDetailLoaded(s.detail, busy: true));
    final result = await _repository.startTrack(s.detail.summary.id);
    if (isClosed) return;
    switch (result) {
      case Success():
        await _reload();
      case Error(:final failure):
        emit(
          TrackDetailLoaded(
            s.detail,
            actionError: LearningErrorKind.from(failure),
          ),
        );
    }
  }

  /// [event]: 'theory_done' | 'practice_done'. O servidor confere; se
  /// recusar (ex.: prática incompleta) a etapa continua como estava.
  Future<void> recordProgress(String stepId, String event) async {
    final s = state;
    if (s is! TrackDetailLoaded || s.busy) return;
    emit(TrackDetailLoaded(s.detail, busy: true));
    final result = await _repository.recordStepProgress(stepId, event: event);
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        final d = s.detail;
        // Mostra a etapa nova já; a recarga traz liberações e totais.
        emit(
          TrackDetailLoaded(
            LearningTrackDetail(
              summary: d.summary,
              objectives: d.objectives,
              requestedLocaleServed: d.requestedLocaleServed,
              steps: [for (final x in d.steps) x.id == data.id ? data : x],
            ),
          ),
        );
        await _reload();
      case Error(:final LearningRuleFailure failure):
        emit(TrackDetailLoaded(s.detail, ruleError: failure));
      case Error(:final failure):
        emit(
          TrackDetailLoaded(
            s.detail,
            actionError: LearningErrorKind.from(failure),
          ),
        );
    }
  }
}
