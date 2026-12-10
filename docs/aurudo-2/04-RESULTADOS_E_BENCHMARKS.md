# 04. Resultados, benchmarks e próximos passos

Data: 10/12/2026. Branch `feat/aurudo-2-motion`. POC da proposta C (rig V3 pré-renderizado) comparada com o motor atual (A).

## 1. O que foi entregue

| Requisito | Situação |
|---|---|
| Idle | Base de 3,8 s em loop fechado, mais 2 variações (olhar para o lado e inclinar a cabeça) sorteadas a cada 2 ou mais loops |
| Aparição e cumprimento | Clipe `greet`, com 3 entradas testáveis: por baixo, pela lateral e de surpresa |
| Acerto | Clipe `correct` (comemoração) |
| Erro acolhedor | Clipe `wrong`: preocupado, depois incentiva e faz joinha |
| Farmar aura | `farm_in`, `farm_loop` e `farm_out`, com tronco ereto, cotovelos colados, palmas para cima e mãos alternando |
| Transições sem corte | Todos os clipes começam e terminam na pose de repouso; o player troca com fade de 100 ms |
| Laboratório | Seleção, loop, pausa, replay, velocidade, tamanho, fundo claro/escuro/alfa, comparação A × C, simulação de eventos e dados de performance |
| Gravações a 60 fps | `videos/clip-*-60fps.mp4` e `videos/sequencia-sem-cortes-60fps.mp4` |

## 2. Emendas entre clipes

Medida: diferença média do canal alfa entre quadros consecutivos, em 360 px. Quanto menor, menos "pulo".

| Medição | Valor |
|---|---|
| Movimento normal dentro de um clipe: mediana | 0,25 |
| Movimento normal dentro de um clipe: p95 | 2,01 |
| Início e fim dos clipes contra a pose de repouso | 1,4 a 2,6 |
| `farm_in` para `farm_loop` | 2,8 |
| `farm_loop` para `farm_out` | 3,4 |
| Fecho do loop do idle | 0,07 a 0,09 |
| Fecho do loop do farm | 0,58 |
| Idle base para qualquer reação: máximo | 2,63 |

Sair do idle no meio de uma variação dava cerca de 10. Por isso o idle virou base mais variações, e interromper uma variação usa fade de 180 ms.

## 3. Performance do player

| Ambiente | UI | Raster | Espera de decodificação | Quadros pulados |
|---|---|---|---|---|
| Emulador Android, profile | 59 a 61 fps | 2,2 a 16 ms (depende do modo de GPU do emulador) | 1,5 a 5,7 ms por quadro | 17% a 28% |
| Chrome desktop, profile | 240 fps | baixo | 0,77 ms por quadro | 1 em 1.280 |

A decodificação é sequencial e roda um quadro à frente. Os quadros pulados no emulador vêm da decodificação de WebP em CPU emulada.

## 4. Tamanho

| Formato | Tamanho |
|---|---|
| WebP animado com alfa, 360x418, 60 fps, 9 clipes (cerca de 37 s) | cerca de 41 MB |
| Rig V3 (38 imagens) mais o motor | cerca de 1,2 MB |
| Vídeo com alfa empilhado (estimativa) | 0,3 a 0,5 MB por clipe |

O WebP serve para o laboratório, mas não para produção.

## 5. Problemas corrigidos no caminho

- Codec descartado durante uma decodificação (Android: "native peer collected"; web: "decoder has been disposed"). O codec antigo agora só é descartado depois que toda decodificação pendente termina, e trocas de clipe concorrentes são serializadas.
- Widget descartado no meio de uma troca (mudança de aba). O player para depois de cada `await` se não estiver mais montado.
- Na web, os bytes do WebP são lidos pelo decodificador depois da criação do codec. Por isso o buffer não é descartado logo após `instantiateCodec`.
- Trocas de arte do rig V3 (punho para mão aberta no aceno; braço na comemoração) davam um "pop" de um quadro. O `pack.py` funde 2 quadros nesses pontos, o que é um paliativo.

Teste de estresse na web: trocas rápidas de clipe e de aba, mais o roteiro completo de interação, sem erros no console.

## 6. Limitações

- Nenhum benchmark em aparelho físico. O emulador era compartilhado com outra automação, que fechou o app duas vezes durante os testes.
- As gravações do emulador saíram a cerca de 45 fps por limite da captura, não do app. As de 60 fps vêm do render.
- A proposta B (rig em tempo real) não foi prototipada em Dart. Rive exige o editor e um animador.
- O áudio e a fala (visemes) ficaram fora desta POC.
- O `pubspec.yaml` desta branch inclui `lib/assets/mascot/aurudo2/` (cerca de 41 MB) no bundle. Não levar isso para a main.

## 7. Próximos passos sugeridos

1. Avaliar no aparelho real com `flutter run --profile -t lib/main_aurudo_lab.dart`.
2. Se a qualidade for aprovada, trocar o WebP por vídeo com alfa empilhado (cor e alfa lado a lado, recombinados num shader), mirando menos de 5 MB no total.
3. Corrigir na origem as trocas de arte do rig (mão aberta desenhada em todos os ângulos).
4. Definir a API `AurudoCharacter`/`AurudoController` (seção 4 do doc 03) e integrar primeiro numa tela de baixo risco: feedback de acerto e erro.
5. A médio prazo, portar o `evaluate(t)` do V3 para Dart (proposta B). O resultado é um personagem em tempo real, leve (cerca de 1,2 MB) e reativo, sem depender de vídeo.
