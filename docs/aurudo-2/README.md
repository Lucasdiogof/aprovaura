# Aurudo 2.0: motion e animações

Laboratório interno, fora de produção, na branch `feat/aurudo-2-motion`. Nada aqui altera telas, backend ou lojas.

## Documentos

1. [01-PESQUISA_REFERENCIAS.md](01-PESQUISA_REFERENCIAS.md): engenharia reversa do Enxovaly e pesquisa do Duolingo.
2. [02-AUDITORIA_AURUDO_ATUAL.md](02-AUDITORIA_AURUDO_ATUAL.md): inventário do Aurudo e motivos do aspecto travado.
3. [03-ALTERNATIVAS_E_ARQUITETURA.md](03-ALTERNATIVAS_E_ARQUITETURA.md): propostas A, B e C, arquitetura do player e recomendação.
4. [04-RESULTADOS_E_BENCHMARKS.md](04-RESULTADOS_E_BENCHMARKS.md): medições, limitações e próximos passos.

Vídeos em [videos/](videos/) (não versionados; regenerar com os scripts abaixo):

| Vídeo | O que mostra |
|---|---|
| `clip-*-60fps.mp4` | Cada clipe isolado, a 60 fps |
| `sequencia-sem-cortes-60fps.mp4` | Todos os clipes encadeados com o fade do player |
| `comparacao-A-x-C-*-emulador.mp4` | Motor atual (A) e proposta pré-renderizada (C) lado a lado, no emulador |
| `entrada-e-interacao-web.mp4` | Entradas do mascote, acerto, erro e farm após 3 acertos |

## Rodar o laboratório

Android (aparelho ou emulador), em modo profile para medir:

```powershell
flutter run --profile -t lib/main_aurudo_lab.dart
```

Web:

```powershell
flutter run -d chrome --profile -t lib/main_aurudo_lab.dart
```

Atenção: em Android, o lab é instalado com o mesmo pacote do app e substitui o AprovAura instalado no aparelho.

## Regenerar os clipes

Pré-requisitos: Python com Pillow e numpy, ffmpeg, Node e o motor V3 em `docs/marketing/aurudo-engine/`.

1. Copie o motor (`docs/marketing/aurudo-engine/tools/sync.py`) para `tool/aurudo2/clips/assets/aurudo-engine/`.
2. Gere os HTMLs com `python tool/aurudo2/clips/gen.py`.
3. Renderize cada clipe em PNG com alfa, a 60 fps, para `tool/aurudo2/_frames/<clipe>/`:
   `npx.cmd hyperframes render --format png-sequence --fps 60`.
4. Monte os WebP e as prévias com `python tool/aurudo2/pack.py` (`--no-preview` pula os MP4).
5. Gere a sequência de demonstração com `python tool/aurudo2/sequence.py`.

O `pack.py` lê o idle de `_frames/idle_base/` e a inclinação de `_frames/idle_tilt_r/`; os nomes das pastas estão nas constantes do script.

Os WebP de `lib/assets/mascot/aurudo2/` (cerca de 41 MB) também não são versionados. Sem eles, o lab abre normalmente, mas a coluna C mostra "clipe indisponível" até rodar o `pack.py`.

`tool/aurudo2/_frames/` são renders intermediários e não devem ser commitados.

## Fase 2: proposta D (Aurudo 3D articulado)

Documento: [05-PROPOSTA_D_AURUDO_ARTICULADO.md](05-PROPOSTA_D_AURUDO_ARTICULADO.md). Os WebP de `lib/assets/mascot/aurudo2_d/` (~16 MB) também não são versionados: gere com os passos da seção 11 (Blender 5.3 + ffmpeg). Sem eles, a coluna D do lab mostra "clipe indisponível".

## D2: fidelidade visual

Documento: [06-D2_FIDELIDADE_VISUAL.md](06-D2_FIDELIDADE_VISUAL.md). Gerar: `blender -b --python tool/aurudo2/d/aurudo_model_d2.py -- aurudo_d2.blend logo.png` (dentro de `tool/aurudo2/d`), depois `MODEL=aurudo_d2 sh render_all.sh` e `python -I tool/aurudo2/d/pack_d.py --model d2`.

## Fase 3: image-to-3D, D3 e modelo mestre

Documento: [07-D3_IMAGE_TO_3D_E_MODELO_MESTRE.md](07-D3_IMAGE_TO_3D_E_MODELO_MESTRE.md). Comparação de vistas: `vistas/original-D-D2-D3.png` (e `-escuro`), malhas da IA em `vistas/malhas-ia.png`, biblioteca de poses em `poses/`. Lab: comparação A × C × D × D2 × D3 e aba "Personagem" (um modelo por vez, grande ou no tamanho do app, fundo claro/escuro). Player H.264 alfa: `tool/aurudo2/player/stacked_player.html`.

## Fase 4: D4, direção de arte

Documento: [08-D4_DIRECAO_DE_ARTE.md](08-D4_DIRECAO_DE_ARTE.md). Quatro propostas estilizadas sobre a D2 (Soft Cartoon, Toy Premium, Cartoon Expressivo, Original Refinado), comparativos em `d4/` e demo curta em `videos/d4-idle-aceno-60fps.mp4`. Nenhuma versão escolhida ainda.

## Fase 5: animar a arte original (E1, E2, E3)

Documento: [09-FASE5_ARTE_ORIGINAL_E_ANIMACAO.md](09-FASE5_ARTE_ORIGINAL_E_ANIMACAO.md). O E1 é um rig 2.5D com malha deformável sobre o master 1254 (`tool/aurudo2/e/e1_rig.py`, 60 fps nativos). O E2 é image-to-video local com Wan 2.2 TI2V-5B (Apache-2.0), ancorado no 1º e no último quadro (`e2_wan_i2v.py`, 24 fps nativos), com alfa por `e2_matte.py`. Galeria dos originais em `fase5/originais-*.png`; clipes e comparativos em `fase5/revisao/` (não versionados). Nada integrado ao app.

## Fase 6: animação híbrida, image-to-video e atuação

Documento: [10-FASE6_ANIMACAO_HIBRIDA.md](10-FASE6_ANIMACAO_HIBRIDA.md).

- **FPS de revisão:** corrigido em `encode.sh` e validado por ffprobe.
- **Pose neutra:** quatro propostas em `fase6/revisao/poses-neutras/`; a A é a provisória.
- **E2.1:** gerações em lote reproduzível com `e2_wan_i2v.py --jobs`, triadas por `score_clips.py`.
- **Pós-processamento** (`post.sh`): proteção facial (`face_lock.py`) e alfa BiRefNet (`matte_pro.py`).
- **E1 refinado:** sobre a pose neutra (`e1n_rig.py`).
- **Outras ferramentas:** RIFE (`interp.py`) e teste do FLF2V-14B GGUF (`e2_flf2v.py`).
- **Interação:** laboratório em `lab/index.html` e demo gravada com `demo_interacao.py`.

Revisão em `fase6/revisao/` (vídeos não versionados; o pacote vai em ZIP). Nada integrado ao app.

## Fase 7: refinamento final e validação

Documento: [11-FASE7_REFINAMENTO_E_VALIDACAO.md](11-FASE7_REFINAMENTO_E_VALIDACAO.md).

- Pose A oficial.
- Sete expressões feitas com os traços originais (`expressions.py`), aplicadas nos clipes sem recortar de novo (`fase7_rostos.sh`, `reface.py`).
- Entradas terminam no quadro 0 do idle (`settle.py`).
- Farm por rig em camadas da produção (`farm_rig.py`, 60 fps).
- Tabela de formatos (`size_compare.py`).
- Lab Flutter `lib/main_aurudo_e_lab.dart` (clipes via `pack_e.sh`).
- Lab HTML com controlador robusto em `fase7/revisao/lab/`.
- Nada integrado ao app; mobile não testado.

## Fase 8: player definitivo e piloto de interação

[12-FASE8_PLAYER_E_PILOTO.md](12-FASE8_PLAYER_E_PILOTO.md)

- **Player:** H.264 com alfa empilhado no Flutter (`video_player` + `AnimatedSampler`/`toImageSync` + composição `dstIn`, sem cópia para a CPU), com fallback WebP → estática → vazio.
- **Arquitetura:** `lib/features/aurudo_character/`.
- **Laboratório Android isolado:** `--android-project-arg aurudoLab=true`.
- **Cenas:** Recepção, Questões e Conquista.
- **Auditoria do controller:** com testes.
- **Refinamentos:** farm e expressões.
- **Medições:** só em emulador; aparelho real pendente.
