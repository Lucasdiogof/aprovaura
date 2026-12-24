import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FlashcardHubState {
  const FlashcardHubState({
    this.loading = false,
    this.byCategory = const {},
    this.resumeScope,
    this.prefs = const FlashcardPrefs(),
    this.pending = 0,
    this.rejections = const {},
    this.failure,
  });
  final bool loading;

  /// Overview por categoria do Praticar. O progresso é por cartão, então a
  /// mesma matéria em duas categorias nunca duplica estudo.
  final Map<ContentCategory, List<FlashcardNodeOverview>> byCategory;
  final FlashcardScope? resumeScope;
  final FlashcardPrefs prefs;
  final int pending;
  final Map<String, dynamic> rejections;
  final Failure? failure;
  Iterable<FlashcardNodeOverview> get rows =>
      byCategory.values.expand((r) => r);

  List<FlashcardNodeOverview> rowsOf(ContentCategory c) =>
      byCategory[c] ?? const [];

  /// Só categorias com cartões disponíveis, na ordem do Praticar.
  List<ContentCategory> get categories => [
    for (final c in ContentCategory.values)
      if (rowsOf(c).any((r) => r.total > 0)) c,
  ];

  List<FlashcardSubjectSummary> subjectsOf(ContentCategory c) =>
      FlashcardSubjectSummary.group(rowsOf(c));

  String? topicTitle(String nodeId) =>
      rows.where((r) => r.nodeId == nodeId).firstOrNull?.nodeTitle;
}

class FlashcardHubCubit extends Cubit<FlashcardHubState> {
  FlashcardHubCubit(this.runtime)
    : _owner = runtime.repository.userId,
      _wasOpen = runtime.access.gate == AccessGate.open,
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
  final String? _owner;
  bool _revoked = false;
  bool _loading = false;
  bool _wasOpen;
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
    if (s.loading) return;
    final open = runtime.access.gate == AccessGate.open;
    final reopened = open && !_wasOpen;
    _wasOpen = open;
    if (!open) {
      _clear();
    } else if (reopened) {
      unawaited(load());
    }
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
        byCategory: s.byCategory,
        resumeScope: s.resumeScope,
        prefs: value,
        pending: s.pending,
        rejections: s.rejections,
        failure: s.failure,
      ),
    );
  }

  /// [silent] atualiza os números sem trocar a tela por um carregamento (volta
  /// de uma sessão).
  Future<void> load({bool silent = false}) async {
    if (!_current || _loading) return;
    _loading = true;
    final generation = ++_generation;
    final locale = runtime.repository.locale;
    bool valid() =>
        _current &&
        generation == _generation &&
        locale == runtime.repository.locale;
    if (!silent || state.byCategory.isEmpty) {
      emit(const FlashcardHubState(loading: true));
    }
    try {
      if (!await runtime.authorize(
        _owner!,
        offline: !runtime.monitor.isOnline,
      )) {
        if (!valid()) return;
        // Só é falta de plano quando o portão central diz isso; o resto é
        // falha técnica e precisa oferecer "tentar de novo".
        if (runtime.access.gate == AccessGate.open) {
          emit(FlashcardHubState(failure: UnexpectedFailure()));
        } else {
          _clear();
        }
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
      final results = await Future.wait([
        for (final c in ContentCategory.values)
          runtime.repository.overview(category: c.dbValue),
      ]);
      if (!valid() || !runtime.allowed(_owner)) return;
      Failure? failure;
      final byCategory = <ContentCategory, List<FlashcardNodeOverview>>{};
      for (final (i, r) in results.indexed) {
        switch (r) {
          case Success<List<FlashcardNodeOverview>>(:final data):
            byCategory[ContentCategory.values[i]] = data;
          case Error<List<FlashcardNodeOverview>>(failure: final f):
            failure ??= f;
        }
      }
      emit(
        FlashcardHubState(
          byCategory: byCategory,
          resumeScope: saved?.scope,
          prefs: prefs,
          pending: pending,
          rejections: rejected,
          failure: failure,
        ),
      );
    } catch (_) {
      if (valid()) emit(FlashcardHubState(failure: UnexpectedFailure()));
    } finally {
      _loading = false;
      if (_current && locale != runtime.repository.locale) unawaited(load());
    }
  }

  /// O que o servidor entregaria agora no escopo (revisões vencidas e novos
  /// dentro da cota diária), para o usuário nunca escolher mais do que existe.
  Future<Result<FlashcardAvailability>> availability(
    FlashcardScope scope,
  ) async {
    FlashcardScope probe(String mode) => FlashcardScope(
      nodeId: scope.nodeId,
      subject: scope.subject,
      category: scope.category,
      limit: 100,
      mode: mode,
    );
    final due = await runtime.repository.session(probe('due'));
    final fresh = await runtime.repository.session(probe('new'));
    if (due is Error<List<Flashcard>>) return Error(due.failure);
    if (fresh is Error<List<Flashcard>>) return Error(fresh.failure);
    return Success(
      FlashcardAvailability.of(
        {
          for (final r
              in ContentCategory.fromDb(scope.category) == null
                  ? state.rows
                  : state.rowsOf(ContentCategory.fromDb(scope.category)!))
            r.nodeId: r,
        }.values,
        scope,
        dueNow: (due as Success<List<Flashcard>>).data.length,
        newNow: (fresh as Success<List<Flashcard>>).data.length,
      ),
    );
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
