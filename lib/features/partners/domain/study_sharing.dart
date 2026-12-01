import 'package:equatable/equatable.dart';
import 'package:aura/features/age/domain/age_status.dart';

/// Etapa do acompanhamento pelo professor. Autorização de uso (do app) != autorização do responsável para
/// COMPARTILHAR != consentimento do aluno (liga/desliga): aqui só se trata dos dois últimos.
enum SharingPhase {
  /// Sem professor vinculado: nada a mostrar (o cartão do professor cuida do vínculo).
  noTeacher,

  /// Falta autorização (adulto: um toque; menor: pedido ao responsável).
  needsAuthorization,

  /// Pedido enviado, aguardando o responsável.
  pending,

  /// Pedido venceu sem resposta.
  expired,

  /// O responsável já autorizou antes, mas a autorização não vale mais.
  revoked,

  /// Autorizado, porém o aluno não ligou: o professor vê só o status de assinatura.
  authorizedOff,

  /// Ligado: o professor vê nome e estatísticas de estudo.
  active,
}

/// Resposta de get_my_sharing_authorization combinada ao último pedido (get_my_age_status).
class SharingView extends Equatable {
  const SharingView({
    required this.phase,
    this.needsGuardian = false,
    this.maskedEmail,
    this.expiresAt,
  });

  final SharingPhase phase;

  /// Menor: a autorização vem do responsável (cadastro assistido), nunca do próprio aluno.
  final bool needsGuardian;
  final String? maskedEmail;
  final DateTime? expiresAt;

  factory SharingView.derive(Map<String, dynamic> j, AgeStatus? age) {
    final needsGuardian = j['needs_guardian'] == true || age?.needsShare == true;
    final pending = j['pending'] is Map ? Map<String, dynamic>.from(j['pending'] as Map) : null;
    final lastRequest = age?.request?.status;
    final SharingPhase phase;
    if (j['has_partner'] != true) {
      phase = SharingPhase.noTeacher;
    } else if (j['shares'] == true) {
      phase = SharingPhase.active;
    } else if (j['eligible'] == true) {
      phase = SharingPhase.authorizedOff;
    } else if (pending != null) {
      phase = SharingPhase.pending;
    } else if (needsGuardian && lastRequest == 'expired') {
      phase = SharingPhase.expired;
    } else if (needsGuardian && lastRequest == 'granted') {
      phase = SharingPhase.revoked;
    } else {
      phase = SharingPhase.needsAuthorization;
    }
    return SharingView(
      phase: phase,
      needsGuardian: needsGuardian,
      maskedEmail: pending?['email_masked'] as String?,
      expiresAt: pending?['expires_at'] is String ? DateTime.tryParse(pending!['expires_at'] as String) : null,
    );
  }

  @override
  List<Object?> get props => [phase, needsGuardian, maskedEmail, expiresAt];
}

abstract class StudySharingRepository {
  /// null = sem rede/servidor antigo (a seção some).
  Future<Map<String, dynamic>?> load();

  /// set_study_sharing: liga/desliga o consentimento do aluno. true = deu certo.
  Future<bool> setSharing(bool on);

  /// authorize_adult_sharing (só adulto). true = deu certo.
  Future<bool> authorizeAdult();
}
