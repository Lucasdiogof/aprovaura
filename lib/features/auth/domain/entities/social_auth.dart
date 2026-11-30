/// Provedores de "Continuar com...". O login por e-mail/senha segue existindo.
enum SocialProvider { google, apple }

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
