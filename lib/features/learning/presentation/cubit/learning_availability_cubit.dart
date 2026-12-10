import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';

/// Onde mostrar Teoria e Trilhas. Começa e, em falha sem cópia salva, fica
/// em [LearningAvailability.none]: as seções somem em silêncio.
class LearningAvailabilityCubit extends Cubit<LearningAvailability> {
  LearningAvailabilityCubit(this._repository)
    : super(LearningAvailability.none) {
    load();
  }

  final LearningRepository _repository;

  Future<void> load() async {
    final result = await _repository.availability();
    if (isClosed) return;
    emit(switch (result) {
      Success(:final data) => data,
      Error() => LearningAvailability.none,
    });
  }
}
