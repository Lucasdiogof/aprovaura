import 'package:equatable/equatable.dart';
import 'package:aura/features/age/domain/age_status.dart';

/// Ações da conta autenticada. `null` = deu certo; senão o motivo ([AgeError]).
abstract class AgeRepository {
  /// set_my_birth_date. Só a data é guardada (sem documento).
  Future<AgeError?> setBirthDate(DateTime date);

  /// Edge Function guardian-authorization (action: request). O servidor envia o e-mail ao responsável.
  Future<AgeError?> requestGuardian({
    required String email,
    required bool wantShare,
    required String lang,
  });
}

/// Visão pública do pedido, pelo token do e-mail (sem sessão).
class GuardianView extends Equatable {
  const GuardianView({
    required this.state,
    this.childName = '',
    this.childEmailMasked = '',
    this.needsUse = false,
    this.needsShare = false,
    this.wantShare = false,
    this.useGranted = false,
    this.shareGranted = false,
    this.needsAi = false,
    this.aiGranted = false,
    this.expiresAt,
  });

  /// 'invalid' | 'expired' | 'pending' | 'granted'.
  final String state;
  final String childName;
  final String childEmailMasked;
  final bool needsUse;
  final bool needsShare;
  final bool wantShare;
  final bool useGranted;
  final bool shareGranted;
  final bool needsAi;
  final bool aiGranted;
  final DateTime? expiresAt;

  factory GuardianView.fromJson(Map<String, dynamic> j) => GuardianView(
    state: '${j['state']}',
    childName: '${j['child_name'] ?? ''}',
    childEmailMasked: '${j['child_email_masked'] ?? ''}',
    needsUse: j['needs_use'] == true,
    needsShare: j['needs_share'] == true,
    wantShare: j['want_share'] == true,
    useGranted: j['use_granted'] == true,
    shareGranted: j['share_granted'] == true,
    needsAi: j['needs_ai'] == true,
    aiGranted: j['ai_granted'] == true,
    expiresAt: j['expires_at'] is String
        ? DateTime.tryParse(j['expires_at'] as String)
        : null,
  );

  @override
  List<Object?> get props => [
    state,
    childName,
    childEmailMasked,
    needsUse,
    needsShare,
    wantShare,
    useGranted,
    shareGranted,
    needsAi,
    aiGranted,
    expiresAt,
  ];
}

/// Resposta da página do responsável: [view] ou o código de erro do servidor
/// ('already_used', 'expired', 'invalid', 'declaration_required', ...) ou 'network'.
class GuardianReply extends Equatable {
  const GuardianReply({this.view, this.error});
  final GuardianView? view;
  final String? error;
  bool get ok => error == null;

  @override
  List<Object?> get props => [view, error];
}

/// Chamadas públicas da página do responsável (Edge Function sem JWT do usuário).
abstract class GuardianPortalApi {
  Future<GuardianReply> status(String token);
  Future<GuardianReply> decide(
    String token, {
    required bool use,
    required bool share,
    bool ai = false,
  });
  Future<GuardianReply> setScope(
    String token, {
    required String scope,
    required bool granted,
  });

  /// Exclui a conta do menor (irreversível). [GuardianReply.view] é null.
  Future<GuardianReply> delete(String token);
}
