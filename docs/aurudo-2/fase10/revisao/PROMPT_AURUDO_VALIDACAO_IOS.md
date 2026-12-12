# Prompt: validar o Aurudo 2.0 no iOS (sessão do Claude no Mac)

> Cole este arquivo inteiro numa sessão do Claude Code no Mac. Ele é autossuficiente.

## Contexto

O AprovAura (Flutter) tem um mascote novo, o **Aurudo 2.0**, já **ligado por padrão na `main`**. Ele aparece nos resultados de bloco e nas conquistas; na web e com `--dart-define=AURUDO2=false` volta o Aurudo anterior. Ele é tocado como **WebP animado (480 px)** pelo `AurudoClipPlayer`, em Android e iOS. O H.264 com alfa empilhado saiu do app em 12/12, porque o `toImageSync` sobre a textura de vídeo derrubava o Android ao ir para o segundo plano. Foi testado no app real no emulador Android e **nunca rodou no iOS**. A sua tarefa é só **validar e reportar**:
- sem mudar o design;
- sem regerar clipes;
- sem merge, push, deploy ou publicação;
- sem mexer em autenticação, pagamentos, backend ou questões.

Não afirme que funciona no iOS sem ter visto rodar num aparelho.

## Recuperar o trabalho

- Repositório: o mesmo do AprovAura (remoto `origin`).
- Branch: `main` (integração definitiva em 12/12; use o topo).

```
git fetch origin main
git switch main
git pull --ff-only
flutter --version   # o PC usou Flutter 3.47.4 stable
flutter pub get
```

## Arquivos que importam

Tudo versionado. Não depende de arquivos temporários nem de modelos de IA.

- `lib/main_aurudo_fase9.dart`: ponto de entrada do laboratório, com telas reais e repositórios falsos, sem Supabase ou conta.
- `lib/features/aurudo_lab/aurudo_fase9_lab.dart`: o laboratório (Questões, Conquistas, Resultado 100%, Medição e o interruptor 2.0/atual).
- `lib/features/aurudo_character/`:
  - `aurudo2_flag.dart` (flag);
  - `presentation/aurudo_clip_player.dart` (player WebP, o do app);
  - `aurudo_character.dart` (escada de formatos: WebP → imagem estática → mascote anterior);
  - `presentation/aurudo_video_player.dart` (player H.264, só se o lab forçar);
  - `aurudo_catalog.dart`;
  - `aurudo2_scenes.dart`.
- `lib/assets/mascot/aurudo2_pilot/`: assets de produção.
  - `webp/`: idle, correct, comfort e celebrate em WebP animado 480 px (o que o app usa, ~12 MB);
  - `360/` e `480/`: os mesmos em `.mp4` (só laboratório);
  - `still.webp` e `manifest.json`.
- Conferência: `python3 tool/aurudo2/e/manifest.py check` (precisa de `ffprobe` só para o `write`).
- O player WebP usa só o decodificador de imagens do Flutter (`ui.ImageDescriptor`/`Codec`): sem `video_player`, sem textura, sem shader.

## Build isolado (não substituir o AprovAura do aparelho)

O projeto iOS **não tem flavors**: só o scheme `Runner` com Debug/Profile/Release, e o bundle id fixo `com.lucasdiogof.aprovaura` no `ios/Runner.xcodeproj/project.pbxproj` (3 configurações do Runner).

Para instalar ao lado do app oficial, troque **localmente, sem commitar**:

```
sed -i '' 's/PRODUCT_BUNDLE_IDENTIFIER = com.lucasdiogof.aprovaura;/PRODUCT_BUNDLE_IDENTIFIER = com.lucasdiogof.aprovaura.aurudolab;/' ios/Runner.xcodeproj/project.pbxproj
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Aurudo Lab" ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleURLTypes:0:CFBundleURLSchemes:0 com.lucasdiogof.aprovaura.aurudolab" ios/Runner/Info.plist
grep -c "com.lucasdiogof.aprovaura.aurudolab;" ios/Runner.xcodeproj/project.pbxproj   # espere 3
```

Depois:
1. No Xcode (`open ios/Runner.xcworkspace`), em Signing & Capabilities, escolha o time do Lucas, com assinatura automática, para o bundle id novo.
2. Rode com o iPhone conectado:

```
flutter run --profile -t lib/main_aurudo_fase9.dart -d <id do iPhone>
```

Depois do lab, valide também o **app real** (o mesmo bundle id trocado, para não sobrescrever o AprovAura instalado): `flutter run --profile --dart-define-from-file=env.json -d <id>`. O `env.json` não está no git: peça ao Lucas. Faça login com a conta dele e termine um bloco de questões. Confira:
- o resultado com erros;
- o de 100%, que deve comemorar;
- ir para o segundo plano no meio do gesto e voltar.

- O profile não roda no simulador. No simulador, use `flutter run -t lib/main_aurudo_fase9.dart` (debug) só para checagem funcional, nunca para desempenho.
- No Android, com o WebP, 20 interrupções no app real (segundo plano e bloqueio de tela, durante o gesto e durante a flutuação) não deram nenhum crash. No iOS, repita 10 vezes (Home e bloqueio) e reporte qualquer crash com o log do Xcode.
- Ao terminar: `git checkout -- ios/Runner.xcodeproj/project.pbxproj ios/Runner/Info.plist` (desfaz só a sua troca local).

## O que validar

| Área | Como | Critério |
|---|---|---|
| Player WebP | Abra Conquistas e troque os chips; abra Resultado 100% no app real | A comemoração começa logo ao abrir o resultado (não depois de um ciclo do repouso), toca até o fim, volta ao repouso e o Aurudo segue flutuando de leve |
| Cores e nitidez | Mesmos palcos | Cores vivas (iguais às do Android), sem serrilhado nem borrão no tamanho do resultado |
| Nenhum vídeo | Console do Xcode | Nenhum AVPlayer criado no app real |
| Transparência | Tema claro e escuro (Ajustes → Tela) | Nenhuma caixa ou borda preta em volta do Aurudo nos dois temas |
| Desempenho | Instruments: Time Profiler, Core Animation e Allocations com o resultado aberto (gesto + 30 s de repouso) | Quadros acima de 16,7 ms, CPU do decode do WebP e memória com o palco aberto (no emulador Android o app ficou em 184–190 MB PSS, estável) |
| Fallback | Localmente, renomeie `lib/assets/mascot/aurudo2_pilot/webp/celebrate.webp` e rode | A reação falha em silêncio e o Aurudo fica no repouso; com `webp/idle.webp` renomeado, o resultado mostra o mascote anterior. Desfaça depois. |
| Segundo plano | No meio de um gesto, vá para a Home e volte | O repouso volta a tocar, sem quadro preto |
| Movimento reduzido | Ajustes → Acessibilidade → Movimento → Reduzir | Nenhum gesto toca; o Aurudo fica parado no repouso |
| Áudio | Toque música no app Música e abra um resultado | A música não para (WebP não tem áudio) |
| Rollback | Interruptor 2.0 → atual | O Aurudo de hoje volta na hora |

## Testes automatizados (rodam no Mac também)

```
flutter test test/features/aurudo_character test/features/aurudo_reaction test/features/questions test/features/onboarding
```

No Windows deu: 290 passaram, 1 pulado.

## Entrega esperada

Um relatório curto com:
- o modelo do iPhone e a versão do iOS;
- a tabela acima preenchida (ok / problema + print);
- os números do Instruments;
- o que falhou e a hipótese de causa.

Sem commit de mudanças no `ios/`. Se for preciso corrigir código, descreva antes de mudar.
