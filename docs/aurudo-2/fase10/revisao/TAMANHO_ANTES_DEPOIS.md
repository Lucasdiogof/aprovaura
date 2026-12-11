# Assets do Aurudo 2.0 no app: antes e depois

Bytes exatos, de `lib/assets/mascot/*/manifest.json`. Os MP4 já são comprimidos e não diminuem no zip do APK.

| | Fase 9 (`be115d57`) | Fase 10 |
|---|---|---|
| Clipes no bundle | 11 × 2 resoluções | **4 × 2 resoluções** (idle, correct, comfort, celebrate) |
| MP4 360 px | 2.698.966 B | **872.174 B** |
| MP4 480 px | 4.150.501 B | **1.320.601 B** |
| still.webp | 30.178 B | 30.178 B |
| **Total no app** | **6.879.645 B (6,88 MB)** | **2.222.953 B (2,22 MB)** |
| Economia | | 4.656.692 B (−67,7%) |

Conferido dentro do APK do lab (fase 10): 10 arquivos `aurudo2_pilot`, 2.225.650 B. É o mesmo total com o `manifest.json` (2.697 B).

## Produção (`lib/assets/mascot/aurudo2_pilot/`, no pubspec)

| Clipe | 360 px | 480 px | Quadros | Duração | fps |
|---|---|---|---|---|---|
| idle | 160.147 | 226.040 | 312 | 5,2 s | 60 |
| correct | 91.187 | 140.195 | 96 | 1,6 s | 60 |
| comfort | 303.165 | 466.248 | 77 | 3,2 s | 24 |
| celebrate | 317.675 | 488.118 | 77 | 3,2 s | 24 |

## Laboratório (`lib/assets/mascot/aurudo2_lab/`: versionado, fora do pubspec)

idle_e2, greet, farm_in, farm_loop, farm_out, entrance_side e entrance_bottom, com 4.656.692 B nas duas resoluções. Nada foi apagado: os arquivos só mudaram de pasta (`git mv`), com sha256 idêntico.

## Código do player (inalterado nesta fase)

| Parte | Tamanho |
|---|---|
| `androidx.media3` (ExoPlayer do `video_player`) | ~2,5 MB de dex num build profile sem R8; o release com R8 deve diminuir |
| `io.flutter.plugins.videoplayer` | ~70 KB |
| `flutter_shaders` | só Dart, desprezível |

Esse código já entra no app hoje, mesmo com a flag desligada, porque o palco de reações importa o player. Se o 2.0 não for aprovado, remover a integração tira junto a dependência.
