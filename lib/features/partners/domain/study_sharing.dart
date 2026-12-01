import 'package:equatable/equatable.dart';

/// Acompanhamento pelo professor: o aluno liga ou desliga (consentimento dele). Mesma regra para todos.
enum SharingPhase {
  /// Sem professor vinculado: nada a mostrar (o cartão do professor cuida do vínculo).
  noTeacher,

  /// Desligado: o professor vê só o status de assinatura.
  off,

  /// Ligado: o professor vê nome e estatísticas de estudo.
  active,
}

class SharingView extends Equatable {
  const SharingView({required this.phase});
  final SharingPhase phase;

  /// [j] = resposta de get_my_sharing_authorization.
  factory SharingView.derive(Map<String, dynamic> j) => SharingView(
    phase: j['has_partner'] != true
        ? SharingPhase.noTeacher
        : (j['shares'] == true ? SharingPhase.active : SharingPhase.off),
  );

  @override
  List<Object?> get props => [phase];
}

abstract class StudySharingRepository {
  /// null = sem rede/servidor antigo (a seção some).
  Future<Map<String, dynamic>?> load();

  /// set_study_sharing: liga/desliga o consentimento do aluno. true = deu certo.
  Future<bool> setSharing(bool on);
}
