import 'package:aura/core/error/result.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/age/domain/age_status.dart';

abstract class AccessRepository {
  /// Pergunta ao servidor (get_my_access). Sem conexão, usa a autorização
  /// offline assinada da conta atual, se ainda válida. O servidor também
  /// concede o teste de 72h aqui, na primeira chamada elegível.
  Future<Result<AccessStatus>> refresh();

  /// Motivo do bloqueio (só texto do paywall). Sem conexão: contexto vazio.
  Future<AccessContext> loadContext();

  /// Documentos legais que exigem novo aceite. `null` = não foi possível saber
  /// (sem conexão/erro): quem chama NUNCA bloqueia por isso.
  Future<List<PendingLegal>?> loadPendingLegal() async => const [];

  /// Cadastro social ainda incompleto no servidor. `null` = não foi possível saber (o servidor segue barrando
  /// o conteúdo com 403 signup_incomplete); uma pendência já conhecida nunca some por falha de rede.
  Future<bool?> loadSignupPending() async => false;

  /// Situação de idade (get_my_age_status). `null` = não foi possível saber: quem chama mantém o último
  /// estado e NUNCA bloqueia por isso.
  Future<AgeStatus?> loadAgeStatus() async => null;

  /// Registra o aceite dos documentos pendentes (servidor grava versão e data).
  Future<bool> acceptLegal(List<PendingLegal> docs, String platform) async =>
      true;

  /// Apaga a autorização e dicas locais (saída da conta / exclusão).
  Future<void> clear();
}
