import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/utils/id_generator.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class FlashcardSessionState {
  const FlashcardSessionState();
}

class FlashcardSessionLoading extends FlashcardSessionState {
  const FlashcardSessionLoading();
}

class FlashcardSessionError extends FlashcardSessionState {
  const FlashcardSessionError(this.failure, {this.retryable = true});
  final Failure failure;
  final bool retryable;
}

class FlashcardSessionFinished extends FlashcardSessionState {
  const FlashcardSessionFinished(this.summary, {this.canContinue});
  final FlashcardSessionSummary summary;

  /// Nulo enquanto o servidor ainda é consultado; só `true` mostra a ação.
  final bool? canContinue;
}

/// O servidor não entregou cartões: [reason] explica por quê.
class FlashcardSessionEmpty extends FlashcardSessionState {
  const FlashcardSessionEmpty(this.reason, {this.newAvailable = 0});
  final FlashcardEmptyReason reason;
  final int newAvailable;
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

/// Route-scoped, persistent cursor + idempotent journal. Never advances the
/// view until storage confirms the event. Scheduling previews are advisory.
class FlashcardSessionCubit extends Cubit<FlashcardSessionState> {
  FlashcardSessionCubit(
    this.runtime,
    this.scope, {
    DateTime Function()? clock,
    String Function()? eventId,
  }) : _clock = clock ?? DateTime.now,
       _eventId = eventId ?? generateAttemptId,
       _store = runtime.storeForCurrentUser(),
       _locale = runtime.repository.locale,
       super(const FlashcardSessionLoading()) {
    _account = runtime.repository.accountChanges.listen((uid) {
      if (uid != _store?.owner) invalidate(AuthFailure());
    });
    _access = runtime.access.stream.listen(_accessChanged);
    _language = runtime.repository.localeChanges.listen((l) {
      if (l != _locale) invalidate(AuthFailure());
    });
    runtime.monitor.addListener(_connectionChanged);
  }
  final FlashcardRuntime runtime;
  final FlashcardScope scope;
  final FlashcardOfflineStore? _store;
  final String _locale;
  final DateTime Function() _clock;
  final String Function() _eventId;
  late final StreamSubscription<String?> _account;
  late final StreamSubscription<AccessState> _access;
  late final StreamSubscription<String> _language;
  FlashcardSavedSession? _session;
  FlashcardReviewEvent? _uncertain;
  int _generation = 0;
  bool _busy = false;
  bool _invalidated = false;
  bool _checking = false;
  bool _refreshPending = false;
  final _clockWatch = Stopwatch();
  Duration _active = Duration.zero;
  int _timed = 0;

  bool get _same =>
      !isClosed &&
      !_invalidated &&
      _store != null &&
      runtime.repository.userId == _store.owner &&
      runtime.repository.locale == _locale;
  bool get _allowed =>
      _same &&
      runtime.allowed(_store!.owner, offline: !runtime.monitor.isOnline);
  void _accessChanged(AccessState s) {
    if (!_same) {
      invalidate(AuthFailure());
      return;
    }
    if (_checking || s.loading || (!runtime.monitor.isOnline && _busy)) return;
    if (!runtime.allowed(_store!.owner, offline: !runtime.monitor.isOnline)) {
      invalidate(PremiumRequiredFailure());
    }
  }

  void _connectionChanged() {
    if (!_same) return;
    // Hide immediately until the signed grant / current server content has
    // been checked. The persisted cursor survives the refresh.
    if (_checking || _busy) {
      _refreshPending = true;
      return;
    }
    unawaited(load());
  }

  Future<void> load() async {
    if (_busy || _checking || isClosed) return;
    if (!_same) {
      invalidate(AuthFailure());
      return;
    }
    final generation = ++_generation;
    _checking = true;
    _session = null;
    emit(const FlashcardSessionLoading());
    try {
      if (!await runtime.authorize(
        _store!.owner,
        offline: !runtime.monitor.isOnline,
      )) {
        if (_same) invalidate(PremiumRequiredFailure());
        return;
      }
      if (!_same || generation != _generation) return;
      final saved = await _store.readSession(_locale, scope: scope);
      final uncertain = _uncertain;
      if (uncertain != null &&
          (saved == null ||
              saved.ratings.any((r) => r.id == uncertain.id) ||
              saved.cards[saved.index].id != uncertain.cardId))
        _uncertain = null;
      if (!_same || generation != _generation) return;
      if (saved != null) {
        if (!runtime.monitor.isOnline && _allowed) {
          _session = saved;
          _show();
          return;
        }
        final check = await runtime.repository.validateSession(saved.cards);
        if (!_same || generation != _generation) return;
        switch (check) {
          case Success(:final data):
            if (data) {
              _session = saved;
              _show();
              unawaited(runtime.sync());
              return;
            }
            await _store.clearDeck();
          case Error(:final failure):
            if (isConnectionFailure(failure) &&
                await runtime.authorize(_store.owner, offline: true) &&
                _same) {
              _session = saved;
              _show();
              return;
            }
            if (_same) _fail(failure);
            return;
        }
      }
      await runtime.sync();
      if (!_same || generation != _generation) return;
      final result = await runtime.repository.session(scope);
      if (!_same || generation != _generation) return;
      switch (result) {
        case Success(:final data):
          if (!_allowed) {
            invalidate(PremiumRequiredFailure());
            return;
          }
          if (data.isEmpty) {
            emit(await _diagnose());
            return;
          }
          _active = Duration.zero;
          _timed = 0;
          _clockWatch
            ..stop()
            ..reset();
          final next = FlashcardSavedSession(
            id: _eventId(),
            locale: _locale,
            scope: scope,
            cards: data,
            createdAt: _clock(),
          );
          await _store.start(
            next,
            allowed: () => _allowed && generation == _generation,
          );
          if (!_allowed || generation != _generation) return;
          _session = next;
          _show();
        case Error(:final failure):
          _fail(failure);
      }
    } catch (_) {
      if (_same && generation == _generation)
        emit(FlashcardSessionError(UnexpectedFailure()));
    } finally {
      _checking = false;
      if (_refreshPending && _same) {
        _refreshPending = false;
        unawaited(load());
      }
    }
  }

  void _show({Failure? failure}) {
    if (!_allowed) {
      invalidate(PremiumRequiredFailure());
      return;
    }
    final s = _session;
    if (s == null) return;
    if (s.index >= s.cards.length) {
      _session = null;
      _clockWatch.stop();
      unawaited(_store!.complete(s).catchError((Object _) {}));
      final summary = FlashcardSessionSummary.from(
        s.cards,
        s.ratings,
        duration: _timed == s.ratings.length && _timed > 0 ? _active : null,
      );
      emit(FlashcardSessionFinished(summary));
      unawaited(_probeContinue(summary));
      return;
    }
    if (!_clockWatch.isRunning && !s.revealed) _clockWatch.start();
    emit(
      FlashcardSessionActive(
        card: s.cards[s.index],
        index: s.index,
        total: s.cards.length,
        revealed: s.revealed,
        pendingGrade: _uncertain?.grade,
        failure: failure,
      ),
    );
  }

  /// Por que não veio nenhum cartão. A contagem do overview ignora a cota
  /// diária de novos; a seleção do servidor não.
  Future<FlashcardSessionEmpty> _diagnose() async {
    try {
      final r = await runtime.repository.overview(category: scope.category);
      if (r is Success<List<FlashcardNodeOverview>>) {
        final a = FlashcardAvailability.of(r.data, scope, dueNow: 0, newNow: 0);
        final reason = scope.mode == 'due' && a.total > 0
            ? FlashcardEmptyReason.noReviews
            : a.reason;
        return FlashcardSessionEmpty(reason, newAvailable: a.newAvailable);
      }
    } catch (_) {}
    return const FlashcardSessionEmpty(FlashcardEmptyReason.unknown);
  }

  /// "Continuar estudando" só aparece se o mesmo escopo ainda tem cartões.
  Future<void> _probeContinue(FlashcardSessionSummary summary) async {
    var can = false;
    try {
      await runtime.sync();
      final r = await runtime.repository.session(
        FlashcardScope(
          nodeId: scope.nodeId,
          subject: scope.subject,
          category: scope.category,
          limit: 1,
          newLimit: scope.newLimit,
          mode: scope.mode,
        ),
      );
      can = r is Success<List<Flashcard>> && r.data.isNotEmpty;
    } catch (_) {}
    if (!isClosed && state is FlashcardSessionFinished) {
      emit(FlashcardSessionFinished(summary, canContinue: can));
    }
  }

  Future<void> reveal() async {
    if (_busy || !_allowed || _session == null || _session!.revealed) return;
    final s = _session!;
    _busy = true;
    try {
      await _store!.reveal(s);
      if (_allowed) {
        _session = s.cursor(s.index, true);
        _show();
      }
    } catch (_) {
      if (_allowed) _show(failure: UnexpectedFailure());
    } finally {
      _busy = false;
      if (_same && (_refreshPending || !_allowed)) {
        _refreshPending = false;
        unawaited(load());
      }
    }
  }

  Future<void> grade(FlashcardGrade grade) async {
    if (_busy || !_allowed || _session == null || !_session!.revealed) return;
    final s = _session!, card = s.cards[s.index], store = _store!;
    if (_uncertain != null && _uncertain!.grade != grade) return;
    _busy = true;
    emit(
      FlashcardSessionActive(
        card: card,
        index: s.index,
        total: s.cards.length,
        revealed: true,
        saving: true,
        pendingGrade: grade,
      ),
    );
    try {
      final event = _uncertain ??= FlashcardReviewEvent(
        id: _eventId(),
        cardId: card.id,
        grade: grade,
        reviewedAt: _clock(),
        contentVersion: card.version,
        ownerId: store.owner,
      );
      await store.record(s, event, allowed: () => _allowed);
      if (!_allowed) return;
      if (_clockWatch.isRunning) {
        _active += Duration(
          milliseconds: _clockWatch.elapsedMilliseconds.clamp(0, 180000),
        );
        _timed++;
      }
      _clockWatch
        ..stop()
        ..reset();
      _uncertain = null;
      _session = s.cursor(s.index + 1, false, rating: event);
      _show();
      unawaited(runtime.sync());
    } catch (_) {
      final event = _uncertain;
      bool committed = false;
      try {
        if (event != null) committed = await store.hasRecorded(s.id, event.id);
      } catch (_) {}
      if (_allowed && committed && event != null) {
        _uncertain = null;
        _session = s.cursor(s.index + 1, false, rating: event);
        _show();
        unawaited(runtime.sync());
      } else if (_allowed) {
        _show(failure: UnexpectedFailure());
      }
    } finally {
      _busy = false;
      if (_same && (_refreshPending || !_allowed)) {
        _refreshPending = false;
        unawaited(load());
      }
    }
  }

  void _fail(Failure f) {
    if (f is PremiumRequiredFailure ||
        f is EmailUnverifiedFailure ||
        f is AuthFailure) {
      invalidate(f);
    } else if (!isClosed) {
      emit(FlashcardSessionError(f));
    }
  }

  void invalidate(Failure failure) {
    _invalidated = true;
    _generation++;
    _session = null;
    _uncertain = null;
    if (!isClosed) emit(FlashcardSessionError(failure, retryable: false));
    final store = _store;
    if (store != null) unawaited(store.clearDeck());
  }

  @override
  Future<void> close() async {
    _invalidated = true;
    _generation++;
    _session = null;
    _uncertain = null;
    runtime.monitor.removeListener(_connectionChanged);
    await _account.cancel();
    await _access.cancel();
    await _language.cancel();
    await super.close();
  }
}
