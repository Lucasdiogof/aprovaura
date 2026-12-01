# Prompt para o Claude no Mac: IPA do AprovaAura 1.3.1+13

> Copie TODO o bloco abaixo (da linha "Você é o Claude…" até "FIM DO PROMPT") e cole no Claude Code aberto numa pasta vazia do Mac, por exemplo `~/dev`. O texto é autossuficiente. Antes, copie do Windows o arquivo `env.json` de produção (não está no git) para `~/Desktop/env.json` (AirDrop, pendrive ou mensagem para si mesmo). Ele tem a URL do Supabase, a chave publicável e o Google Web Client ID: nada secreto de servidor.

---

Você é o Claude Code rodando num Mac, com Xcode e Flutter. Sua missão: gerar e homologar o **IPA release assinado do AprovaAura 1.3.1 (build 13)** para a App Store, colocá-lo na Mesa (`~/Desktop/AprovaAura-1.3.1+13/`) e preparar o texto da atualização no App Store Connect. **Quem envia o IPA é o dono, pelo Transporter, arrastando o arquivo. Você NUNCA faz upload** (nada de `altool`, `xcrun notarytool`, `fastlane pilot/deliver`, nem envio pelo Xcode Organizer). Responda sempre em português.

## 0. Regras inegociáveis
- Não invente nem imprima credenciais. Nunca mostre conteúdo de `env.json`, chaves `.p8`, certificados, senhas, tokens. Se faltar algo, pare e peça ao dono.
- Não implemente funcionalidades novas, não amplie o escopo, não altere regras de negócio, textos legais nem a tradução do acervo de questões. Só corrija o estritamente necessário para compilar/assinar no iOS, e peça confirmação antes de qualquer alteração de código.
- Sem serviços pagos. Sem cobranças reais: use somente simulador com arquivo StoreKit local e/ou sandbox da Apple. Sem CAPTCHA.
- Não commite `env.json`, perfis, certificados nem chaves. Não faça push sem o dono pedir. Commits, se houver, sem linha Co-Authored-By nem atribuição a IA.
- Não deixe processos auxiliares (simuladores, servidores, `flutter run`) rodando ao terminar.
- Não repita auditorias já concluídas: Android, Web, backend e banco já foram homologados no Windows. Sua parte é o que só o macOS valida.

## 1. Projeto e sincronização
- Repositório: `https://github.com/Lucasdiogof/aprovaura.git` (o dono precisa estar autenticado no `gh`/Keychain; se o clone falhar, peça ao dono).
- Branch: `main`. Commit final do código do app (build Android 1.3.1+13 já enviado ao Google Play): `dd191f197f2091bbb8732037b74b68c4959d5fda`.
- Passos:
  1. `git clone https://github.com/Lucasdiogof/aprovaura.git aura && cd aura && git checkout main && git pull --ff-only`
  2. `git rev-parse HEAD` deve ser `dd191f197f2091bbb8732037b74b68c4959d5fda`. Se o HEAD for posterior, rode `git diff --stat dd191f197f2091bbb8732037b74b68c4959d5fda..HEAD`: só é aceitável se mexer apenas em `docs/`. Qualquer mudança em `lib/`, `ios/`, `pubspec.*`, `assets/` ou `supabase/` exige parar e avisar o dono. Permaneça em `main` e registre o hash exato usado no relatório.
  3. `git status` limpo. Confirme em `pubspec.yaml`: `version: 1.3.1+13`.
  4. Se existir `docs/release/IOS_BUILD_ROTEIRO.md` e `tool/release/ios_build.sh`, leia-os (o roteiro cita 1.3.0+12; vale 1.3.1+13).
- Copie `~/Desktop/env.json` para a raiz do repositório (ignorado pelo git; confirme com `git check-ignore env.json`). Valide sem imprimir valores: JSON válido; `SUPABASE_URL` termina em `cesuqfgrtcitatxvokez.supabase.co`; `SUPABASE_PUBLISHABLE_KEY` começa com `sb_publishable_`; existe `GOOGLE_WEB_CLIENT_ID`; **não** existe `BILLING_TEST_ENTRY` (o script de build recusa).

## 2. Ferramentas
- Versões: `sw_vers`, `xcodebuild -version`, `flutter --version` (compare com `environment` do `pubspec.yaml` e use a mesma versão de Flutter do projeto, via FVM/`flutter downgrade`/canal conforme o caso, perguntando antes de trocar), `pod --version`, `ruby -v`.
- Xcode logado na conta Apple Developer com acesso ao Team **HALJMW29DC**. Xcode e iOS SDK recentes o bastante para o requisito de upload atual da Apple; se o Transporter/ASC recusar o SDK, avise.
- `flutter pub get`, `flutter doctor -v` (resolva o que for do iOS/CocoaPods).
- `cd ios && pod install --repo-update` (se houver conflito de versão de pods/Ruby, resolva sem alterar dependências do app além do estritamente necessário e registre).

## 3. Configuração iOS a conferir (sem inventar nada)
- Bundle Identifier **existente**: `com.lucasdiogof.aprovaura` (target Runner). Não crie outro App ID. Testes: `com.lucasdiogof.aprovaura.RunnerTests`.
- Team: `HALJMW29DC`. Deployment target 15.0. Versão/build vêm do Flutter (`CFBundleShortVersionString=$(FLUTTER_BUILD_NAME)`, `CFBundleVersion=$(FLUTTER_BUILD_NUMBER)`): o IPA final deve ter **1.3.1 (13)**. O build 12 já foi usado na 1.3.0; o 13 deve ser novo no App Store Connect (se o Transporter acusar duplicidade, avise o dono antes de mudar o número).
- Entitlements (`ios/Runner/Runner.entitlements`): somente `com.apple.developer.applesignin = [Default]`. A capability "Sign in with Apple" deve estar ligada no App ID do portal Apple Developer. **Não** deve haver Declared Age Range, Push, Associated Domains ou outras capabilities a mais. Confirme também a capability "In-App Purchase" no App ID (necessária para StoreKit).
- `ios/Runner/AppDelegate.swift`: sem código de Declared Age Range / age signals (foi removido na simplificação; se existir, pare e avise).
- `ios/Runner/PrivacyInfo.xcprivacy`: presente no target e copiado no bundle; **sem** `NSPrivacyCollectedDataTypeOtherDataTypes`; sem tracking (`NSPrivacyTracking=false`). Depois de gerar o IPA, confirme que o arquivo está dentro do `.app` e que os SDKs/plugins relevantes (Google Sign-In, in_app_purchase, shared_preferences, etc.) trazem seus próprios manifestos de privacidade e que não surgem avisos de "required reason API".
- `Info.plist`: URL scheme do Google Sign-In (reversed client ID), `ITSAppUsesNonExemptEncryption=false`, sem permissões de câmera/fotos/localização/contatos/microfone/tracking desnecessárias (o app não usa). Se aparecer alguma `NS*UsageDescription`, liste e justifique. Nenhuma `NSUserTrackingUsageDescription` (sem ATT).
- Assinatura: distribuição (Apple Distribution) com **signing automático** como em `ios/ExportOptions.plist` (`method=app-store-connect`, `teamID=HALJMW29DC`, `destination=export`, `uploadSymbols=true`). Se não houver certificado de distribuição/perfil válidos, deixe o Xcode criá-los se o dono autorizar; nunca baixe nem exporte chaves privadas sem pedir. Não crie novo Bundle ID.
- Login Google no iOS: confira que o `GIDClientID`/URL scheme correspondem ao projeto de produção (peça ao dono o client ID iOS caso falte; **não** invente). Login Apple: fluxo nativo; Services ID e chave já configurados no Supabase (não mexer).

## 4. Backend de produção (apenas para testes; não altere)
- Supabase `cesuqfgrtcitatxvokez` (produção = ambiente de QA). O app envia o cabeçalho `x-aura-client`; o servidor exige Premium (72 h de teste para conta nova, depois assinatura R$ 19,90/mês ou R$ 189,90/ano), com correção de redação por IA limitada a 3 por dia.
- Contas de teste: crie contas novas com e-mail do próprio dono (plus-address) ou use a conta demo da revisão do App Store Connect (credenciais só o dono tem; peça). **Não use a conta da professora Margarete nem altere a senha de nenhuma conta existente.** Não apague contas que não criou.
- Produtos StoreKit: `aprovaura_premium_monthly` (R$ 19,90) e `aprovaura_premium_annual` (R$ 189,90), grupo "AprovaAura Premium" (já aprovados na Apple).

## 5. Build e validação do IPA
1. `bash tool/release/ios_build.sh ~/Desktop/env.json` (ou o `env.json` da raiz). Ele roda `flutter pub get`, `pod install --repo-update` e `flutter build ipa --release --obfuscate --split-debug-info=build/release-symbols-ios --export-options-plist=ios/ExportOptions.plist`. Se falhar por assinatura, diagnostique (certificado, perfil, Team, capability) e relate.
2. Resultado esperado: `build/ios/ipa/*.ipa`. Valide:
   - `unzip -p <ipa> 'Payload/*.app/Info.plist' > /tmp/i.plist` e leia `CFBundleIdentifier`, `CFBundleShortVersionString=1.3.1`, `CFBundleVersion=13`, `MinimumOSVersion`.
   - `codesign -dvv --entitlements :- Payload/Runner.app` (extraído): identidade "Apple Distribution", Team HALJMW29DC, entitlements só com `applesignin`; `get-task-allow` ausente/falso; `aps-environment` ausente.
   - `embedded.mobileprovision`: tipo App Store (sem `ProvisionedDevices`), Team e Bundle ID corretos, validade futura.
   - `PrivacyInfo.xcprivacy` presente no app e nos frameworks que o exigem.
   - Strings: `strings` no binário **não** deve conter segredos de servidor (apenas URL do Supabase e chave publicável são esperadas). Confirme ausência de `BILLING_TEST_ENTRY`.
   - Validação Apple local, sem upload: `xcrun altool --validate-app` só se o dono fornecer API key; caso contrário, apenas a validação do próprio Xcode/`flutter build ipa` e a conferência acima.
3. Copie para `~/Desktop/AprovaAura-1.3.1+13/`: o `.ipa` (nome `AprovaAura-1.3.1+13.ipa`), `SHA256SUMS.txt` (`shasum -a 256`), a pasta `release-symbols-ios/` (necessária para desofuscar crashes) e um `RELATORIO_IOS.md` com versões de Xcode/Flutter/CocoaPods, hash do commit, resultado de cada validação e pendências. Abra a pasta no Finder (`open`), mas **não abra o IPA** nem envie nada.

## 6. Testes que só o macOS valida (simulador iPhone + sandbox, sem cobranças reais)
Use `flutter run --release --dart-define-from-file=env.json` num simulador (iPhone pequeno, p.ex. SE/mini, e um Pro Max; mais um iPad se o app declarar iPad) e, para compras, o ambiente StoreKit de teste (arquivo `.storekit` local com os dois produtos) e/ou sandbox da Apple com um Sandbox Apple ID **do dono** (o dono digita as credenciais; você não as vê). Registre em `RELATORIO_IOS.md` PASSOU/FALHOU/NÃO TESTÁVEL por item:
1. Compilação Swift/Objective-C do Runner e dos plugins, sem avisos críticos.
2. Cadastro por e-mail e confirmação por código de 6 dígitos; login por e-mail; recuperação de senha; logout.
3. Google Sign-In (se o simulador/ID iOS permitirem; senão marque NÃO TESTÁVEL no simulador e peça teste em aparelho).
4. Sign in with Apple (precisa de Apple ID logado no simulador/aparelho).
5. Paywall: conta nova com 72 h de teste vê conteúdo; conta sem acesso vê o paywall; preços exibidos R$ 19,90/mês e R$ 189,90/ano vindos da loja; textos sem a expressão "sem cartão".
6. StoreKit: compra mensal e anual (teste/sandbox), reconhecimento imediato do Premium, **Restaurar compras**, compra cancelada/pendente, falha de rede. Sem cobrança real.
7. Correção de redação por IA: criar rascunho, enviar, receber nota/comentários; limite de 3 por dia (a 4ª recusa com mensagem clara); botão de **denúncia** da correção funciona.
8. Navegação principal (objetivo ENEM/Vestibulares/Concursos, matérias, simulado, revisão de erros, favoritos, perfil, Minha conta, código de professor parceiro opcional).
9. Teclado: campos de login, cadastro, redação e busca não ficam cobertos; botão de enviar acessível; safe areas e Dynamic Island/notch; rotação (se suportada); gesto de voltar.
10. Tema claro e escuro; idiomas português, inglês e espanhol (troca de idioma sem reiniciar quebra algum texto?).
11. Exclusão de conta no app (use uma conta criada por você) e retorno à tela de login.
12. Documentos legais (Política, Termos, exclusão de dados) abrem a partir do app e das telas de cadastro/assinatura.
13. Sem travamentos nem exceções no console; sem chamadas a hosts inesperados.
Registre bugs encontrados; **não** corrija regras de negócio. Correções mínimas de compilação/assinatura só com aprovação do dono.

## 7. Capturas reais para a App Store (se a Apple exigir novas)
Tire capturas no simulador seguindo `docs/release/ROTEIRO_SCREENSHOTS.md` (leia primeiro; use as telas ali listadas): iPhone 6,9" (ex.: 16/17 Pro Max) e 6,5"/6,7" se pedido, iPad 13" se o app o suportar. Use conta de teste, idioma pt-BR (e en-US/es se quiser localizar), sem dados pessoais. Salve em `~/Desktop/AprovaAura-1.3.1+13/capturas/<tamanho>/<idioma>/NN_nome.png`. Capturas do Android ou da Web **não** servem para a Apple.

## 8. App Store Connect (preparar, não enviar; o dono cola/envia)
Gere em `~/Desktop/AprovaAura-1.3.1+13/TEXTOS_APP_STORE.md` o texto pronto para a **versão 1.3.1** (app id 6817047910; a 1.3.0 está "Pronto para distribuição"), baseado em `docs/release/APPLE_PROXIMA_VERSAO_PRONTO.md` (copiar-colar completo em pt-BR, en-US e es-MX: nome, subtítulo, texto promocional, palavras-chave, descrição) e `docs/release/PROXIMA_VERSAO_METADADOS.md`:
- **O que há de novo na 1.3.1**
  - pt-BR: "Melhorias de estabilidade e desempenho. Correção de redação por IA com opção de denunciar correções incorretas. Ajustes no acompanhamento pelo professor."
  - en-US: "Stability and performance improvements. AI essay marking, with a way to report incorrect corrections. Teacher monitoring adjustments."
  - es-MX: "Mejoras de estabilidad y rendimiento. Corrección de redacciones con IA, con opción de denunciar correcciones incorrectas. Ajustes en el acompañamiento del profesor."
- Descrições e texto promocional: **remover** qualquer "sem cartão"/"no card needed"/"sin tarjeta" e "3 dias" (o correto é teste de **72 horas** a partir da confirmação do e-mail, depois assinatura). Preços sempre R$ 19,90/mês e R$ 189,90/ano (nunca R$ 190,00). Mencionar correção por IA com até 3 por dia.
- URLs: Política `https://lucksrei.com/projects/aura/privacy/`; Termos `https://lucksrei.com/projects/aura/terms/`; Suporte `https://lucksrei.com/projects/aura/support/`; Marketing `https://lucksrei.com/projects/aura/`; **Opções de privacidade do usuário** `https://lucksrei.com/projects/aura/data-deletion/`. Contato: marketing@lucksrei.com. Verifique que respondem 200 com `curl -sI`.
- Categoria Educação. Classificação etária: manter o resultado atual (13+ global; Brasil 12), mas responder o novo questionário (Shared Location = Não; Dating/Relationships = Não) **até 12/01/2027**; não declarar controle parental nem verificação de idade (Parental Controls = Não; Age Assurance = Não). Não afirmar nas lojas que todos os usuários são adultos.
- App Privacy: conferir que continua igual à tabela de `docs/release/INFORMACOES_PRIVACIDADE.md` (ID de usuário, nome, e-mail, histórico de compras, suporte ao cliente, outros conteúdos do usuário, interações com o produto; todos vinculados, para funcionalidade; sem rastreamento). Se o app mudou algo que exija ajuste, liste (não altere).
- Informações de revisão: a conta demo já existe no App Store Connect (só o dono vê a senha; **não troque**). Notas de revisão: explicar teste de 72 h, assinaturas mensal/anual, correção por IA (3/dia) e denúncia, login com Apple/Google/e-mail, exclusão de conta no app, conta demo com Premium de cortesia; remova menção a sandbox se o dono já tiver desligado o sandbox (pergunte).
- Declarações: criptografia (já `ITSAppUsesNonExemptEncryption=false`), anúncios (não), tracking (não), conteúdo de IA (a correção por IA apenas devolve nota estimada/comentários).
- China continental/outros prazos Apple: só se distribuir na China (informe o dono).

## 9. Entrega final
Ao terminar, responda ao dono em português, curto: (a) hash do commit usado; (b) versão/build do IPA; (c) caminho do IPA e da pasta; (d) resultado das validações do IPA; (e) resultado dos testes do simulador/sandbox, marcando o que NÃO pôde ser testado; (f) o que o dono precisa fazer: arrastar o IPA no Transporter, escolher o build 13 na versão 1.3.1, colar os textos, responder o questionário etário, anexar capturas, enviar para revisão. Encerre simuladores e processos.

FIM DO PROMPT
