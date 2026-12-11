# Aurudo 2.0 · fase 9: como rodar o laboratório

## Android

O laboratório é isolado. Ele instala como **Aurudo Lab** (`com.lucasdiogof.aprovaura.aurudolab`) ao lado do AprovAura, com nome e esquema OAuth próprios (`aurudoLab=true` no `android/app/build.gradle.kts`). Não usa Supabase, conta, pagamento nem dado de usuário: os repositórios são falsos (`lib/features/aurudo_lab/aurudo_fase9_lab.dart`).

```
flutter build apk --profile -t lib/main_aurudo_fase9.dart --dart-define=AURUDO2_LAB=true --android-project-arg aurudoLab=true --target-platform android-x64
adb -s emulator-5580 install -r build/app/outputs/flutter-apk/app-profile.apk
```

- Emulador: um emulador isolado, por exemplo `emulator -avd JF_Phone -port 5580 -read-only -no-snapshot`. Nunca o emulator-5554, que é usado por outras sessões.
- Aparelho físico ARM: troque `--target-platform android-x64` por `android-arm64`.
- Gravações e medições: `python tool/aurudo2/e/fase9_record.py emulator-5580 <pasta> [questoes conquistas resultado100 medicao]`.
- Sem `--dart-define=AURUDO2_LAB=true`, o build só tem o Aurudo atual, e o interruptor do topo fica desativado. É o que acontece em produção.
- Rollback: o interruptor no topo do laboratório alterna entre o Aurudo atual e o 2.0 na hora.

## iOS (não validado: sem Mac nesta fase)

Nada aqui foi executado. A compatibilidade com iOS **não está afirmada**.

1. **Bundle id do laboratório.** Para não substituir o AprovAura instalado, crie no Xcode uma configuração `Profile-Lab` (duplicando a `Profile`) com:
   - `PRODUCT_BUNDLE_IDENTIFIER = com.lucasdiogof.aprovaura.aurudolab`;
   - `PRODUCT_NAME = Aurudo Lab`.

   Build: `flutter build ios --profile -t lib/main_aurudo_fase9.dart --dart-define=AURUDO2_LAB=true` com essa configuração. Uma alternativa sem mexer no projeto é trocar o bundle id localmente no Xcode, sem commitar.
2. **AVPlayer.** O `video_player_avfoundation` decodifica o H.264 em hardware (VideoToolbox) para uma textura. Os MP4 são H.264 Main, `yuv420p` e `faststart`, compatíveis com o AVPlayer.
3. **AnimatedSampler no Metal (Impeller).** O alfa empilhado depende de `toImageSync` da camada da textura e de `saveLayer` com `BlendMode.dstIn` e `ColorFilter`. Conferir:
   - se a máscara recorta sem halo escuro na borda;
   - se a cor de cima e a máscara de baixo não ficam desalinhadas meio pixel (amostragem `FilterQuality.medium`).
4. **Transparência.** Testar sobre fundo claro e escuro (tema do sistema). O preto fora da máscara tem de sumir.
5. **Desempenho.** No Instruments (Time Profiler e Core Animation), rodar a tela "Medição" do lab e anotar:
   - primeiro quadro frio e com preload;
   - quadros acima de 16,7 ms;
   - memória com 3 decoders vivos (frente + 2 carregados).
6. **Fallback.** Renomear um MP4 localmente e conferir que o player desce para a imagem estática sem travar.
7. **Segundo plano e retorno.** O `video_player` pausa ao ir para segundo plano e retoma ao voltar. Conferir que o repouso volta a tocar e que não sobra quadro preto.
8. **Áudio.** Os clipes não têm faixa de áudio e o player usa `mixWithOthers`: a música do usuário não pode parar.
