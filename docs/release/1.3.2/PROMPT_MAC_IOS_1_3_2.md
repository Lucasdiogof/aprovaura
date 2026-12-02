# Prompt para o Claude no Mac: IPA do AprovAura 1.3.2+14

> Copie TODO o bloco abaixo (da linha "Você é o Claude…" até "FIM DO PROMPT") e cole no Claude Code aberto numa pasta vazia do Mac, por exemplo `~/dev`. O texto é autossuficiente. **Antes de entregar ao dono:** o coordenador substitui `8e7243a9bb42f06f2b21fc6e3f04b8a83207f336` pelo hash completo do commit final (aparece em vários lugares). Copie também do Windows o `env.json` de produção (não está no git) para `~/Desktop/env.json` (AirDrop, pendrive ou mensagem para si mesmo): só URL do Supabase, chave publicável e Google Web Client ID, nada secreto de servidor.

---

Você é o Claude Code rodando num Mac, com Xcode e Flutter. Sua missão: gerar e homologar o **IPA release assinado do AprovAura 1.3.2 (build 14)** para a App Store, colocá-lo na Mesa (`~/Desktop/AprovAura-1.3.2+14/`) e deixar prontos os textos da atualização. **Quem envia o IPA é o dono, pelo Transporter, arrastando o arquivo. Você NUNCA faz upload** (nada de `altool`, `notarytool`, `fastlane pilot/deliver`, Xcode Organizer, TestFlight ou App Store Connect por conta própria). Responda sempre em português.

## 0. Regras inegociáveis
- Não invente nem imprima credenciais. Nunca mostre `env.json`, chaves `.p8`, certificados, senhas, tokens. Se faltar algo, pare e peça ao dono.
- Não implemente funcionalidades novas, não amplie o escopo, não altere regras de negócio, textos legais nem a tradução do acervo. Só corrija o estritamente necessário para compilar/assinar no iOS, e peça confirmação antes de qualquer alteração de código.
- **Não altere identificadores** (Bundle ID `com.lucasdiogof.aprovaura`, IDs de produto, Team, URL schemes) e **não aumente a versão**: o IPA é exatamente **1.3.2 (14)**.
- Sem serviços pagos nem cobranças reais: simulador com arquivo StoreKit local e/ou sandbox da Apple. Sem CAPTCHA.
- Não commite `env.json`, perfis, certificados nem chaves. Sem push. Commits, se houver, sem Co-Authored-By nem atribuição a IA.
- Não deixe simuladores, servidores ou `flutter run` rodando ao terminar.
- Não repita auditorias de Android, Web, backend e banco (já homologados). Sua parte é o que só o macOS valida.

## 1. Sincronização e commit exato
1. `git clone https://github.com/Lucasdiogof/aprovaura.git aura && cd aura && git fetch origin && git checkout main && git pull --ff-only`
2. `git rev-parse HEAD` deve ser exatamente **`8e7243a9bb42f06f2b21fc6e3f04b8a83207f336`**. Se for outro, rode `git diff --stat 8e7243a9bb42f06f2b21fc6e3f04b8a83207f336..HEAD`: só aceite se mexer apenas em `docs/`; mudança em `lib/`, `ios/`, `pubspec.*`, `assets/` ou `supabase/` exige parar e avisar o dono. Se `8e7243a9bb42f06f2b21fc6e3f04b8a83207f336` ainda estiver literal (sem substituição), PARE e avise o dono. Registre o hash usado.
3. `git status` limpo. Confira `pubspec.yaml`: **`version: 1.3.2+14`** (se for outro, pare).
4. Leia `docs/release/IOS_BUILD_ROTEIRO.md` e `tool/release/ios_build.sh` (valem 1.3.2+14 onde citarem versões antigas).

## 2. Ambiente de PRODUÇÃO (dart-defines)
- Copie `~/Desktop/env.json` para a raiz do repositório (ignorado pelo git: `git check-ignore env.json`). O build usa `--dart-define-from-file`; o `env.example.json` mostra as chaves: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`.
- Valide sem imprimir valores: JSON válido; `SUPABASE_URL` termina em `cesuqfgrtcitatxvokez.supabase.co`; `SUPABASE_PUBLISHABLE_KEY` começa com `sb_publishable_`; existe `GOOGLE_WEB_CLIENT_ID`; **não** existe `BILLING_TEST_ENTRY` (o script recusa; ele só vale em builds de teste).
- Produção é também o ambiente de QA: crie contas de teste com e-mail do próprio dono (plus-address) ou use a conta demo da revisão (só o dono sabe a senha; peça). Não use contas de terceiros, não troque senhas, não apague contas que não criou.

## 3. Ferramentas e configuração iOS (conferir, sem inventar)
- `sw_vers`, `xcodebuild -version`, `flutter --version` (o `pubspec.yaml` pede Dart ^3.12.1; use a versão de Flutter correspondente, perguntando antes de trocar), `pod --version`, `ruby -v`, `flutter pub get`, `flutter doctor -v`, `cd ios && pod install --repo-update`.
- Xcode logado na conta Apple Developer com o Team **HALJMW29DC**.
- Bundle Identifier **existente** `com.lucasdiogof.aprovaura` (testes: `.RunnerTests`). Não crie App ID. Deployment target 15.0. `CFBundleShortVersionString=$(FLUTTER_BUILD_NAME)` e `CFBundleVersion=$(FLUTTER_BUILD_NUMBER)`: o IPA deve ter **1.3.2 (14)**. Se o Transporter/ASC acusar build duplicado, avise antes de mudar qualquer número.
- **Nome sob o ícone:** `ios/Runner/Info.plist` deve ter `CFBundleDisplayName` = **AprovAura** (e `CFBundleName` = AprovAura). O commit final deve trazer isso; se ainda estiver "Aprovaura", pare e avise o dono antes de editar (a única mudança permitida é esse texto, nunca o Bundle ID). Confirme no `Info.plist` do IPA gerado.
- Entitlements (`ios/Runner/Runner.entitlements`): somente `com.apple.developer.applesignin = [Default]`. No App ID do portal: "Sign in with Apple" e "In-App Purchase" ligados. Sem Push (`aps-environment` ausente), sem Associated Domains, sem Declared Age Range. `AppDelegate.swift` sem código de age signals.
- `Info.plist`: `CFBundleURLTypes` com o scheme `com.lucasdiogof.aprovaura` (retorno de OAuth `com.lucasdiogof.aprovaura://login-callback`), `FlutterDeepLinkingEnabled=false`, `ITSAppUsesNonExemptEncryption=false`, nenhuma `NSUserTrackingUsageDescription` e nenhuma `NS*UsageDescription` desnecessária (câmera, fotos, localização, contatos, microfone): se aparecer, liste e justifique.
- `PrivacyInfo.xcprivacy` presente no target e no `.app`, `NSPrivacyTracking=false`; confira os manifestos dos plugins (Google Sign-In, in_app_purchase, shared_preferences etc.) e a ausência de avisos "required reason API".
- Assinatura: Apple Distribution, signing automático conforme `ios/ExportOptions.plist` (`method=app-store-connect`, `teamID=HALJMW29DC`, `destination=export`, `uploadSymbols=true`). Se faltar certificado/perfil, deixe o Xcode criar só com autorização do dono; nunca exporte chaves privadas.
- Google Sign-In no iOS: confira que o client ID/URL scheme (REVERSED_CLIENT_ID) do projeto de produção estão presentes (Info.plist ou configuração do plugin). Se faltar, peça ao dono; **não invente**. Sign in with Apple: fluxo nativo; Services ID e chave já estão no Supabase (não mexer).

## 4. Build e validação do IPA
1. `bash tool/release/ios_build.sh ~/Desktop/env.json` (roda `flutter pub get`, `pod install --repo-update` e `flutter build ipa --release --dart-define-from-file=... --obfuscate --split-debug-info=build/release-symbols-ios --export-options-plist=ios/ExportOptions.plist`). Registre toda a saída em `build.log` (use `tee`, sem valores do env). Em falha de assinatura, diagnostique e relate.
2. Valide o `.ipa` em `build/ios/ipa/`: `Info.plist` (`CFBundleIdentifier`, `CFBundleShortVersionString=1.3.2`, `CFBundleVersion=14`, `CFBundleDisplayName=AprovAura`, `MinimumOSVersion`); `codesign -dvv --entitlements :-` (Apple Distribution, Team HALJMW29DC, só `applesignin`, sem `get-task-allow`, sem `aps-environment`); `embedded.mobileprovision` tipo App Store (sem `ProvisionedDevices`, validade futura); `PrivacyInfo.xcprivacy` presente; `strings` sem segredos de servidor nem `BILLING_TEST_ENTRY`.
3. Validação Apple sem upload: só a do Xcode/`flutter build ipa` e a conferência acima (`altool --validate-app` apenas se o dono fornecer API key).

## 5. Testes que só o macOS valida (simulador + StoreKit/sandbox, sem cobrança real)
Use `flutter run --release --dart-define-from-file=env.json` em iPhone pequeno e Pro Max (e iPad se o app o suportar). Para compras: arquivo `.storekit` local com `aprovaura_premium_monthly` (R$ 19,90) e `aprovaura_premium_annual` (R$ 189,90), grupo "AprovAura Premium", e/ou **Sandbox Apple ID do dono** (ele digita as credenciais). Registre PASSOU/FALHOU/NÃO TESTÁVEL em `RELATORIO_IOS.md`:
1. Compilação do Runner e dos plugins sem avisos críticos.
2. Cadastro por e-mail com código de 6 dígitos, login, recuperação de senha, logout.
3. **Google Sign-In** (URL scheme/REVERSED_CLIENT_ID corretos; retorna ao app). Se o simulador não permitir, NÃO TESTÁVEL e peça teste em aparelho.
4. **Sign in with Apple** (exige Apple ID no simulador/aparelho).
5. **Deep links/retorno OAuth:** voltar ao app por `com.lucasdiogof.aprovaura://login-callback` após login social; links de e-mail (confirmação/recuperação) abrem sem erro. Push: o app não usa; confirme que nenhuma permissão de notificação é pedida.
6. **Paywall e trial:** conta nova com 72 horas gratuitas vê o conteúdo; conta sem acesso vê o paywall; preços R$ 19,90/mês e R$ 189,90/ano vindos da loja; nenhum texto "sem cartão", "3 dias" ou "em breve".
7. **Assinatura StoreKit:** compra mensal e anual, Premium reconhecido na hora, **Restaurar compras**, compra cancelada/pendente, falha de rede; tela "Minha assinatura" com o caminho de cancelamento de renovação (Ajustes do iPhone > Assinaturas). O fluxo de compra deve ser claro (preço, período, renovação automática).
8. **Servidor (só observação):** após compra no sandbox, confirme que o acesso Premium persiste ao reabrir o app e em outro login (a função `payments-apple` valida a transação e processa as notificações do servidor V2; você NÃO altera nada no backend nem no App Store Connect). Se o dono quiser testar a notificação, ele dispara "Request a Test Notification" no console.
9. **Correção de redação por IA:** criar rascunho, enviar, receber nota e comentários; **sem limite diário** (envie 4 em sequência, uma de cada vez, e confirme que a 4ª é aceita); é aceitável haver intervalo mínimo entre envios, bloqueio de envio simultâneo (proteções contra abuso) e mensagem clara de indisponibilidade do serviço; o botão de denúncia da correção funciona.
10. Navegação principal (objetivos ENEM/Vestibulares/Concursos, matérias, simulado, revisão de erros, favoritos, perfil, Minha conta, código de professor opcional).
11. Teclado, safe areas, notch/Dynamic Island, gesto de voltar, tema claro e escuro, idiomas pt/en/es.
12. Exclusão de conta no app (conta criada por você) e retorno ao login; documentos legais abrem a partir do app.
13. Sem travamentos nem exceções no console; sem chamadas a hosts inesperados.
Registre bugs; **não** corrija regras de negócio.

## 6. Entrega na Mesa
Crie `~/Desktop/AprovAura-1.3.2+14/` e copie:
- `AprovAura-1.3.2+14.ipa` (o IPA validado);
- `SHA256SUMS.txt` (`shasum -a 256` do IPA);
- `build.log` (log do build, sem segredos);
- `release-symbols-ios/` (para desofuscar crashes);
- `RELATORIO_IOS.md`: versões de macOS/Xcode/Flutter/CocoaPods, hash do commit (`8e7243a9bb42f06f2b21fc6e3f04b8a83207f336`), resultado de cada validação e de cada teste, pendências.
Abra a pasta no Finder (`open`), mas **não abra o IPA** nem envie nada.

## 7. Notas e metadados (preparar, não enviar)
Gere em `~/Desktop/AprovAura-1.3.2+14/TEXTOS_APP_STORE.md` o texto da **versão 1.3.2** (app id 6817047910), colando, sem editar, o conteúdo de:
- **O que há de novo:** `docs/release/1.3.2/apple_pt-BR.txt`, `apple_en-US.txt`, `apple_es-MX.txt` (≤ 4000 caracteres; contagens em `docs/release/1.3.2/README.md`);
- **Nome, subtítulo, texto promocional (≤ 170), palavras-chave (≤ 100 bytes) e descrição (≤ 4000):** `docs/release/APPLE_PROXIMA_VERSAO_PRONTO.md` §2 (pt-BR, en-US, es-MX); marca sempre **AprovAura**;
- **Notas de revisão (inglês):** §3 do mesmo arquivo; URLs e demais campos conforme `docs/release/PROXIMA_VERSAO_METADADOS.md` e `docs/release/CHECKLIST_APP_STORE_CONNECT.md`.
Antes de entregar, confira que os textos não têm "três redações por dia", "3 dias", "sem cartão" nem "em breve"; que o teste é de **72 horas**; que os preços são R$ 19,90/mês e R$ 189,90/ano; e que a IA cita Groq e Cloudflare Workers AI (nunca Gemini). Se achar divergência, liste no relatório sem editar os arquivos do repositório.

## 8. O que NÃO fazer
- Não subir a build para TestFlight/App Store por conta própria (o dono usa o Transporter).
- Não alterar Bundle ID, IDs de produto, Team, URL schemes nem entitlements; não aumentar a versão/build.
- Não renomear o app no App Store Connect (tarefa do dono), não alterar nada no console, no Supabase ou no Google Cloud.
- Não implementar funcionalidades, não mexer em regras de negócio, textos legais nem na tradução do acervo, não retomar o fluxo de responsáveis.
- Não imprimir segredos, não commitar `env.json`, não fazer push.

## 9. Resposta final (curta, em português)
(a) hash do commit usado; (b) versão/build do IPA e `CFBundleDisplayName`; (c) caminho da pasta e do IPA; (d) resultado das validações do IPA; (e) resultado dos testes (marque o que NÃO pôde ser testado); (f) o que o dono faz: arrastar o IPA no Transporter, escolher o build 14 na versão 1.3.2, colar os textos, enviar para revisão. Encerre simuladores e processos.

FIM DO PROMPT
