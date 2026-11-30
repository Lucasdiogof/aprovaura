import 'dart:convert';
import 'dart:math';

import 'package:aura/core/config/env_config.dart';
import 'package:aura/features/auth/domain/entities/social_auth.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Nonce de uso único: o texto puro vai ao Supabase, o SHA-256 vai à Apple.
/// O token devolvido só é aceito se o hash do nonce estiver dentro dele.
({String raw, String hashed}) newNonce([Random? random]) {
  final r = random ?? Random.secure();
  final raw = base64UrlEncode(
    List<int>.generate(32, (_) => r.nextInt(256)),
  ).replaceAll('=', '');
  return (raw: raw, hashed: sha256.convert(utf8.encode(raw)).toString());
}

/// Escolhe e executa o fluxo de cada provedor em cada plataforma:
///  - Apple no iOS/macOS: nativo (nonce + signInWithIdToken);
///  - Google no Android: nativo (Credential Manager + signInWithIdToken), se houver o client ID Web;
///  - demais casos (web, Apple no Android, Google no iOS): OAuth no navegador com PKCE.
/// Nenhum segredo vive aqui: client secrets ficam só no painel do Supabase.
class SocialSignIn {
  SocialSignIn(this._client);

  final SupabaseClient _client;

  static const callbackScheme = 'com.lucasdiogof.aprovaura';
  static const mobileRedirect = '$callbackScheme://login-callback';
  bool _googleReady = false;

  bool get _isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  bool get _googleNative =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      EnvConfig.googleWebClientId.isNotEmpty;

  /// Na web volta para a origem do app (precisa estar em Authentication > URL Configuration).
  String get _redirect => kIsWeb ? '${Uri.base.origin}/' : mobileRedirect;

  Future<SocialOutcome> signIn(SocialProvider provider) => switch (provider) {
    SocialProvider.apple when _isApplePlatform => _appleNative(),
    SocialProvider.google when _googleNative => _googleAndroid(),
    _ => _browser(provider),
  };

  /// Vincula o provedor à conta JÁ logada (mesmo user id): caminho oficial do Supabase
  /// para e-mails diferentes (ex.: "Ocultar meu e-mail" da Apple). Sempre via navegador.
  Future<SocialOutcome> link(SocialProvider provider) async {
    final launched = await _client.auth.linkIdentity(
      _provider(provider),
      redirectTo: _redirect,
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: _query(provider),
    );
    return launched ? SocialOutcome.awaitingBrowser : SocialOutcome.cancelled;
  }

  /// Entrega ao servidor o que permite REVOGAR o token da Apple ao excluir a conta (exigência da App Store).
  /// Nativo: authorization_code (o servidor troca; o client secret nunca vem ao app). OAuth: refresh token da
  /// sessão logo após o login. Falha silenciosa: nunca bloqueia o login (sem token a exclusão segue sem revogar).
  Future<void> storeAppleToken({
    required String client,
    String? code,
    String? refreshToken,
  }) async {
    if (code == null && refreshToken == null) return;
    try {
      await _client.functions.invoke(
        'apple-token-store',
        body: {
          'client': client,
          'authorization_code': ?code,
          'refresh_token': ?refreshToken,
        },
      );
    } catch (_) {}
  }

  OAuthProvider _provider(SocialProvider p) =>
      p == SocialProvider.google ? OAuthProvider.google : OAuthProvider.apple;

  Map<String, String>? _query(SocialProvider p) =>
      p == SocialProvider.google ? {'prompt': 'select_account'} : null;

  Future<SocialOutcome> _browser(SocialProvider provider) async {
    final launched = await _client.auth.signInWithOAuth(
      _provider(provider),
      redirectTo: _redirect,
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: _query(provider),
    );
    return launched ? SocialOutcome.awaitingBrowser : SocialOutcome.cancelled;
  }

  Future<SocialOutcome> _appleNative() async {
    final nonce = newNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce.hashed,
      );
      final idToken = credential.identityToken;
      if (idToken == null) throw const AuthException('apple_no_identity_token');
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: nonce.raw,
      );
      await storeAppleToken(client: 'native', code: credential.authorizationCode);
      // A Apple só entrega o nome na PRIMEIRA autorização: guarda agora ou nunca.
      final given = credential.givenName, family = credential.familyName;
      final full = [
        given,
        family,
      ].whereType<String>().where((e) => e.trim().isNotEmpty).join(' ');
      if (full.isNotEmpty) {
        try {
          await _client.auth.updateUser(
            UserAttributes(data: {'full_name': full}),
          );
        } catch (_) {} // o nome é só conveniência de pré-preenchimento
      }
      return SocialOutcome.signedIn;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return SocialOutcome.cancelled;
      }
      rethrow;
    }
  }

  Future<SocialOutcome> _googleAndroid() async {
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          serverClientId: EnvConfig.googleWebClientId,
        );
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthException('google_no_id_token');
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      return SocialOutcome.signedIn;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return SocialOutcome.cancelled;
      }
      rethrow;
    }
  }
}
