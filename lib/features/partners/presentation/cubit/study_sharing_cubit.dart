import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/partners/domain/study_sharing.dart';

class StudySharingState extends Equatable {
  const StudySharingState({this.view, this.busy = false, this.failed = false});
  final SharingView? view;
  final bool busy;

  /// A última ação falhou (a tela mostra o aviso uma vez).
  final bool failed;

  @override
  List<Object?> get props => [view, busy, failed];
}

class StudySharingCubit extends Cubit<StudySharingState> {
  StudySharingCubit(this._repo, {this.ageNow}) : super(const StudySharingState());

  final StudySharingRepository _repo;

  /// Último pedido ao responsável (AccessCubit), para distinguir vencido/revogado.
  final AgeStatus? Function()? ageNow;

  Future<void> load() async {
    final j = await _repo.load();
    if (isClosed || j == null) return;
    emit(StudySharingState(view: SharingView.derive(j, ageNow?.call())));
  }

  Future<bool> _act(Future<bool> Function() op) async {
    emit(StudySharingState(view: state.view, busy: true));
    final ok = await op();
    final j = await _repo.load();
    if (isClosed) return ok;
    emit(StudySharingState(view: j == null ? state.view : SharingView.derive(j, ageNow?.call()), failed: !ok));
    return ok;
  }

  /// Ativa/desativa (consentimento do aluno). Desativar vale também como "revogar" do lado do aluno.
  Future<bool> setSharing(bool on) => _act(() => _repo.setSharing(on));

  Future<bool> authorizeAdult() => _act(_repo.authorizeAdult);
}
