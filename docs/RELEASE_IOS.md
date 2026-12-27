# Gerar a versão iOS (1.9.0+29) no Mac

A versão vem do `pubspec.yaml` (`version: 1.9.0+29`); o Runner usa `$(FLUTTER_BUILD_NAME)` e `$(FLUTTER_BUILD_NUMBER)`, então não há número a editar no Xcode.

1. `git fetch && git checkout main && git pull`
2. `flutter pub get && cd ios && pod install --repo-update && cd ..`
3. `flutter build ipa --release --dart-define-from-file=env.json` (o `env.json` não é versionado; copie do cofre/mesma fonte do Android)
4. Enviar o `.ipa` pelo Transporter ou `xcrun altool`/Xcode Organizer. Conferir versão 1.9.0 e build 29.

Compatibilidade com o banco: o app envia `x-aura-client: 1` e `x-aura-options-max: 5`; nada de migration pendente para esta versão (ver `docs/OPERACAO_ASAS_50K_ENCERRAMENTO.md`).
O workflow `ios-build.yml` é só manual (`workflow_dispatch`); não use sem autorização (franquia de Actions).
