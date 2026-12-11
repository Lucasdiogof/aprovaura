# Fase 8 — player definitivo e piloto de interação

Branch `feat/aurudo-2-fase5`, worktree `aura-fase5`. Nada foi publicado nem mesclado, e o app em produção não muda.
Não houve modelagem 3D, modelo de IA novo nem regeração da biblioteca. Tudo saiu dos assets aprovados.

## 1. Resultado em uma frase

O H.264 com alfa empilhado roda num app Flutter real no Android (emulador, Impeller GLES), com borda limpa e sem copiar quadros para a CPU. Os arquivos ficam 4 a 6 vezes menores que o WebP. Há uma escada de fallback: vídeo, depois WebP, depois imagem estática, e por fim espaço vazio. Assim, uma falha do mascote nunca trava a tela.

## 2. Player H.264 com alfa empilhado

### Arquitetura testada

O vídeo tem 360×720 ou 480×960 px: a cor fica na metade de cima e a máscara em cinza na de baixo, com cor preta fora da máscara.

1. O `video_player` (ExoPlayer no Android, AVPlayer no iOS) decodifica o vídeo em hardware para uma `Texture` do Flutter.
2. O `AnimatedSampler` (pacote `flutter_shaders`, do time do Flutter) captura a camada dessa textura numa `ui.Image` de GPU a cada quadro, via `toImageSync`. Nada passa pela CPU.
3. `AurudoStackedAlpha.paint` desenha a metade de cima e aplica a metade de baixo como alfa:
   - a máscara entra numa camada própria (`saveLayer` com `BlendMode.dstIn`);
   - um `ColorFilter.matrix` transforma o vermelho em alfa e corta 2% de ruído do codec;
   - não há shader próprio.
4. O enquadramento é o mesmo do player WebP: a pose de repouso cabe na caixa, apoiada embaixo.

### O que foi tentado e descartado (registrado, sem insistir)

- **FragmentProgram lendo a textura do plugin direto:** é impossível. Um `FragmentProgram` só recebe samplers de `ui.Image`, e a textura do `video_player` é uma textura externa do engine.
- **`ImageFiltered(ImageFilter.shader(...))` sobre o `VideoPlayer`:** compilou e rodou, mas no Impeller GLES do emulador o resultado saiu deslocado e cortado (`FlutterFragCoord`/`uSize` não batem com o filho recortado). Foi descartado. Também não existe no Skia.
- **`drawImageRect` com `colorFilter` e `blendMode: dstIn` no mesmo `Paint`:** o Impeller ignorou o blend e a máscara saiu preta por cima. Corrigido com a camada própria.
- **Plugin nativo:** não foi necessário.

### Código

| Arquivo | Papel |
|---|---|
| `lib/features/aurudo_character/presentation/aurudo_video_player.dart` | Player H.264 empilhado: token por pedido, timeout de 3 s, primeiro quadro, crossfade, corte de entrada, cues por posição, descarte e `trace` |
| `lib/features/aurudo_character/presentation/aurudo_clip_player.dart` | Player WebP (fallback e web), controller, cache, estatísticas e contadores de recursos vivos |
| `lib/features/aurudo_character/presentation/aurudo_character.dart` | Widget único das telas: escolhe o formato e desce a escada de fallback |
| `lib/features/aurudo_character/presentation/aurudo_catalog.dart` | Catálogo do piloto e mapa `AurudoMove` → clipes |
| `lib/features/aurudo_character/domain/aurudo_reaction_policy.dart` | Quando reagir (Dart puro) |

## 3. Fallback e distribuição por plataforma

| Plataforma | Formato principal | Fallback | Observação |
|---|---|---|---|
| Android | H.264 empilhado 360/480 | WebP → estática → vazio | Verificado no emulador; aparelho real pendente |
| iOS | H.264 empilhado 360/480 | WebP → estática → vazio | Não testado (Windows); instruções na seção 9 |
| Web | WebP 360 | estática → vazio | `video_player` na web é `<video>` HTML e não pode ser capturado em textura |

- **WebM com alfa (VP9) ficou fora.** O Safari/iOS não o suporta e o `video_player` no Android não entrega o alfa, então não haveria uma plataforma onde ele fosse o melhor caminho.
- **Resolução:** 360 px quando `tamanho × dpr ≤ 420`, senão 480.
- **Distribuição:** os assets do Flutter não são por plataforma. Mandar tudo para todos seria 6,9 MB de MP4 mais 15,6 MB de WebP. Proposta para a produção:
  1. o APK/IPA leva só os MP4 de 360 e 480 (6,9 MB) e a `still.webp` (30 KB);
  2. o WebP entra só no build web, via pasta de assets condicional no build ou download sob demanda do CDN;
  3. no mobile, o fallback de vídeo vira a estática.

  Assim não há duplicata no APK/AAB/IPA. Neste piloto as três pastas estão no `pubspec` para permitir o comparativo.
- **AAB:** o Play Asset Delivery poderia separar 360 de 480 por densidade. Não vale a complexidade com 4 MB.

## 4. Tamanhos reais do piloto

São 11 clipes. Os números são bytes medidos em `lib/assets/mascot/aurudo2_pilot/`.

| Clipe | fps | H.264 360 | H.264 480 | WebP 360 |
|---|---|---|---|---|
| idle (E1) | 60 | 160 KB | 226 KB | 4.428 KB |
| idle_e2 | 24 | 396 KB | 634 KB | 1.213 KB |
| greet (aceno) | 24 | 386 KB | 583 KB | 1.191 KB |
| correct (acerto) | 60 | 91 KB | 140 KB | 1.507 KB |
| comfort (acolhimento) | 24 | 303 KB | 466 KB | 1.175 KB |
| celebrate (comemoração) | 24 | 318 KB | 488 KB | 1.101 KB |
| farm_in / loop / out | 60 | 42 / 44 / 25 KB | 63 / 65 / 36 KB | 1.090 / 1.084 / 563 KB |
| entrance_side / bottom | 24 | 483 / 450 KB | 749 / 700 KB | 1.054 / 1.126 KB |
| **Total** | | **2,70 MB** | **4,15 MB** | **15,56 MB** |

Mais `still.webp` (30 KB).

- **Cor preta fora da máscara:** o RGB lixo dos pixels transparentes custava bitrate. Zerá-lo levou o total de 360 de 4,7 para 2,7 MB e o de 480 de 7,8 para 4,2 MB. A borda semitransparente continua sem pré-multiplicar, porque o player multiplica pela máscara.
- **Codificação:** CRF 23, `-preset slow`, sem áudio, `+faststart`. O E1 fica em 60 fps e o E2 em 24 fps. Não houve RIFE. Os masters seguem intactos nos rascunhos e PNGs RGBA.
- **APK:** o `app-profile.apk` x86_64 do laboratório tem 87,5 MB, com os três formatos e o modo profile. A diferença causada só pelo ExoPlayer (media3) não foi isolada.

## 5. Medições (emulador Android, não é aparelho real)

**Ambiente:**
- AVD `JF_Phone` (x86_64, Android 16/API 37), `-read-only`, porta 5580, GPU do host, Impeller OpenGLES (confirmado no logcat);
- build `--profile`, pacote `com.lucasdiogof.aprovaura.aurudolab`;
- o decodificador H.264 do emulador é de software (`c2.android.avc`), então CPU e tempo de primeiro quadro do vídeo estão piores do que num aparelho, onde o decode é por hardware.

**Roteiro da bancada:**
- aba Bancada, 4 rodadas de cerca de 63 s cada (H.264 e WebP, em 140 e 200 dp);
- cada rodada tem 3 ciclos de aceno, acerto, acolhimento, comemoração, farm e repouso, mais 20 trocas a cada 80 ms;
- dados brutos em `fase8/revisao/medicoes/`.

| | H.264 140 dp | H.264 200 dp | WebP 140 dp | WebP 200 dp |
|---|---|---|---|---|
| Primeiro quadro p50 / p90 / máx (ms) | 324 / 474 / 903 | 368 / 512 / 819 | 17 / 29 / 37 | 19 / 27 / 42 |
| Quadros apresentados pela UI / s | 22,5 | 22,2 | 42,8 | 42,8 |
| Raster p50 / p90 / máx (ms) | 4,3 / 18,4 / 144 | 5,1 / 18,8 / 155 | 4,4 / 18,6 / 35 | 5,3 / 19,3 / 59 |
| Quadros acima de 16,7 ms (span total) | 1025 de 1422 | 1061 de 1402 | 1975 de 2674 | 2102 de 2672 |
| WebP: quadros mostrados / pulados pelo player | — | — | 1793 / 939 | 1776 / 927 |
| CPU do processo (mediana, `top`) | 48% | 48% | 48% | 54% |
| PSS máx / heap nativo máx (MB) | 150 / 30 | 153 / 31 | 155 / 34 | 156 / 34 |
| Falhas | 0 | 0 | 0 | 0 |
| Controllers/codecs vivos após descartar | 0 | 0 | 0 | 0 |

**Como ler:**
- **Primeiro quadro:**
  - o WebP sai do cache LRU de bytes já carregados, por isso responde em menos de 40 ms;
  - o H.264 cria um ExoPlayer por clipe e abre o decodificador, o que no emulador custa cerca de 0,3 a 0,5 s;
  - num aparelho o esperado é menos, mas isso **não foi medido**;
  - mitigação já prevista e não implementada: pré-instanciar o próximo clipe provável (acerto/comemoração) quando a questão aparece.
- **Quadros pulados no WebP:** cerca de um terço dos quadros dos clipes de 60 fps foi pulado no emulador, porque o decode por quadro não acompanhou. O H.264 não pula: o decodificador entrega no tempo do vídeo.
- **Quadros por segundo da UI:**
  - com vídeo, o Flutter só redesenha quando chega um quadro novo (24 ou 60 fps conforme o clipe), por isso a contagem é menor; não é perda de fluidez;
  - o WebP força o ticker a 60 Hz;
  - o "span total" do `FrameTiming` inclui a espera do vsync no emulador e não serve como medida de jank; o raster p50 de 4 a 5 ms é o número útil.
- **Picos de raster de 144–155 ms no vídeo:** acontecem na criação do decodificador e da primeira imagem capturada. É o ponto a vigiar num aparelho real.
- **CPU e memória:** empate técnico no emulador. O ganho esperado do H.264 em CPU vem do decode por hardware, que o emulador não tem.
- **Segundo plano:** HOME com o idle tocando e depois a volta ao app: o vídeo retoma (o `video_player` pausa e volta sozinho), sem erro no log (`imagens/volta_do_segundo_plano.png`).
- **Transparência e borda:** borda limpa sobre o fundo claro, sem halo nem franja escura (`imagens/h264_alfa_empilhado_emulador.png`).

**Conclusão honesta:**
- a viabilidade técnica do H.264 empilhado no Android está demonstrada;
- a vantagem de tamanho é grande e medida;
- a vantagem de desempenho **não está provada**, porque só houve emulador com decode por software;
- antes de produção: medir num Android intermediário real (por exemplo Snapdragon 6xx ou Helio G) e num iPhone.

## 6. Auditoria do controller e do player WebP (com testes)

| Item pedido | Correção | Teste (`test/features/aurudo_character/aurudo_player_audit_test.dart`) |
|---|---|---|
| `_start` volta ao idle quando um clipe falha | o catch volta ao repouso; se o próprio repouso falha, mostra `fallback` e chama `onFailure` | "clipe que falha volta ao repouso", "falha do repouso mostra o fallback e avisa" |
| Limite e despejo do cache de bytes | `AurudoBytesCache(maxBytes: 24 MB)` LRU por tamanho; `shared` único | "limite de bytes com LRU" |
| Future falho não fica no cache | `onError` remove a entrada antes de repassar o erro | "carga que falhou sai do cache" |
| Ciclo de vida de buffer/descriptor/codec | `_Source.dispose()` único e idempotente; buffer e descriptor liberados também nos caminhos de erro; contador `AurudoLiveResources` | "descartar durante uma carga pendente libera tudo" |
| Descarte em trocas concorrentes | token por pedido; promessas antigas descartam o que criaram; `dispose` espera decodes pendentes | idem; no emulador, 0 controllers e 0 codecs vivos após cada rodada |
| Promessa antiga não muda estado | checagem de token depois de cada `await` | "carga lenta de um pedido antigo não sobrescreve o mais novo" |
| O 1º decode respeita o movimento reduzido | o 1º `_start` foi para `didChangeDependencies`, depois de ler `MediaQuery.disableAnimations`; sem ticker; cues disparam na hora | "movimento reduzido: sem ticker e os cues disparam na hora" |
| O farm sai pelo farm-out | `AurudoClip.exit`: qualquer pedido de fora da família passa antes pelo `farm_out` | "farm sai pelo farm-out", "dentro da família do farm não há saída intermediária" |

O player de vídeo segue as mesmas regras: token, timeout, volta ao repouso, `onFailure` e descarte do slot anterior depois do crossfade.

A política de reações tem testes próprios em `aurudo_reaction_policy_test.dart`.

**Resultado dos testes:**
- `flutter test test/features/aurudo*`: **182 passaram**, 1 pulado (o teste antigo que depende dos WebP do conjunto 1, não versionados);
- `flutter analyze`: 0 erros e 0 avisos (só infos antigas fora do escopo).

## 7. Arquitetura do personagem

```
domain/aurudo_reaction_policy.dart   AurudoMove (o que fazer) + AurudoReactionPolicy (quando)
presentation/aurudo_catalog.dart     clipes, taxa, família de saída, entrada com corte; AurudoMove → clipes
presentation/aurudo_clip_player.dart controller (fila, saída, repouso, velocidade, pausa), cache, stats, player WebP
presentation/aurudo_video_player.dart player H.264 empilhado
presentation/aurudo_character.dart   widget das telas: formato, resolução, fallback, movimento reduzido, semântica
```

| Responsabilidade | Onde fica |
|---|---|
| Catálogo | `AurudoCatalog` |
| Controlador de estados | `AurudoClipController` |
| Registro de assets | `AurudoClip.asset` / `videoAsset(px)` |
| Player multiplataforma | `AurudoCharacter` |
| Cache | `AurudoBytesCache` |
| Política de fallback | `AurudoCharacter._degrade` |
| Expressões | já gravadas nos clipes, ver fase 7 |
| Eventos educacionais e controle de frequência | `AurudoReactionPolicy` |
| Preferências de movimento | `MediaQuery.disableAnimations` |
| Integração com a UI | um `AurudoCharacter` + `AurudoCatalog.play(controller, move)` |

**Animação nova:**
1. gerar os assets com `pack_pilot.sh`;
2. criar uma constante em `AurudoCatalog`;
3. criar um caso em `forMove`.

Nenhuma tela muda.

**Padrões seguidos:**
- `features/<nome>/{domain,presentation}`;
- `material_ui` e tema por `context.colors`, `AppSpacing` e `AppRadius`;
- `AuraParticles` reaproveitado.

**Fora do escopo:** a feature de produção `aurudo_reaction` não foi tocada. Ligar o novo personagem nela é a próxima fase.

## 8. Laboratório Android isolado e as três cenas

**Isolamento:**
- **ativação:** a propriedade opcional `aurudoLab` em `android/app/build.gradle.kts` aplica `applicationIdSuffix ".aurudolab"`, o rótulo "Aurudo Lab" e outro esquema OAuth (`com.lucasdiogof.aprovaura.aurudolab`), para o lab não capturar o retorno do login do app;
- **sem a flag:** nada muda; o manifest só passou a usar os placeholders `appLabel` e `oauthScheme`, com os mesmos valores de antes;
- **flavors:** o projeto não tem `productFlavors`, então não houve conflito;
- **ponto de entrada:** `lib/main_aurudo_pilot.dart` não inicializa Supabase, auth, pagamentos nem dados de usuário;
- **dados das cenas:** simulados.

**Build e instalação (só no emulador isolado):**

```powershell
flutter build apk --profile -t lib/main_aurudo_pilot.dart --android-project-arg aurudoLab=true --target-platform android-x64
```
```powershell
adb -s emulator-5580 install -r build\app\outputs\flutter-apk\app-profile.apk
```

Para um aparelho ARM real, troque o alvo por `--target-platform android-arm64` e use o serial dele. O app instala ao lado do AprovAura, sem substituí-lo.

**Cenas:**

| Cena | Comportamento | Vídeo |
|---|---|---|
| **A · Recepção** | entra pela lateral (corte, sem dois corpos), acena e só então surgem o texto e o botão; "Começar" faz o tchau e a saída | `videos/cena_a_recepcao.mp4` |
| **B · Questões** | Aurudo de 104 dp no cabeçalho, sem cobrir nem empurrar a questão. Reações pela política: 1º acerto, comemoração no 3º seguido com partículas atrás do corpo, acolhimento após 2 erros, silêncio no resto. "Próxima questão" fica liberada assim que a resposta é marcada. O modo foco liga o farm (entrada, loop, saída pelo farm-out) | `videos/cena_b_questoes_e_farm.mp4`, `videos/cena_b_farm_rosto_confiante.mp4` |
| **C · Conquista** | comemoração; aura radial e partículas disparadas pelo cue de 0,3 s do clipe, atrás do corpo e abaixo do visor; texto da conquista; volta natural ao idle | `videos/cena_c_conquista.mp4` |

O mascote é decorativo (`ExcludeSemantics`): o texto da tela já diz o que aconteceu.

## 9. iOS (para depois, num Mac)

Não testado: o Windows não compila para iOS. O código não tem nada específico do Android.

1. `flutter run -t lib/main_aurudo_pilot.dart --profile` num iPhone real. O simulador não serve para medir decode.
2. **Isolamento:** criar um target ou scheme com bundle id `com.lucasdiogof.aprovaura.aurudolab`, ou rodar sem instalar por cima do app da loja. O `--android-project-arg` não vale no iOS.
3. **Verificar:**
   - o AVPlayer carrega MP4 H.264 Main de assets (`VideoPlayerController.asset`);
   - o `toImageSync` da textura funciona no Metal;
   - borda e transparência;
   - primeiro quadro;
   - Instruments (Time Profiler, Core Animation FPS e Allocations) com a mesma bancada.
4. **Áudio:** `mixWithOthers: true` já evita roubar o áudio de quem está ouvindo música (os clipes não têm faixa de áudio).

## 10. Refinamento do farm (sem Wan, só o rig)

Arquivo `tool/aurudo2/e/farm_rig.py`.

- **Amplitude vertical:** o `lift` alto passou de 50 para 62 px. A abertura lateral (`th` e a posição da manga) ficou igual.
- **Pulsos:** o ângulo da mão atrasa ±4° conforme a velocidade do braço (`speed()`); subindo, os dedos ficam para trás.
- **Separação das mãos:** uma sombra de contato suave sob cada mão, sobre o moletom, deixa as duas palmas legíveis em 96–140 dp.
- **Expressão confiante:** a expressão é gerada a partir da arte do próprio farm (`expressions.py <saída> <quadro-base>`, porque o rosto do farm tem outra escala) e aplicada por `face_lock` + `reface`. A limpeza do traço antigo ganhou `--grow 15`, porque a arte do farm tem um brilho mais largo.
- **Continuidade:** o loop fecha exato (`assert`); a entrada começa e a saída termina nas mãos baixas, iguais ao idle; o controller garante a saída pelo farm-out.
- **Comparativos:** `imagens/farm_loop_fase7_vs_fase8.png` e `videos/farm_loop_fase7_vs_fase8.mp4`.

## 11. Ajuste das expressões

Arquivo `tool/aurudo2/e/expressions.py`. Feliz, empolgado, confiante e piscadela não mudaram.

- **Compreensivo:** olhos inclinados para dentro (sobrancelha de empatia) e sorriso mais raso. O acolhimento foi reaplicado com ele.
- **Pensativo:** olho esquerdo quase fechado e direito aberto, ambos olhando para o lado, com boca pequena deslocada. Lê-se como "hmm" e não como feliz.
- **Surpreso:** o anel deixou de ser dilatado e borrado e passou a ser um traço nítido com brilho suave por fora, como os traços originais.
- **Comparativos:**
  - `imagens/expressoes_compreensivo_pensativo_surpreso_antes_depois.png`;
  - `imagens/expressoes_antes_depois_em_120dp.png` (reduzido para simular 96–140 dp);
  - `imagens/expressoes_fase8.png` (folha completa).

## 12. Pendências e riscos

1. **Medir em aparelhos reais** (Android intermediário e iPhone). Só houve emulador com decode por software.
2. **Primeiro quadro do H.264** de 0,3 a 0,5 s no emulador. Se num aparelho passar de cerca de 150 ms, pré-instanciar o próximo clipe provável.
3. **Crossfade entre clipes E1 e E2:** a primeira pose difere e o crossfade de 120 ms mostra um "fantasma" curto (cena C, "Ver de novo"). Opções:
   - um corte nesses pares;
   - um crossfade mais curto.
4. **Defeitos pequenos das entradas** (fase 7) seguem como estavam, por decisão desta fase.
5. **Distribuição por plataforma** (seção 3): falta implementar no build de produção.
6. **Delta do APK pelo ExoPlayer/media3:** não foi medido.
7. **Assets do piloto não versionados** (`.gitignore`). Para gerá-los, rodar `tool/aurudo2/e/pack_pilot.sh <rascunho_f6> <rascunho_f7> <rascunho_f8>` a partir dos masters.
