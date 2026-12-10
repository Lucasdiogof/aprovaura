import 'package:aura/core/error/failures.dart';

/// Causa do erro, sem texto: a tela escolhe a string no idioma do aluno.
enum LearningErrorKind {
  connection,
  premium,
  server;

  static LearningErrorKind from(Failure failure) {
    if (isConnectionFailure(failure)) return connection;
    if (failure is PremiumRequiredFailure) return premium;
    return server;
  }
}
