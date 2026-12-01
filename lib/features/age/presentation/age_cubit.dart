import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/age/domain/age_repository.dart';
import 'package:aura/features/age/domain/age_status.dart';

class AgeState extends Equatable {
  const AgeState({this.busy = false, this.error, this.sent = false});
  final bool busy;
  final AgeError? error;

  /// Pedido ao responsável enviado nesta tela.
  final bool sent;

  @override
  List<Object?> get props => [busy, error, sent];
}

/// Ações da tela de idade e do pedido ao responsável. Depois de cada ação que muda o servidor chama
/// [onChanged] (o AccessCubit relê a situação de idade e o gate leva à tela certa).
class AgeCubit extends Cubit<AgeState> {
  AgeCubit(this._repository, {required this.onChanged})
    : super(const AgeState());

  final AgeRepository _repository;
  final Future<void> Function() onChanged;

  Future<void> saveBirthDate(DateTime date) async {
    if (state.busy) return;
    emit(const AgeState(busy: true));
    final error = await _repository.setBirthDate(date);
    if (isClosed) return;
    emit(AgeState(error: error));
    if (error == null) await onChanged();
  }

  Future<void> requestGuardian({
    required String email,
    required bool wantShare,
    required String lang,
  }) async {
    if (state.busy) return;
    emit(const AgeState(busy: true));
    final error = await _repository.requestGuardian(
      email: email,
      wantShare: wantShare,
      lang: lang,
    );
    if (isClosed) return;
    emit(AgeState(error: error, sent: error == null));
    if (error == null) await onChanged();
  }
}
