import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/utils/id_generator.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class FlashcardSessionState {
  const FlashcardSessionState();
}

class FlashcardSessionLoading extends FlashcardSessionState {
  const FlashcardSessionLoading();
}

class FlashcardSessionError extends FlashcardSessionState {
  const FlashcardSessionError(this.failure);
  final Failure failure;
}

class FlashcardSessionFinished extends FlashcardSessionState {
  const FlashcardSessionFinished(this.reviewed);
  final int reviewed;
}

class FlashcardSessionActive extends FlashcardSessionState {
  const FlashcardSessionActive({
    required this.card,
    required this.index,
    required this.total,
    this.revealed = false,
    this.saving = false,
    this.pendingGrade,
    this.failure,
  });

  final Flashcard card;
  final int index, total;
  final bool revealed, saving;
  final FlashcardGrade? pendingGrade;
  final Failure? failure;
}

/// Isolated online flow. Holds one bounded deck; retries the same UUID after
/// an ambiguous network failure. Persistence/offline replay are not enabled.
class FlashcardSessionCubit extends Cubit<FlashcardSessionState> {
  FlashcardSessionCubit(this._repository, this.scope, {
    DateTime Function()? clock,
    String Function()? eventId,
  }) : _clock = clock ?? DateTime.now,
       _eventId = eventId ?? generateAttemptId,
       _owner = _repository.userId,
       super(const FlashcardSessionLoading()) {
    _accountSubscription = _repository.accountChanges.listen((uid) {
      if (uid != _owner) invalidate(AuthFailure());
    });
  }

  final FlashcardRepository _repository;
  final FlashcardScope scope;
  final DateTime Function() _clock;
  final String Function() _eventId;
  final String? _owner;
  late final StreamSubscription<String?> _accountSubscription;
  List<Flashcard> _deck = const [];
  int _index = 0;
  int _generation = 0;
  bool _invalidated = false;
  FlashcardReviewEvent? _pending;

  bool get _valid =>
      !isClosed && !_invalidated && _owner != null && _repository.userId == _owner;

  Future<void> load() async {
    if (!_valid) {
      invalidate(AuthFailure());
      return;
    }
    final generation = ++_generation;
    _deck = const [];
    _index = 0;
    _pending = null;
    emit(const FlashcardSessionLoading());
    final result = await _repository.session(scope);
    if (!_valid || generation != _generation) return;
    switch (result) {
      case Success(:final data):
        _deck = data;
        _showCurrent();
      case Error(:final failure):
        if (_accessFailure(failure)) {
          invalidate(failure);
        } else {
          emit(FlashcardSessionError(failure));
        }
    }
  }

  void _showCurrent() {
    if (_index >= _deck.length) {
      _deck = const [];
      emit(FlashcardSessionFinished(_index));
      return;
    }
    emit(FlashcardSessionActive(
      card: _deck[_index], index: _index, total: _deck.length,
    ));
  }

  void reveal() {
    final s = state;
    if (!_valid || s is! FlashcardSessionActive || s.saving || s.revealed) return;
    emit(FlashcardSessionActive(
      card: s.card, index: s.index, total: s.total, revealed: true,
    ));
  }

  Future<void> grade(FlashcardGrade grade) async {
    final s = state;
    if (!_valid || s is! FlashcardSessionActive || !s.revealed || s.saving) return;
    if (_pending != null && _pending!.grade != grade) return;
    final event = _pending ??= FlashcardReviewEvent(
      id: _eventId(), cardId: s.card.id, grade: grade, reviewedAt: _clock(),
    );
    final generation = _generation;
    emit(FlashcardSessionActive(
      card: s.card, index: s.index, total: s.total, revealed: true,
      saving: true, pendingGrade: grade,
    ));
    final result = await _repository.submit([event]);
    if (!_valid || generation != _generation) return;
    switch (result) {
      case Success(:final data):
        if (data.acknowledged(event.id)) {
          _pending = null;
          _index++;
          _showCurrent();
        } else {
          // Permanent rejection or malformed receipt: hide the deck and reload
          // instead of repeatedly submitting an unavailable card.
          _pending = null;
          _deck = const [];
          emit(FlashcardSessionError(ServerFailure()));
        }
      case Error(:final failure):
        if (_accessFailure(failure)) {
          invalidate(failure);
        } else {
          emit(FlashcardSessionActive(
            card: s.card, index: s.index, total: s.total, revealed: true,
            pendingGrade: grade, failure: failure,
          ));
        }
    }
  }

  static bool _accessFailure(Failure f) =>
      f is PremiumRequiredFailure || f is EmailUnverifiedFailure || f is AuthFailure;

  /// Must also be called by the shared entitlement lifecycle before routing
  /// this feature in production, including expiration while a page is open.
  void invalidate(Failure failure) {
    _invalidated = true;
    _generation++;
    _pending = null;
    _deck = const [];
    if (!isClosed) emit(FlashcardSessionError(failure));
  }

  @override
  Future<void> close() async {
    _invalidated = true;
    _generation++;
    _pending = null;
    _deck = const [];
    await _accountSubscription.cancel();
    await super.close();
  }
}
