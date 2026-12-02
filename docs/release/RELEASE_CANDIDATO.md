# Release candidato Aprovaura 1.3.0 (build 12)

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

## Artefatos DEFINITIVOS (30/11/2026, commit `98079ca`)
Pasta: `C:\Users\lucas\aura-release\1.3.0+12-final-98079ca\` (inclui `mapping.txt` e `symbols/`). A pasta `1.3.0+12-PRELIMINAR-NAO-USAR` é o build preliminar SEM o cabeçalho `x-aura-client`: não enviar. As seções abaixo descrevem esse build preliminar.

| Arquivo | versionCode / versionName | SHA-256 |
|---|---|---|
| `app-release.aab` (64,7 MB) | 12 / 1.3.0 | `a3b02b3b7d58defcbbcdf373eb32bf47efd18c3f414d84d82c772b5e8f40dceb` |
| `app-release.apk` (67,7 MB) | 12 / 1.3.0 | `c7bc7551e2816fd1b1cdf2b89a3e269006d23f0296c2753d10d1ce63b49e0795` |

Verificado: `apksigner` (CN=Lucas Diogo, O=Aprovaura; SHA-1 de upload `D7:E8:E8:66:...:D3:36`), `jarsigner -verify` = jar verified, `aapt2 badging` = versionCode 12, string `x-aura-client` presente no `libapp.so`. Play (API, 30/11): produção em 11, bundles enviados 4/7/8/10/11; 12 livre.

Gerado em 30/11/2026 a partir do commit-base `a00a49f` + arvore de trabalho (havia alteracoes de outros agentes ainda nao commitadas em conteudo/i18n e possivelmente em access/paywall/payments; o AAB reflete a arvore no momento do build). Rebuildar depois que os demais agentes terminarem, se for publicar.

## 1. Versoes (consultadas na Google Play Developer API com a conta de servico do cofre)
| Item | Valor |
|---|---|
| Play, producao | versionCode 11 (1.2.0), status `completed`; trilhas alpha/beta/internal vazias |
| Bundles ja enviados ao Play | 4, 7, 8, 10, 11 |
| Nova versao | `1.3.0+12` (pubspec) = versionName 1.3.0, versionCode 12 (> 11) |
| iOS publicado | NAO CONFIRMADO: nao ha chave App Store Connect no cofre (so a chave Sign in with Apple). Docs dizem que o app ja esta na App Store. 1.3.0 e versao nova, entao CFBundleVersion 12 e valido; se o Transporter recusar, aumente o `+N` |

## 2. Artefatos
Copia duravel em `C:\Users\lucas\aura-release\1.3.0+12\`; originais em `build/app/outputs/`.

| Arquivo | SHA-256 |
|---|---|
| `app-release.aab` (64,7 MB) | `b95a32e5a363ede99225b822e25c8379f65abda04a981a26e466302cb402550e` |
| `app-release.apk` (67,7 MB, teste) | `326bb3b31d6109ed03cde9b228f8282184a2f0f9e6abb1f7e2b164429bb5e221` |

**Atualização 30/11/2026 (consolidação dos documentos de publicação):** a cópia durável acima (18:39) foi gerada ANTES do commit `98079ca` (política de apps antigos) e **não contém** o cabeçalho `x-aura-client` (conferido: a string não existe em `base/lib/arm64-v8a/libapp.so`). Se fosse publicada, essa 1.3.0 seria tratada pelo servidor como app antigo: com `legacy_client_policy='allow'` ficaria aberta mesmo com o modelo ligado (sem paywall), e com `'block'` levaria 402 sem saber mostrar o paywall. **Não enviar essa cópia.** O AAB em `build/app/outputs/bundle/release/app-release.aab` (19:07, SHA-256 `a3b02b3b7d58defcbbcdf373eb32bf47efd18c3f414d84d82c772b5e8f40dceb`) contém `x-aura-client` e `versionName 1.3.0`; a assinatura e o versionCode desse arquivo NÃO foram conferidos nesta consolidação (sem `jarsigner` no PATH). Recomendado: rebuildar com o comando abaixo a partir do commit final, conferir assinatura/versionCode e substituir a cópia durável e os hashes desta tabela.
Modelo comercial nesta versão: gratuito (`enforcement_enabled=false`; provedores de pagamento de produção desligados). Ver INSTRUCOES_REVISORES §4 e FLAGS_E_COMPATIBILIDADE §3.

Comando: `flutter build appbundle --release --dart-define-from-file=env.json --obfuscate --split-debug-info=build/release-symbols` (idem `apk`). `BILLING_TEST_ENTRY` nao definido (false); `APPLE_SIGNIN` no padrao (true; Apple e Google estao ativos no Supabase de producao).
Mapping R8: `mapping.txt` (copiado junto). Simbolos Dart: pasta `symbols/` (arm, arm64, x64), necessarios para desofuscar stack traces. O Flutter nao gera "native debug symbols" para o Play.

## 3. Assinatura
- APK: `apksigner verify` OK (esquema v2). AAB: `jarsigner -verify` OK. Certificado `CN=Lucas Diogo, O=Aprovaura, C=BR` (chave de UPLOAD; o build falha sem keystore, nunca usa chave de debug).
- Upload SHA-1 `D7:E8:E8:66:58:F9:3C:3A:80:28:3F:4C:EB:52:3F:C5:C1:03:D3:36` (igual ao cofre `oauth-android-upload-sha1`)
- Upload SHA-256 `A5:04:83:91:14:E1:74:4F:B9:7A:AB:9B:D8:A7:C8:96:42:C2:46:BD:02:2D:3B:DE:49:AB:38:56:9F:A4:29:62`
- Play App Signing SHA-256 (via API `generatedApks` do versionCode 11): `1A:BB:95:D4:E7:15:EA:C5:69:3F:BF:42:0B:8B:11:2B:3F:80:F7:6C:B1:AE:D9:10:75:4C:0A:1A:8A:80:EF:C6`
- Play App Signing SHA-1 (cofre `oauth-android-play-sha1`): `30:79:53:64:4A:CA:47:9B:2E:BC:57:92:05:13:21:C0:C9:A0:65:5D`; legado (`oauth-android-play-legacy-sha1`): `63:AE:D9:73:E0:BB:21:05:5C:D7:99:D6:25:DF:BC:D6:7C:88:86:1E`; debug: `C7:72:6A:25:BD:9B:EB:4F:7C:4D:F2:A3:08:90:D0:34:C2:B3:17:50`.
- Clientes OAuth Android ja existem no cofre (upload, play, play-legacy, debug) mais o Web usado em `GOOGLE_WEB_CLIENT_ID`. Dono: conferir no Google Cloud Console que cada cliente Android tem o SHA-1 acima e o pacote `com.lucasdiogof.aprovaura`. Nao ha `google-services.json` (sem Firebase); o login Google nativo depende do client Web + clientes Android por SHA-1.

## 4. Auditoria
- Pacote/Bundle ID `com.lucasdiogof.aprovaura` (Android e iOS): OK.
- SDK: minSdk 24, target/compile 36 (atende o Play em 2026). AGP 9.3.1, NDK 28.2; `zipalign -P 16` passou no APK (paginas de 16 KB, Android 15+).
- Permissoes finais do APK: INTERNET (Supabase); `com.android.vending.BILLING` (assinaturas Play); ACCESS_NETWORK_STATE (plugin); USE_BIOMETRIC/USE_FINGERPRINT (vem do flutter_secure_storage, o app nao usa biometria; removivel com `tools:node="remove"` se o Play questionar); permissao interna AndroidX DYNAMIC_RECEIVER_NOT_EXPORTED. Nada de camera, midia, localizacao ou contatos.
- iOS: Info.plist sem usage descriptions (nenhuma API protegida usada); entitlement `applesignin`; `PrivacyInfo.xcprivacy` valido (plistlib) e ligado ao projeto; esquema `com.lucasdiogof.aprovaura://login-callback` no Info.plist e no AndroidManifest (OAuth PKCE; `flutter_deeplinking_enabled=false`). `ios/Podfile` nao versionado (gerado no Mac).
- Deep links: so esquema customizado; nao ha App Links/Universal Links, logo nao ha `assetlinks.json` nem `apple-app-site-association` (nao necessarios para o fluxo atual).
- Producao: o binario nao contem `127.0.0.1:8099`, `QA_ORIGIN`, `service_role` nem chave privada (o `sb_secret_` encontrado e so o prefixo de checagem do SDK supabase; `127.0.0.1` so no libflutter). `env.json` tem apenas URL, chave publicavel e Client ID Web.
- Icone adaptativo presente; splash Android via `LaunchTheme` (sem `values-v31`; no Android 12+ o sistema mostra o icone do app, aceitavel); iOS LaunchScreen com fundo #0B0F1A.
- Ofuscacao: `--obfuscate --split-debug-info` + R8 (mapping.txt gerado). O aviso do Flutter sobre DWARF e informativo.

## 5. Compatibilidade com o backend de producao
- Todas as RPCs chamadas literalmente em `lib/` (30) existem em producao; funcao `delete-account` usada; migrations do login social (`trial_identity_grants`, `apple_signin_tokens`) e `my_subject_activity` aplicadas (esta ultima ja tem fallback no app, commit 6e33e05). Nao analisei RPCs chamadas por nomes montados dinamicamente.
- `commercial_config`: `min_version_android/ios/web` = NULL (nenhum bloqueio de versao antiga), `enforcement_enabled=false`, `emergency_disable=false`, `email_verification_required=false`. Nenhum bloqueio introduzido.
- Auth de producao: Google e Apple habilitados, signup aberto, sem autoconfirm.

## 6. Migracao de dados locais
Chaves de SharedPreferences em uso: `theme_mode`, `app_language`, `intro_seen_v1`, `pending_signup_v1`, `pending_referral_code`, `oauth_next_v1`, `setup_pending_uid_v1`. A remocao das "materias em foco" nao deixou chave local (o dado e `profiles.interested_subjects` no servidor, ignorado). Teste novo `test/core/migration/legacy_prefs_test.dart` (passa): chaves legadas desconhecidas e valores invalidos nao quebram os cubits.

## 7. Pendencias do dono
1. Subir o AAB no Play Console (recomendado: trilha interna/fechada antes da producao) com notas de versao.
2. Conferir os SHA-1 acima nos clientes Android do Google Cloud.
3. iOS: precisa de um Mac (ou do workflow manual `ios-build.yml`, so compila sem assinatura) e do roteiro `docs/release/IOS_BUILD_ROTEIRO.md`; informar versao/build atual da App Store; criar chave App Store Connect (guardar no cofre) se quiser automatizar.
4. Rebuildar quando os outros agentes fecharem as mudancas de access/paywall/payments.
5. Commit local feito; nenhum push.
6. Usar o AAB com `x-aura-client` (ver §2, atualização de 30/11); a cópia em `C:/Users/lucas/aura-release/1.3.0+12/` está desatualizada.
7. iOS 1.3.0: enviar SEM assinaturas anexadas; a ativação comercial no iOS exige uma versão seguinte (ex.: 1.3.1) com o grupo e os produtos anexados (CHECKLIST_APP_STORE_CONNECT §6).
