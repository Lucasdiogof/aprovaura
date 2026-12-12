import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FlashcardHubState {
  const FlashcardHubState({
    this.loading = false,
    this.rows = const [],
    this.stats = const {},
    this.resumeScope,
    this.prefs = const FlashcardPrefs(),
    this.pending = 0,
    this.rejections = const {},
    this.failure,
  });
  final bool loading;
  final List<FlashcardNodeOverview> rows;
  final Map<String, dynamic> stats;
  final FlashcardScope? resumeScope;
  final FlashcardPrefs prefs;
  final int pending;
  final Map<String, dynamic> rejections;
  final Failure? failure;
  int get due => rows.fold(0, (sum, r) => sum + r.due);
  int get newAvailable => rows.fold(0, (sum, r) => sum + r.newAvailable);
}

class FlashcardHubCubit extends Cubit<FlashcardHubState> {
  FlashcardHubCubit(this.runtime, {this.category})
    : _owner = runtime.repository.userId,
      super(const FlashcardHubState(loading: true)) {
    _accounts = runtime.repository.accountChanges.listen((id) {
      if (id != _owner) {
        _revoked = true;
        _clear();
      }
    });
    _access = runtime.access.stream.listen(_onAccess);
    _locale = runtime.repository.localeChanges.listen((_) {
      if (!_revoked) unawaited(load());
    });
    runtime.monitor.addListener(_onConnection);
  }
  final FlashcardRuntime runtime;
  final String? category;
  final String? _owner;
  bool _revoked = false;
  bool _loading = false;
  int _generation = 0;
  late final StreamSubscription<String?> _accounts;
  late final StreamSubscription<AccessState> _access;
  late final StreamSubscription<String> _locale;

  bool get _current =>
      !isClosed &&
      !_revoked &&
      _owner != null &&
      runtime.repository.userId == _owner;
  void _clear() {
    _generation++;
    if (!isClosed) emit(FlashcardHubState(failure: PremiumRequiredFailure()));
  }

  void _onAccess(AccessState s) {
    if (!_current) {
      _clear();
      return;
    }
    if (!s.loading &&
        (runtime.access.gate != AccessGate.open || s.legalPending.isNotEmpty))
      _clear();
  }

  void _onConnection() {
    if (_current && runtime.monitor.isOnline) unawaited(load());
  }

  Future<void> savePrefs(FlashcardPrefs value) async {
    final store = runtime.storeForCurrentUser();
    if (!_current || store == null) return;
    await store.savePrefs(value);
    final s = state;
    emit(
      FlashcardHubState(
        rows: s.rows,
        stats: s.stats,
        resumeScope: s.resumeScope,
        prefs: value,
        pending: s.pending,
        rejections: s.rejections,
        failure: s.failure,
      ),
    );
  }

  Future<void> load() async {
    if (!_current || _loading) return;
    _loading = true;
    final generation = ++_generation;
    final locale = runtime.repository.locale;
    bool valid() =>
        _current &&
        generation == _generation &&
        locale == runtime.repository.locale;
    emit(const FlashcardHubState(loading: true));
    try {
      if (!await runtime.authorize(
        _owner!,
        offline: !runtime.monitor.isOnline,
      )) {
        if (valid()) _clear();
        return;
      }
      final store = runtime.storeForCurrentUser();
      if (store == null || !valid()) return;
      await runtime.sync();
      if (!valid()) return;
      final saved = await store.readSession(locale);
      final prefs = await store.prefs();
      final pending = (await store.pending()).length;
      final rejected = await store.rejected();
      if (!valid()) return;
      if (!runtime.monitor.isOnline) {
        emit(
          FlashcardHubState(
            resumeScope: saved?.scope,
            pending: pending,
            rejections: rejected,
            failure: NetworkFailure(),
          ),
        );
        return;
      }
      final overview = await runtime.repository.overview(category: category);
      final stats = await runtime.repository.stats(category: category);
      if (!valid() || !runtime.allowed(_owner)) return;
      emit(
        FlashcardHubState(
          rows: overview is Success<List<FlashcardNodeOverview>>
              ? overview.data
              : const [],
          stats: stats is Success<Map<String, dynamic>> ? stats.data : const {},
          resumeScope: saved?.scope,
          prefs: prefs,
          pending: pending,
          rejections: rejected,
          failure: overview is Error<List<FlashcardNodeOverview>>
              ? overview.failure
              : stats is Error<Map<String, dynamic>>
              ? stats.failure
              : null,
        ),
      );
    } catch (_) {
      if (valid()) emit(FlashcardHubState(failure: UnexpectedFailure()));
    } finally {
      _loading = false;
      if (_current && locale != runtime.repository.locale) unawaited(load());
    }
  }

  @override
  Future<void> close() async {
    _generation++;
    runtime.monitor.removeListener(_onConnection);
    await _accounts.cancel();
    await _access.cancel();
    await _locale.cancel();
    await super.close();
  }
}
