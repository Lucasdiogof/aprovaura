import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_error_kind.dart';

sealed class ContinueLearningState extends Equatable {
  const ContinueLearningState();

  @override
  List<Object?> get props => [];
}

class ContinueLearningLoading extends ContinueLearningState {
  const ContinueLearningLoading();
}

/// [data] null ⇒ nada iniciado: a Home não mostra o cartão.
class ContinueLearningLoaded extends ContinueLearningState {
  const ContinueLearningLoaded(this.data);

  final ContinueLearning? data;

  @override
  List<Object?> get props => [
    data?.trackSlug,
    data?.stepTitle,
    data?.completedSteps,
    data?.stepCount,
    data?.sheetSlug,
    data?.completed,
    data?.pendingNewSteps,
  ];
}

class ContinueLearningError extends ContinueLearningState {
  const ContinueLearningError(this.kind);

  final LearningErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

class ContinueLearningCubit extends Cubit<ContinueLearningState> {
  ContinueLearningCubit(this._repository)
    : super(const ContinueLearningLoading()) {
    refresh();
  }

  final LearningRepository _repository;
  int _requestId = 0;

  /// Sem loading: a Home mantém o cartão atual enquanto revalida. Em falha,
  /// só vira erro se ainda não havia nada para mostrar.
  Future<void> refresh() async {
    final id = ++_requestId;
    final result = await _repository.continueLearning();
    if (isClosed || id != _requestId) return;
    switch (result) {
      case Success(:final data):
        emit(ContinueLearningLoaded(data));
      case Error(:final failure):
        if (state is! ContinueLearningLoaded) {
          emit(ContinueLearningError(LearningErrorKind.from(failure)));
        }
    }
  }
}
