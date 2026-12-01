> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Age Signals (Google Play) e Declared Age Range (Apple) no AprovaAura 1.3.1

Pesquisa em fontes oficiais em **01/12/2026**. Não é parecer jurídico; o desenvolvedor responde pelo cumprimento.

## Fontes
- Play Age Signals (visão geral/termos): https://developer.android.com/google/play/age-signals/overview
- Requisição, respostas e API: `.../age-signals/request-age-signals`, `.../use-age-signals-api`, `.../understand-age-signals-responses`
- Proteções por região no Play: https://developer.android.com/distribute/age-appropriate-experiences/regional-protections
- Artefato: `com.google.android.play:age-signals` (Google Maven; última versão **0.0.6**, publicada 19/11/2026; dependências play-services-basement/tasks e core-common)
- Apple Declared Age Range: https://developer.apple.com/documentation/declaredagerange (iOS/iPadOS/macOS **26.0**+)
- Apple, requisitos por região: https://developer.apple.com/news/?id=f5zj08ey (24/02/2026)

## Aplicabilidade ao AprovaAura
| Item | Google Play | Apple |
|---|---|---|
| Status da API | **beta** | API e "Significant Update Action" em beta |
| Brasil (Digital ECA) | Retorno **obrigatório** de faixa etária "a partir de **janeiro/2027**" (Play); antes disso, só se o usuário/responsável optar por compartilhar | Desde 24/02/2026 a App Store bloqueia download de apps 18+ por quem não é adulto confirmado; o app pode usar a API para obter a categoria de idade (compartilhada se o usuário/responsável concordar) |
| Outros | Califórnia: jan/2027; Texas: Play verifica idade; global: opcional pelo usuário | Utah 06/05/2026, Louisiana 01/07/2026 (fora do foco do app, distribuído no Brasil) |
| Versão mínima | Android 6.0 (API 23); o app tem minSdk 24 | iOS 26.0 (o app tem alvo 15.0: chamada protegida por `#available`) |
| Faixas | padrão 0-12, 13-15, 16-17, 18+ (personalizável no Play Console, até 3 idades) | portões pedidos pelo app (usamos 13, 16, 18); o sistema pode sobrepor com faixas exigidas por lei |
| "Indisponível" | usuário não compartilhou, app não instalado pelo Play, Play Store antiga, erro de rede: `NOT_SHARED`/falha | `declinedSharing`, erro (`notAvailable`, `invalidRequest`, `declinedOnboarding`, `invalidAccount`, `network`) ou iOS < 26 |
| Consentimento | O Play mostra o próprio prompt (se "Perguntar antes de compartilhar"); responsável decide no Family Link | O sistema mostra a folha de consentimento; responsável decide no Compartilhamento Familiar |
| Termos | Só para adequar conteúdo/experiência conforme a lei; **proibido** publicidade, marketing, perfilagem, analytics; só o app solicitante usa o dado | Idem em espírito (privacidade); a resposta só dá faixa, não a data |

Não foi inventado nenhum requisito: a obrigatoriedade no Brasil para o Play é a informada pela página oficial acima ("starting January 2027"); a data exata do dia não é publicada na página consultada.

## O que foi implementado
- **Dart** (`lib/features/age/data/platform_age_signal.dart`): `PlatformAgeSignalSource` (MethodChannel `aprovaura/age_signals`), só Android/iOS (nunca web), timeout de 15 s; qualquer indisponibilidade, erro ou "não compartilhado" vira `null`, que **nunca bloqueia**.
- **Android** (`MainActivity.kt` + dependência `age-signals:0.0.6`): `requestAgeSignalsAccess` (o Play mostra o consentimento) e, se `SHARED`, `checkAgeSignals`. Não usa Play Integrity nem `installId`/aprovação de mudança significativa (não aplicável: o app não é publicado como supervisionado).
- **iOS** (`AppDelegate.swift`): `AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in:)` sob `#if canImport(DeclaredAgeRange)` e `#available(iOS 26.0, *)`; `upperBound` da Apple é exclusivo e é convertido para inclusivo.
- **Uso (complemento, não substituição)**: na tela de data de nascimento (`AgeCubit.saveBirthDate`), se a loja informa uma faixa e a data declarada faz a pessoa **mais velha** que o teto da faixa, o app mostra um aviso para conferir a data; ao confirmar de novo, a data declarada é salva normalmente. Declarar-se mais novo que a loja não gera aviso (lado conservador). A faixa **não é enviada ao servidor, não é guardada e não decide acesso**: a decisão de menor continua do servidor, pela data/autorização. Isso mantém o uso restrito à adequação da experiência (termos do Play).

## Limitações e pendências
- **iOS não compilado nem testado**: não há Mac/Xcode neste ambiente. O Swift foi escrito pela documentação oficial; validar no primeiro build do Xcode 26. Para a chamada funcionar é preciso habilitar a capability **"Declared Age Range"** no target Runner (Xcode > Signing & Capabilities), que adiciona o entitlement `com.apple.developer.declared-age-range` e exige o App ID com a capability. **Não foi adicionada ao `Runner.entitlements`** de propósito, para não quebrar a assinatura/provisioning do build atual; sem ela a chamada falha e cai em "indisponível".
- Android: compila (`flutter build apk --debug` ok com a dependência). Na emulação, o Play Store do AVD não devolve sinal real (a chamada cai em "indisponível"); o comportamento com sinal real só pode ser visto num aparelho/AVD com Play atualizado e a conta com compartilhamento ativo. `FakeAgeSignalsManager` existe na biblioteca, mas não foi ligado ao app.
- Atualizar o Data Safety/Privacy: o app **lê** a faixa etária da loja apenas no dispositivo e não a coleta nem a compartilha; revisar com o jurídico antes de declarar.
- Na faixa "mais velho que a loja" o aviso é uma única conferência, não uma barreira. Se o jurídico quiser tratar a faixa da loja como mais forte que a autodeclaração (bloquear/pedir responsável), é decisão a tomar e exige regra no servidor.
- A API é beta: acompanhar mudanças de nomes/versões e a data exata de obrigatoriedade no Brasil.
