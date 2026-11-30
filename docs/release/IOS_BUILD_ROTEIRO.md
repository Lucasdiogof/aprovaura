# Roteiro iOS (Aprovaura 1.3.0+12)

Pre-requisitos (Mac): Xcode atual, CocoaPods, Flutter da mesma versao do projeto, conta Apple Developer (Team `HALJMW29DC`) logada no Xcode, `env.json` de producao (copie do PC; nunca commitar).

Estado do projeto (conferido por analise estatica, sem macOS): Bundle ID `com.lucasdiogof.aprovaura`; versao/build vem do pubspec (`CFBundleShortVersionString=$(FLUTTER_BUILD_NAME)`, `CFBundleVersion=$(FLUTTER_BUILD_NUMBER)`); deployment target 15.0; entitlement Sign in with Apple; esquema `com.lucasdiogof.aprovaura://login-callback` registrado; `PrivacyInfo.xcprivacy` presente e referenciado no projeto; Info.plist sem chaves de permissao (o app nao usa camera, microfone, fotos, localizacao nem contatos); `ITSAppUsesNonExemptEncryption=false`. `ios/Podfile` nao esta versionado: `flutter pub get` / `flutter build ios` o gera no Mac.

## Comandos
1. `git pull && flutter pub get`
2. `bash tool/release/ios_build.sh` (faz `pod install`, `flutter build ipa --release --obfuscate --split-debug-info=build/release-symbols-ios --export-options-plist=ios/ExportOptions.plist`). Guarde `build/release-symbols-ios/` junto do IPA.
3. Alternativa manual: `open ios/Runner.xcworkspace` > Product > Archive > Distribute App > App Store Connect > Upload.
4. Envio: Transporter (arrastar `build/ios/ipa/*.ipa`) ou `xcrun altool --upload-app -f <ipa> -t ios --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>` (chave `.p8` de App Store Connect > Users and Access > Integrations; fica em `~/.appstoreconnect/private_keys/`).
5. TestFlight: aguardar o processamento (e-mail), preencher "Export Compliance" (ja declarado no Info.plist), adicionar testadores internos e testar login Google/Apple, paywall e exclusao de conta.
6. App Store: criar versao 1.3.0 em App Store Connect, escolher o build 12, preencher "O que ha de novo", vincular assinaturas (primeira assinatura exige versao nova), enviar para revisao.

## Observacoes
- O build number (12) precisa ser maior que o ultimo enviado para a versao 1.3.0; como 1.3.0 e uma versao nova, qualquer numero serve, mas mantemos 12 para alinhar com o Android. Se o Transporter recusar por duplicidade, aumente o `+N` no pubspec.
- Login Apple no iOS usa o fluxo nativo; Services ID, chave e segredos no Supabase seguem em `docs/AUTH_SOCIAL_HOMOLOGACAO.md`.
- Opcional: workflow `.github/workflows/ios-build.yml` (manual, so compila sem assinatura; gratis em repo publico). Assinar no CI exige certificado de distribuicao, perfil e chave App Store Connect como secrets; nao configurado.
