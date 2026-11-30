import 'package:equatable/equatable.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  const AuthSuccess(this.user, {this.viaSocial = false});

  final AppUser user;

  /// Entrou por Google/Apple: quem decide onboarding/aceite legal são os portões do roteador.
  final bool viaSocial;

  @override
  List<Object?> get props => [user, viaSocial];
}

/// The account exists but its e-mail still has to be confirmed with the
/// 6-digit code: the screen leads to the confirmation page.
class AuthEmailConfirmationRequired extends AuthState {
  const AuthEmailConfirmationRequired(this.email, {this.isNewAccount = false});

  final String email;

  /// Came from sign-up (goes to onboarding afterwards) rather than login.
  final bool isNewAccount;

  @override
  List<Object?> get props => [email, isNewAccount];
}

class AuthError extends AuthState {
  const AuthError(
    this.message, {
    this.isInvalidCredentials = false,
    this.isEmailTaken = false,
    this.isUsernameTaken = false,
  });

  final String message;
  final bool isInvalidCredentials;
  final bool isEmailTaken;

  /// Sign-up refused: the username was taken meanwhile. No account exists.
  final bool isUsernameTaken;

  @override
  List<Object?> get props => [
    message,
    isInvalidCredentials,
    isEmailTaken,
    isUsernameTaken,
  ];
}
