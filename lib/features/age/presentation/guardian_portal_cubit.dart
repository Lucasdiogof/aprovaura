import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/age/domain/age_repository.dart';

class GuardianPortalState extends Equatable {
  const GuardianPortalState({
    this.loading = true,
    this.busy = false,
    this.view,
    this.error,
    this.deleted = false,
  });
  final bool loading;
  final bool busy;
  final GuardianView? view;

  /// Código de erro do servidor (ou 'network'), mostrado em texto.
  final String? error;
  final bool deleted;

  @override
  List<Object?> get props => [loading, busy, view, error, deleted];
}

/// Página pública do responsável: tudo passa pelo token do e-mail, sem sessão.
class GuardianPortalCubit extends Cubit<GuardianPortalState> {
  GuardianPortalCubit(this._api, this.token)
    : super(const GuardianPortalState());

  final GuardianPortalApi _api;
  final String token;

  Future<void> load() async {
    emit(GuardianPortalState(view: state.view));
    final r = await _api.status(token);
    if (isClosed) return;
    emit(
      r.ok
          ? GuardianPortalState(loading: false, view: r.view)
          : GuardianPortalState(
              loading: false,
              view: state.view,
              error: r.error,
            ),
    );
  }

  Future<void> decide({
    required bool use,
    required bool share,
    bool ai = false,
  }) => _act(() => _api.decide(token, use: use, share: share, ai: ai));

  Future<void> setScope(String scope, bool granted) =>
      _act(() => _api.setScope(token, scope: scope, granted: granted));

  Future<void> delete() async {
    if (state.busy) return;
    emit(GuardianPortalState(loading: false, busy: true, view: state.view));
    final r = await _api.delete(token);
    if (isClosed) return;
    emit(
      r.ok
          ? const GuardianPortalState(loading: false, deleted: true)
          : GuardianPortalState(
              loading: false,
              view: state.view,
              error: r.error,
            ),
    );
  }

  Future<void> _act(Future<GuardianReply> Function() call) async {
    if (state.busy) return;
    emit(GuardianPortalState(loading: false, busy: true, view: state.view));
    final r = await call();
    if (isClosed) return;
    if (r.ok) {
      emit(GuardianPortalState(loading: false, view: r.view ?? state.view));
      return;
    }
    emit(GuardianPortalState(loading: false, view: state.view, error: r.error));
    // Autorização já usada / vencida: o estado real mudou, relê para a página mostrar a verdade.
    if (r.error == 'already_used' || r.error == 'expired') {
      final fresh = await _api.status(token);
      if (isClosed || !fresh.ok) return;
      emit(
        GuardianPortalState(loading: false, view: fresh.view, error: r.error),
      );
    }
  }
}
