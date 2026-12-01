import 'package:equatable/equatable.dart';

/// Pedido de autorização ao responsável (último pedido da conta).
class GuardianRequestInfo extends Equatable {
  const GuardianRequestInfo({
    required this.status,
    this.expiresAt,
    this.wantShare = false,
  });

  /// 'pending' | 'granted' | 'expired' | 'superseded'.
  final String status;
  final DateTime? expiresAt;
  final bool wantShare;

  bool get isPending => status == 'pending';

  factory GuardianRequestInfo.fromJson(Map<String, dynamic> j) =>
      GuardianRequestInfo(
        status: '${j['status']}',
        expiresAt: j['expires_at'] is String
            ? DateTime.tryParse(j['expires_at'] as String)
            : null,
        wantShare: j['want_share'] == true,
      );

  @override
  List<Object?> get props => [status, expiresAt, wantShare];
}

/// Situação de idade da conta (get_my_age_status). A UI só LÊ: quem barra é o servidor.
class AgeStatus extends Equatable {
  const AgeStatus({
    required this.known,
    this.minor = false,
    this.needsUse = false,
    this.useGranted = false,
    this.needsShare = false,
    this.shareGranted = false,
    this.needsAi = false,
    this.aiGranted = false,
    this.blocked,
    this.request,
  });

  /// Antes de qualquer resposta: nada exigido.
  static const unknown = AgeStatus(known: true);

  final bool known;
  final bool minor;
  final bool needsUse;
  final bool useGranted;
  final bool needsShare;
  final bool shareGranted;

  /// Correção por IA (provedor externo): escopo próprio, separado de uso e de compartilhamento.
  final bool needsAi;
  final bool aiGranted;

  /// null | 'age_required' | 'guardian_required'.
  final String? blocked;
  final GuardianRequestInfo? request;

  /// Pede a data: sem data conhecida (contas antigas também) ou barrado por falta dela.
  bool get dateRequired => !known || blocked == 'age_required';
  bool get guardianRequired => blocked == 'guardian_required';

  factory AgeStatus.fromJson(Map<String, dynamic> j) {
    final r = j['request'];
    return AgeStatus(
      known: j['known'] == true,
      minor: j['minor'] == true,
      needsUse: j['needs_use'] == true,
      useGranted: j['use_granted'] == true,
      needsShare: j['needs_share'] == true,
      shareGranted: j['share_granted'] == true,
      needsAi: j['needs_ai'] == true,
      aiGranted: j['ai_granted'] == true,
      blocked: j['blocked'] is String ? j['blocked'] as String : null,
      request: r is Map
          ? GuardianRequestInfo.fromJson(Map<String, dynamic>.from(r))
          : null,
    );
  }

  @override
  List<Object?> get props => [
    known,
    minor,
    needsUse,
    useGranted,
    needsShare,
    shareGranted,
    needsAi,
    aiGranted,
    blocked,
    request,
  ];
}

/// Resultado de uma ação de idade/autorização (null = deu certo).
enum AgeError {
  invalidDate,
  needsSupport,
  invalidEmail,
  sameEmail,
  tooMany,
  notApplicable,

  /// A loja informa uma faixa mais nova do que a data declarada: pede conferência (um aviso, depois salva).
  platformMismatch,
  mailUnavailable,
  network,
  generic,
}
