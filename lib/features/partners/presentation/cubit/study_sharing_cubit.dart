import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  StudySharingCubit(this._repo) : super(const StudySharingState());

  final StudySharingRepository _repo;

  Future<void> load() async {
    final j = await _repo.load();
    if (isClosed || j == null) return;
    emit(StudySharingState(view: SharingView.derive(j)));
  }

  /// Liga/desliga o acompanhamento (consentimento do aluno).
  Future<bool> setSharing(bool on) async {
    emit(StudySharingState(view: state.view, busy: true));
    final ok = await _repo.setSharing(on);
    final j = await _repo.load();
    if (isClosed) return ok;
    emit(
      StudySharingState(
        view: j == null ? state.view : SharingView.derive(j),
        failed: !ok,
      ),
    );
    return ok;
  }
}
