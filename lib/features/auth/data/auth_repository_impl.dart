import 'dart:async';
import 'package:aura/core/attribution/campaign_attribution.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/core/sync/pending_sync_queue.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/auth/data/auth_error_messages.dart';
import 'package:aura/features/auth/data/pending_signup_store.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/auth/domain/entities/legal_document.dart';
import 'package:aura/features/auth/domain/entities/public_app_config.dart';
import 'package:aura/features/auth/domain/entities/pending_signup.dart';
import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:aura/features/auth/data/social_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:get_it/get_it.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._client, [
    this._cache,
    this._queue,
    SocialSignIn? social,
  ]) : _social = social ?? SocialSignIn(_client);

  final SocialSignIn _social;

  /// Rota do portal pedida antes do login social (a web recarrega a página no retorno).
  static const oauthNextKey = 'oauth_next_v1';

  // Personal cached data (progress bars) must not outlive the session.
  final OfflineCache? _cache;

  // Answers kept on the device while offline. Sent before signing out when
  // possible; whatever is left stays under this account's id only.
  final PendingSyncQueue? _queue;

  final SupabaseClient _client;
  final _pending = PendingSignupStore();

  String get _langCode => switch (GetIt.instance.isRegistered<LocaleCubit>()
      ? GetIt.instance<LocaleCubit>().state
      : AppLanguage.portuguese) {
    AppLanguage.portuguese => 'pt',
    AppLanguage.english => 'en',
    AppLanguage.spanish => 'es',
  };

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) return Error(AuthFailure());
      return Success(_toAppUser(user));
    } on AuthException catch (e) {
      if (classifyAuthError(e) == AuthErrorKind.emailNotConfirmed) {
        // Resumes the confirmation: the screen sends a fresh code.
        final known = await _pending.read();
        if (known == null || known.email != email) {
          await _pending.save(PendingSignup(email: email));
        }
        return Error(
          AuthFailure(_pendingConfirmationMessage(), false, false, false, true),
        );
      }
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<AppUser>> signUp({
    required String email,
    required String password,
    required String name,
    required String username,
    String? referralPartnerId,
    Map<String, String> legalAccept = const {},
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        // Read by the on_auth_user_created_claim_username trigger, which
        // writes the profile in the same transaction as the account. The
        // rest stays in user_metadata until the e-mail is confirmed, when
        // the server links the teacher and records the legal acceptance.
        data: {
          'name': name,
          'username': username,
          'lang': _langCode,
          'referral_partner_id': ?referralPartnerId,
          if (legalAccept.isNotEmpty) 'legal_accept': legalAccept,
        },
      );
      final user = response.user;
      if (user == null) return Error(AuthFailure());
      unawaited(campaignAttribution?.event('signup'));
      if (response.session == null) {
        await _pending.save(
          PendingSignup(
            email: email,
            name: name,
            username: username,
            referralPartnerId: referralPartnerId,
            legalAccept: legalAccept,
          ),
        );
        return Error(
          AuthFailure(_pendingConfirmationMessage(), false, false, false, true),
        );
      }
      return Success(_toAppUser(user));
    } on AuthException catch (e) {
      // The trigger refusing the username aborts the sign-up, and Supabase
      // Auth reports any such database error with one generic message. Ask
      // the database again: if the name is taken now, that was the reason.
      if (classifyAuthError(e) == AuthErrorKind.unknown &&
          await _isUsernameTakenNow(username)) {
        return Error(
          AuthFailure(UsernameTakenFailure().message, false, false, true),
        );
      }
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> verifySignupCode({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: code,
      );
      if (response.session == null) return Error(AuthFailure());
      await _pending.clear();
      return const Success(null);
    } on AuthException catch (e) {
      final kind = classifyAuthError(e);
      return Error(
        AuthFailure(
          authErrorMessage(
            kind == AuthErrorKind.network || kind == AuthErrorKind.rateLimited
                ? kind
                : AuthErrorKind.invalidCode,
          ),
        ),
      );
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> resendSignupCode({required String email}) async {
    try {
      await _client.auth.resend(type: OtpType.signup, email: email);
      return const Success(null);
    } on AuthException catch (e) {
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> discardUnconfirmedSignup({
    required String email,
    required String password,
  }) async {
    try {
      final done = await _client.rpc<bool>(
        'discard_unconfirmed_signup',
        params: {'p_email': email, 'p_password': password},
      );
      if (!done) return Error(AuthFailure());
      return const Success(null);
    } on AuthException catch (e) {
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<PublicAppConfig?> publicConfig() async {
    try {
      final raw = await _client
          .rpc<dynamic>('get_public_app_config')
          .timeout(const Duration(seconds: 8));
      final json = raw as Map;
      final legal = json['legal'];
      return PublicAppConfig(
        enforced: json['enforced'] == true,
        trialHours: (json['trial_hours'] as num?)?.toInt() ?? 72,
        legal: [
          if (legal is List)
            for (final d in legal)
              LegalDocument(
                kind: (d as Map)['kind'] as String,
                version: d['version'] as String,
                url: d['url'] as String,
              ),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PendingSignup?> pendingSignup() => _pending.read();

  @override
  Future<void> clearPendingSignup() => _pending.clear();

  Future<bool> _isUsernameTakenNow(String username) async {
    try {
      final available = await _client.rpc<bool>(
        'is_username_available',
        params: {'p_username': username},
      );
      return !available;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    try {
      // The recovery email carries a 6-digit code ({{ .Token }}), not a
      // link: no redirectTo, no deep link, no PKCE round trip between
      // devices. The code is typed back into the app (verifyRecoveryCode).
      await _client.auth.resetPasswordForEmail(email);
      return const Success(null);
    } on AuthException catch (e) {
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    try {
      await _client.auth.verifyOTP(
        type: OtpType.recovery,
        email: email,
        token: code,
      );
      return const Success(null);
    } on AuthException catch (e) {
      final kind = classifyAuthError(e);
      // Anything the server refuses here that isn't connectivity or rate
      // limiting is the code itself being wrong or expired.
      return Error(
        AuthFailure(
          authErrorMessage(
            kind == AuthErrorKind.network || kind == AuthErrorKind.rateLimited
                ? kind
                : AuthErrorKind.invalidCode,
          ),
        ),
      );
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> verifyRecoveryToken({required String tokenHash}) async {
    try {
      await _client.auth.verifyOTP(
        type: OtpType.recovery,
        tokenHash: tokenHash,
      );
      return const Success(null);
    } on AuthException catch (e) {
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> updatePassword({required String newPassword}) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      return const Success(null);
    } on AuthException catch (e) {
      return Error(_failureFrom(e));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _queue?.flush().timeout(const Duration(seconds: 5));
    } catch (_) {}
    await _cache?.clearUserData();
    await _cache?.clearProtectedContent();
    await _client.auth.signOut();
  }

  @override
  Future<Result<void>> deleteAccount() async {
    final deletingUid = _client.auth.currentUser?.id;
    try {
      // Only throws on a non-2xx response (see FunctionException below) --
      // reaching the next line means the server already deleted the
      // account. No user_id is ever sent: the Edge Function resolves it
      // from this same call's JWT.
      await _client.functions.invoke('delete-account');
      await _queue?.clearForCurrentUser();
      if (deletingUid != null) {
        if (GetIt.instance.isRegistered<SharedPreferences>()) {
          await FlashcardOfflineStore(
            GetIt.instance<SharedPreferences>(),
            deletingUid,
          ).deleteAccountData();
        } else {
          await _cache?.clearFlashcardJournal(deletingUid);
        }
      }
      await _cache?.clearUserData();
      await _cache?.clearProtectedContent();
      await _client.auth.signOut();
      return const Success(null);
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['error'] as String? : null;
      return Error(ServerFailure(message));
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  @override
  Future<Result<SocialOutcome>> signInWithSocial(
    SocialProvider provider, {
    String? next,
  }) async {
    try {
      if (GetIt.instance.isRegistered<SharedPreferences>()) {
        final prefs = GetIt.instance<SharedPreferences>();
        // Um destino deixado por uma tentativa cancelada não vale para o login de agora.
        await (next == null
            ? prefs.remove(oauthNextKey)
            : prefs.setString(oauthNextKey, next));
      }
      return Success(await _social.signIn(provider));
    } on AuthException catch (e) {
      return Error(_socialFailure(e));
    } catch (_) {
      return Error(AuthFailure(_socialMessage()));
    }
  }

  @override
  Future<AppUser?> waitForBrowserSignIn({
    Duration timeout = const Duration(minutes: 2),
  }) async {
    if (_client.auth.currentUser != null) {
      return _toAppUser(_client.auth.currentUser!);
    }
    try {
      final change = await _client.auth.onAuthStateChange
          .firstWhere(
            (c) => c.event == AuthChangeEvent.signedIn && c.session != null,
          )
          .timeout(timeout);
      return _toAppUser(change.session!.user);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> prepareSocialAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      final identities = user.identities ?? const <UserIdentity>[];
      // Login/vínculo Apple pelo navegador: o refresh token só existe na sessão recém-criada.
      final appleRt = _client.auth.currentSession?.providerRefreshToken;
      if (appleRt != null && identities.any((i) => i.provider == 'apple')) {
        await _social.storeAppleToken(client: 'web', refreshToken: appleRt);
      }
      // Cadastro (nome, usuário, faixa etária, termos, professor) é decidido pelo servidor: ver completeSocialSignup.
    } catch (_) {
      // Nunca derruba o login: o servidor segue barrando o conteúdo de cadastro incompleto.
    }
  }

  @override
  Future<Result<void>> completeSocialSignup({
    required String name,
    required String username,
    required Map<String, String> legalAccept,
    String? referralPartnerId,
  }) async {
    try {
      await _client.rpc<dynamic>(
        'complete_social_signup',
        params: {
          'p_name': name,
          'p_username': username,
          'p_legal': legalAccept,
          'p_referral_partner': referralPartnerId,
          'p_language': _langCode,
        },
      );
      unawaited(campaignAttribution?.event('signup'));
      return const Success(null);
    } on PostgrestException catch (e) {
      if (e.code == '23505') return Error(UsernameTakenFailure());
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  String? get suggestedDisplayName {
    final meta = _client.auth.currentUser?.userMetadata;
    for (final key in const ['full_name', 'name']) {
      final v = meta?[key];
      if (v is String && v.trim().isNotEmpty) {
        final t = v.trim();
        return t.length > 80 ? t.substring(0, 80) : t;
      }
    }
    return null;
  }

  @override
  bool get hasSocialIdentity =>
      linkedProviders.any((p) => p == 'google' || p == 'apple');

  @override
  List<String> get linkedProviders =>
      (_client.auth.currentUser?.identities ?? const <UserIdentity>[])
          .map((i) => i.provider)
          .toList();

  /// Senha própria: contas e-mail/senha têm identidade 'email'; conta Google/Apple só ganha senha por aqui
  /// (updateUser do Supabase, MESMO user.id) e o marcador password_set (dica de interface, nunca autoriza nada).
  @override
  bool get hasPassword {
    final u = _client.auth.currentUser;
    if (u == null) return false;
    return linkedProviders.contains('email') ||
        u.userMetadata?['password_set'] == true;
  }

  @override
  Future<Result<void>> sendReauthenticationCode() async {
    try {
      await _client.auth.reauthenticate();
      return const Success(null);
    } on AuthException catch (e) {
      final kind = classifyAuthError(e);
      return Error(
        AuthFailure(
          kind == AuthErrorKind.network || kind == AuthErrorKind.rateLimited
              ? authErrorMessage(kind)
              : ServerFailure().message,
        ),
      );
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> setPasswordWithCode({
    required String newPassword,
    required String code,
  }) async {
    try {
      await _client.auth.updateUser(
        UserAttributes(
          password: newPassword,
          nonce: code.trim(),
          data: const {'password_set': true},
        ),
      );
      return const Success(null);
    } on AuthException catch (e) {
      final kind = classifyAuthError(e);
      // Sem rede/limite: texto padrão. Senão devolve o código do GoTrue (reauthentication_not_valid, same_password,
      // weak_password...) para a tela traduzir.
      return Error(
        AuthFailure(
          kind == AuthErrorKind.network || kind == AuthErrorKind.rateLimited
              ? authErrorMessage(kind)
              : (e.code ?? 'error'),
        ),
      );
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  AuthFailure _socialFailure(AuthException e) {
    final kind = classifyAuthError(e);
    return AuthFailure(
      kind == AuthErrorKind.network || kind == AuthErrorKind.rateLimited
          ? authErrorMessage(kind)
          : _socialMessage(),
    );
  }

  String _socialMessage() {
    final language = GetIt.instance.isRegistered<LocaleCubit>()
        ? GetIt.instance<LocaleCubit>().state
        : AppLanguage.portuguese;
    return switch (language) {
      AppLanguage.portuguese =>
        'Não foi possível entrar com o provedor escolhido. Se você já tem conta com este e-mail, entre com e-mail e senha e confirme o e-mail antes de conectar.',
      AppLanguage.english =>
        'Could not sign in with the chosen provider. If you already have an account with this email, sign in with email and password and confirm your email before connecting.',
      AppLanguage.spanish =>
        'No se pudo entrar con el proveedor elegido. Si ya tienes una cuenta con este correo, entra con correo y contraseña y confirma el correo antes de conectar.',
    };
  }

  AppUser _toAppUser(User user) =>
      AppUser(id: user.id, email: user.email ?? '');

  AuthFailure _failureFrom(AuthException e) {
    final kind = classifyAuthError(e);
    return AuthFailure(
      authErrorMessage(kind),
      kind == AuthErrorKind.invalidCredentials,
      kind == AuthErrorKind.emailTaken,
    );
  }

  String _pendingConfirmationMessage() {
    final language = GetIt.instance.isRegistered<LocaleCubit>()
        ? GetIt.instance<LocaleCubit>().state
        : AppLanguage.portuguese;
    return switch (language) {
      AppLanguage.portuguese =>
        'Conta criada. Confirme seu e-mail antes de entrar.',
      AppLanguage.english =>
        'Account created. Please confirm your email before signing in.',
      AppLanguage.spanish =>
        'Cuenta creada. Confirma tu correo electrónico antes de entrar.',
    };
  }
}
