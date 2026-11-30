import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/auth/presentation/cubit/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthInitial());

  final AuthRepository _repository;

  Future<void> signIn({required String email, required String password}) async {
    emit(const AuthLoading());
    final result = await _repository.signIn(email: email, password: password);
    switch (result) {
      case Success(:final data):
        emit(AuthSuccess(data));
      case Error(:final failure)
          when failure is AuthFailure && failure.needsEmailConfirmation:
        emit(AuthEmailConfirmationRequired(email));
      case Error(:final failure):
        emit(
          AuthError(
            failure.message,
            isInvalidCredentials:
                failure is AuthFailure && failure.isInvalidCredentials,
          ),
        );
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String username,
    String? referralPartnerId,
    Map<String, String> legalAccept = const {},
  }) async {
    emit(const AuthLoading());
    final result = await _repository.signUp(
      email: email,
      password: password,
      name: name,
      username: username,
      referralPartnerId: referralPartnerId,
      legalAccept: legalAccept,
    );
    switch (result) {
      case Success(:final data):
        emit(AuthSuccess(data));
      case Error(:final failure)
          when failure is AuthFailure && failure.needsEmailConfirmation:
        emit(AuthEmailConfirmationRequired(email, isNewAccount: true));
      case Error(:final failure):
        emit(
          AuthError(
            failure.message,
            isEmailTaken: failure is AuthFailure && failure.isEmailTaken,
            isUsernameTaken: failure is AuthFailure && failure.isUsernameTaken,
          ),
        );
    }
  }

  /// Aguardando o retorno do navegador (OAuth): só então "cancelar" faz sentido.
  bool _awaitingBrowser = false;

  /// "Continuar com Google/Apple". Conta existente com o mesmo e-mail verificado é
  /// vinculada pelo Supabase (mesmo ID); a conta nova segue as regras de sempre
  /// (aceite legal, onboarding, indicação) pelos mesmos portões do app.
  Future<void> signInSocial(SocialProvider provider, {String? next}) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    final result = await _repository.signInWithSocial(provider, next: next);
    switch (result) {
      case Success(:final data) when data == SocialOutcome.signedIn:
        await _finishSocial();
      case Success(:final data) when data == SocialOutcome.awaitingBrowser:
        _awaitingBrowser = true;
        final user = await _repository.waitForBrowserSignIn();
        _awaitingBrowser = false;
        // Mesmo que a tela já tenha sido destravada, uma sessão que chega depois conclui o login.
        if (user == null) {
          if (state is AuthLoading) emit(const AuthInitial());
        } else {
          await _finishSocial();
        }
      case Success():
        emit(const AuthInitial()); // cancelou: libera a tela
      case Error(:final failure):
        emit(AuthError(failure.message));
    }
  }

  Future<void> _finishSocial() async {
    await _repository.prepareSocialAccount();
    final user = _repository.currentUser;
    emit(
      user == null ? const AuthInitial() : AuthSuccess(user, viaSocial: true),
    );
  }

  /// O app voltou ao primeiro plano sem sessão (a pessoa fechou o navegador): destrava.
  Future<void> cancelBrowserWait() async {
    if (!_awaitingBrowser) return;
    if (_repository.currentUser != null) {
      return; // a sessão chegou: o fluxo normal conclui
    }
    _awaitingBrowser = false;
    emit(const AuthInitial());
  }

  Future<void> signOut() => _repository.signOut();

  // Deliberately doesn't touch AuthState (like signOut): this cubit is
  // shared app-wide, and nothing outside the delete-account flow itself
  // should react to a submitting/error state here. The caller reads the
  // Result directly, the same way ProfileCubit.updateProfile() is used
  // from MyAccountPage.
  Future<Result<void>> deleteAccount() => _repository.deleteAccount();
}
