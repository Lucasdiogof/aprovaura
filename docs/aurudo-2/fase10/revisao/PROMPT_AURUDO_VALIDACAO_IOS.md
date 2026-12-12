# Prompt: validar o Aurudo 2.0 no iOS (sessão do Claude no Mac)

> Cole este arquivo inteiro numa sessão do Claude Code no Mac. Ele é autossuficiente.

## Contexto

O AprovAura (Flutter) tem um mascote novo, o **Aurudo 2.0**, já **ligado por padrão na `main`**. Ele aparece nos resultados de bloco e nas conquistas; na web e com `--dart-define=AURUDO2=false` volta o Aurudo anterior. Foi testado no app real no emulador Android e **nunca rodou no iOS**. A sua tarefa é só **validar e reportar**:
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
  - `presentation/aurudo_video_player.dart` (player H.264);
  - `aurudo_character.dart` (escada de formatos);
  - `aurudo_catalog.dart`;
  - `aurudo2_scenes.dart`.
- `lib/assets/mascot/aurudo2_pilot/`: assets de produção.
  - `360/` e `480/`: idle, correct, comfort e celebrate em `.mp4`;
  - `still.webp` e `manifest.json`.
- Conferência: `python3 tool/aurudo2/e/manifest.py check` (precisa de `ffprobe` só para o `write`).
- Dependências do player: `video_player 2.14.1` (`video_player_avfoundation`) e `flutter_shaders 0.1.5`. Já estão no `pubspec.lock`.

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
- No Android (Impeller GLES do emulador), ir para o segundo plano no meio do gesto derruba o app em cerca de 1 de 4 tentativas. A causa é o `toImageSync` do `AnimatedSampler` sobre a textura de vídeo. No iOS (Metal), repita esse teste 5 vezes e reporte qualquer crash com o log do Xcode. Não troque a técnica de composição sem pedido.
- Ao terminar: `git checkout -- ios/Runner.xcodeproj/project.pbxproj ios/Runner/Info.plist` (desfaz só a sua troca local).

## O que validar

| Área | Como | Critério |
|---|---|---|
| Player H.264 / AVPlayer | Abra Conquistas e troque os chips; abra Resultado 100% | O gesto toca do começo ao fim, volta ao repouso, sem travar; o log `AURUDO_VIDEO na tela … ms` aparece no console do Xcode |
| AnimatedSampler no Metal (Impeller) | Mesmos palcos | O alfa empilhado recorta certo: sem metade de baixo (máscara cinza) aparecendo, sem desalinhamento entre a cor e a máscara, sem halo escuro na borda |
| Transparência | Tema claro e escuro (Ajustes → Tela) | Nenhuma caixa ou borda preta em volta do Aurudo nos dois temas |
| Desempenho | Instruments: Time Profiler e Core Animation, com a tela Medição (cerca de 160 s) e depois Conquistas | Anote o primeiro quadro frio e pré-carregado (linhas `AURUDO_BENCH` no console), quadros acima de 16,7 ms e a memória com o palco aberto (até 2 decoders na troca, 1 em repouso) |
| Fallback | Localmente, renomeie `lib/assets/mascot/aurudo2_pilot/360/celebrate.mp4` e `480/celebrate.mp4` e rode | A reação falha em silêncio e o Aurudo fica no repouso, sem travar; com o idle renomeado, aparece a imagem estática. Desfaça depois. |
| Segundo plano | No meio de um gesto, vá para a Home e volte | O repouso volta a tocar, sem quadro preto |
| Movimento reduzido | Ajustes → Acessibilidade → Movimento → Reduzir | Nenhum gesto toca; o Aurudo fica parado no repouso |
| Áudio | Toque música no app Música e abra o lab | A música não para (os clipes não têm áudio; `mixWithOthers`) |
| Rollback | Interruptor 2.0 → atual | O Aurudo de hoje volta na hora |

## Testes automatizados (rodam no Mac também)

```
flutter test test/features/aurudo_character test/features/aurudo_reaction test/features/questions test/features/onboarding
```

No Windows deu: 263 passaram, 1 pulado.

## Entrega esperada

Um relatório curto com:
- o modelo do iPhone e a versão do iOS;
- a tabela acima preenchida (ok / problema + print);
- os números do Instruments;
- o que falhou e a hipótese de causa.

Sem commit de mudanças no `ios/`. Se for preciso corrigir código, descreva antes de mudar.
