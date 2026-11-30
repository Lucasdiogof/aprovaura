/// Provedores de "Continuar com...". O login por e-mail/senha segue existindo.
enum SocialProvider { google, apple }

/// Apple só aparece quando o provedor está ATIVO no Supabase (hoje desligado; homologação do Google primeiro).
/// Ativar: build com --dart-define=APPLE_SIGNIN=true depois de ligar o provedor no servidor.
const bool kAppleSignInEnabled = bool.fromEnvironment(
  'APPLE_SIGNIN',
  defaultValue: true,
);

/// O que aconteceu ao pedir um login social.
enum SocialOutcome {
  /// Sessão aberta (fluxo nativo): o chamador já pode seguir.
  signedIn,

  /// O navegador foi aberto (OAuth/PKCE); a sessão chega depois pelo retorno
  /// (deep link no celular, redirecionamento na web).
  awaitingBrowser,

  /// A pessoa fechou a janela do provedor: nada a mostrar, nada fica travado.
  cancelled,
}
