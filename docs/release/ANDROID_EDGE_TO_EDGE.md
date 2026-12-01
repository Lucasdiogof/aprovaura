# Android 15+ edge-to-edge: origem do aviso do Play, decisao e evidencias (01/12/2026)

## Origem real do aviso (evidencia executada)
Analise do `1.3.0+12-final-98079ca/app-release.apk` (dexdump + mapping.txt). `minSdk 24`, `targetSdk 36`, `compileSdk 36` (aapt2). As unicas referencias a APIs de barras do sistema no dex:

| Classe (via mapping.txt) | API | Protecao |
|---|---|---|
| `io.flutter.embedding.android.FlutterActivity.onCreate` | `Window.setStatusBarColor` | so executa com `SDK_INT < 35` |
| `io.flutter.plugin.platform.PlatformPlugin` (SystemChrome) | `setStatusBarColor`, `setNavigationBarColor`, `setNavigationBarDividerColor` (via outline R8) | so com `SDK_INT < 35` |
| `androidx.core.view.WindowCompat` (Api30/Api35Impl) | `setDecorFitsSystemWindows` | caminho Api35 proprio |
| outline R8 / androidx | `set*ContrastEnforced` | nao depreciadas |

Nenhuma classe do app (`com.lucasdiogof.aprovaura`) nem plugin de terceiros chama essas APIs. As chamadas sao do embedding do Flutter, ja protegidas por `SDK_INT < 35`; o Play sinaliza por varredura estatica do codigo, nao por execucao. Logo o aviso "APIs descontinuadas" vem do engine Flutter 3.47 e nao e corrigivel no codigo do app; deve sumir quando o Flutter remover essas chamadas (atualizacao do SDK). O texto "pode nao ser apresentada ate as extremidades" nao foi lido no Play Console (nao acessado): inferido como a mesma varredura / atividades de bibliotecas.

## Avaliacao do commit `1027644` (MainActivity com `enableEdgeToEdge()`)
Evidencia: `flutter build apk --debug` FALHA com essa versao (`ComponentActivity.enableEdgeToEdge ... receiver type mismatch`): `FlutterActivity` do Flutter 3.47 nao e `ComponentActivity`. Alem disso o app ja fica edge-to-edge no Android 15+ (target 36) sem codigo nativo. **Decisao: REVERTER** (feito: `class MainActivity : FlutterActivity()`); o build debug volta a compilar.

## Validacao no emulador
Disponivel: emulator-5554, **Android 17 (API 37)**, 1080x2400. NAO ha imagem API 35 instalada; API 37 aplica edge-to-edge obrigatorio (igual ou mais estrito que o 35) com target 36, entao e proxy valido, mas nao e o API 35 literal.

Executado (debug com `env.json`, sessao ja logada; capturas em `docs/release/evidencias_edge_to_edge/`): Inicio escuro (01), Perfil escuro (02), Praticar escuro (03), Praticar claro (04), Perfil claro (05), Minha conta (06), teclado aberto (07).
Resultado: conteudo desenha atras da barra de status; icones de status corretos nos dois temas; barra inferior respeita a area do indicador de gesto; teclado nao cobre o campo focado; nada cortado. Nenhuma regressao, nenhuma correcao de SafeArea necessaria.

Nao executado (inferido): cadastro/login de conta nova, paywall (conta com beneficio administrativo), dialogos/bottom sheets, paisagem, recorte/notch, navegacao por 3 botoes, API 35 literal, Android < 15.

## Rodada 2 (01/12/2026, branch feat/1.3.1-flutter, debug com env.json, emulator-5554, Android 17/API 37)
Build `flutter build apk --debug` ok com a nova dependencia `age-signals:0.0.6` e o `MethodChannel` em `MainActivity` (sem `enableEdgeToEdge()`). Instalado por cima (`install -r`, sessao mantida). Capturas em `docs/release/evidencias_edge_to_edge/`:
- 10: Inicio claro na 1.3.1; 11: Inicio escuro; 12: **paisagem** escuro (conteudo sob a barra de status, barra inferior de navegacao do app respeita o indicador, nada cortado; a lista rola); 13/14: **navegacao por 3 botoes** (overlay `navbar.threebutton`), Perfil claro: a barra do app fica acima dos 3 botoes, sem sobreposicao; icones de status legiveis. Gestos restaurados depois.
- Sem regressao e sem correcao de SafeArea necessaria. Sem crash no logcat (`AndroidRuntime:E` vazio).
Nao executado nesta rodada (limitacao): cadastro/login de conta nova e paywall (a unica sessao do emulador e a conta real do dono, com beneficio administrativo; nao criei contas nem usei credenciais), dialogos/bottom sheets novos (cartao de acompanhamento exige professor vinculado), teclado (ja evidenciado na rodada 1), **API 35 literal** (nao ha AVD API 35; so existem Beard_Tablet, JF_Phone, JF_Tablet, Jano_Phone, Medium_Phone, sem confirmar a versao), Android < 15, recorte/notch, Play Age Signals com sinal real (o Play do AVD nao devolve). O Flutter nao foi atualizado.
