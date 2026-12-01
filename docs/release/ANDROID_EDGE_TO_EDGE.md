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
