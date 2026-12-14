import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';

/// Contagens reais de flashcards para o banner da Home.
/// Plano bloqueado, offline ou falha: [FlashcardHomeUnknown], nunca um 0 inventado.
sealed class FlashcardHomeState {
  const FlashcardHomeState();
}

class FlashcardHomeLoading extends FlashcardHomeState {
  const FlashcardHomeLoading();
}

class FlashcardHomeUnknown extends FlashcardHomeState {
  const FlashcardHomeUnknown();
}

class FlashcardHomeLoaded extends FlashcardHomeState {
  const FlashcardHomeLoaded({required this.published, required this.due});
  final int published;
  final int due;
}

class FlashcardHomeCubit extends Cubit<FlashcardHomeState> {
  FlashcardHomeCubit(this._runtime) : super(const FlashcardHomeLoading());

  final FlashcardRuntime _runtime;

  Future<void> load() async {
    final access = _runtime.access;
    // Sem acesso, o servidor recusaria: nem pergunta.
    if (access.gate != AccessGate.open || !access.state.status.allowed) {
      if (!isClosed) emit(const FlashcardHomeUnknown());
      return;
    }
    final owner = _runtime.repository.userId;
    final r = await _runtime.repository.overview();
    if (isClosed || owner != _runtime.repository.userId) return;
    emit(switch (r) {
      Success<List<FlashcardNodeOverview>>(:final data) => FlashcardHomeLoaded(
        published: data.fold(0, (a, row) => a + row.total),
        due: data.fold(0, (a, row) => a + row.due),
      ),
      _ => const FlashcardHomeUnknown(),
    });
  }
}
