import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';

/// How long a content request may stay silent before it is treated as
/// failed. Without a limit, a connection that hangs (airplane mode on some
/// devices) leaves the screen on its loading state forever.
const Duration kRequestTimeout = Duration(seconds: 12);

/// Set once at startup (see injection_container) so every mapped failure and
/// every completed request feeds the connection monitor without each
/// repository knowing about it.
void Function(Failure failure)? onRequestFailure;
void Function()? onRequestSuccess;

/// Chamado quando o servidor responde 402 (conta sem Premium ativo): o
/// AccessCubit atualiza o estado de acesso sem cada repositório saber.
void Function()? onPremiumRequired;

/// Chamado quando o servidor responde 403 (e-mail da conta ainda sem prova
/// por código de 6 dígitos): o app encerra a sessão e leva ao login, que
/// retoma a confirmação.
void Function()? onEmailUnverified;

/// Chamado quando o servidor barra por idade (PT403 age_required / guardian_required): o AccessCubit
/// refresca a situação de idade e o gate leva à tela certa.
void Function()? onAgeBlocked;

/// Maps anything a Supabase call can throw to the [Failure] that tells the
/// person what actually happened.
Failure failureFromError(Object error) {
  final failure = _classify(error);
  if (isConnectionFailure(failure)) onRequestFailure?.call(failure);
  if (failure is PremiumRequiredFailure) onPremiumRequired?.call();
  if (failure is EmailUnverifiedFailure) onEmailUnverified?.call();
  if (failure is AgeRequiredFailure || failure is GuardianRequiredFailure) {
    onAgeBlocked?.call();
  }
  return failure;
}

Failure _classify(Object error) {
  if (error is TimeoutException) return RequestTimeoutFailure();
  if (error is PostgrestException) {
    return switch (error.code) {
      'PT402' => PremiumRequiredFailure(),
      'PT403' => switch (error.message) {
        'age_required' => AgeRequiredFailure(),
        'guardian_required' => GuardianRequiredFailure(),
        _ => EmailUnverifiedFailure(),
      },
      _ => ServerFailure(),
    };
  }
  // Matched by name on purpose: dart:io's SocketException does not exist on
  // web, and package:http's ClientException / Supabase's retryable auth
  // fetch error are not imported here to keep this file free of their
  // internals.
  final name = error.runtimeType.toString();
  if (name == 'SocketException' ||
      name == 'HandshakeException' ||
      name == 'ClientException' ||
      name == 'AuthRetryableFetchException') {
    return NetworkFailure();
  }
  return UnexpectedFailure();
}

extension RequestTimeout<T> on Future<T> {
  Future<T> withRequestTimeout([Duration limit = kRequestTimeout]) =>
      timeout(limit).then((value) {
        onRequestSuccess?.call();
        return value;
      });
}
