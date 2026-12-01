import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/age/data/platform_age_signal.dart';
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
  AgeCubit(
    this._repository, {
    required this.onChanged,
    this.signals,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const AgeState());

  final AgeRepository _repository;
  final Future<void> Function() onChanged;

  /// Faixa da loja (Play Age Signals / Declared Age Range): COMPLEMENTA a data autodeclarada, não a substitui.
  final PlatformAgeSignalSource? signals;
  final DateTime Function() _now;
  DateTime? _warnedFor;

  Future<void> saveBirthDate(DateTime date) async {
    if (state.busy) return;
    emit(const AgeState(busy: true));
    // Declarou ser mais velho do que a loja informa: avisa UMA vez e pede para conferir; confirmar de novo salva.
    // Sem sinal (não compartilhado, indisponível, erro) segue direto. Nunca bloqueia de forma definitiva.
    if (signals != null && _warnedFor != date) {
      final signal = await signals!.read();
      if (isClosed) return;
      if (signal != null && declaredOlderThanSignal(date, signal, _now())) {
        _warnedFor = date;
        emit(const AgeState(error: AgeError.platformMismatch));
        return;
      }
    }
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
