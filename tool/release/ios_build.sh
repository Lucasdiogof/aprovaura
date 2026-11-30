#!/usr/bin/env bash
# Gera o IPA do Aprovaura (so roda em macOS com Xcode e a conta Apple Developer logada).
# Uso: bash tool/release/ios_build.sh [env.json]
# Saida: build/ios/ipa/*.ipa  +  build/release-symbols-ios/ (guardar; necessario para desofuscar crashes)
set -euo pipefail
cd "$(dirname "$0")/../.."
[ "$(uname)" = "Darwin" ] || { echo "Precisa de macOS (Xcode)."; exit 1; }
ENV_FILE="${1:-env.json}"
[ -f "$ENV_FILE" ] || { echo "Falta $ENV_FILE (copie de env.example.json)."; exit 1; }
grep -q '"BILLING_TEST_ENTRY"' "$ENV_FILE" && { echo "env.json nao pode ter BILLING_TEST_ENTRY em build de loja."; exit 1; }
flutter pub get
(cd ios && pod install --repo-update)
mkdir -p build/release-symbols-ios
flutter build ipa --release \
  --dart-define-from-file="$ENV_FILE" \
  --obfuscate --split-debug-info=build/release-symbols-ios \
  --export-options-plist=ios/ExportOptions.plist
ls -la build/ios/ipa/*.ipa
shasum -a 256 build/ios/ipa/*.ipa
echo "Proximo passo: Transporter (arrastar o .ipa) ou: xcrun altool --upload-app -f build/ios/ipa/*.ipa -t ios --apiKey <KEY_ID> --apiIssuer <ISSUER_ID>"
