# Aurudo 2.0, Fase 7: refinamento final e validação

Branch `feat/aurudo-2-fase5` (worktree `aura-fase5`). Nada foi integrado ao app de produção, nada publicado, nenhum merge.
Pacote de revisão: `docs/aurudo-2/fase7/revisao/` (ver `LEIA-ME.md` lá).

## Resumo

| Item | Resultado |
|---|---|
| Pose neutra | **A oficial**. B, C e D ficam como referência. Nenhum clipe regenerado |
| Expressões | 7 (feliz, empolgado, compreensivo, pensativo, confiante, surpreso, piscando), montadas com os traços originais do rosto. Aplicadas nos clipes existentes sem gerar corpo e sem recortar de novo |
| Acolhimento | Compreensivo → confiante (compreensão e depois incentivo) |
| Comemoração | Empolgado |
| Aceno | Feliz com uma piscadela |
| Entradas | Rosto corrigido (olho direito limpo) e final alinhado: terminam **exatamente** no quadro 0 do idle |
| Farm | **Pronto em E1 (60 fps)**: rig em camadas da própria produção (`aurudo_farm_hands_animation.dart`) portado para Python. Entrada, loop contínuo e saída |
| Formatos | Tabela tamanho × qualidade × compatibilidade (256/360/480/640 px; VP9+alfa, WebP animado, H.264 com alfa empilhado) |
| Lab Flutter | Nova tela de desenvolvimento `lib/main_aurudo_e_lab.dart` (fora do app publicado), testada em Flutter web, desktop e 375×812 |
| Controlador | Lab HTML reescrito com geração por play(); testes automáticos de troca rápida ×40 e de clipe quebrado **passaram** |
| Android/iOS | **Não testado**: impedimento documentado abaixo |

## 1. Expressões (`tool/aurudo2/e/expressions.py`)

Nada é desenhado do zero. O olho esquerdo e a boca são recortados do quadro de rosto limpo (`refs/rosto_base_640.png`, quadro 0 decodificado pelo VAE na pose A), junto com o brilho em volta. O olho direito é o esquerdo espelhado, colocado na posição do direito. A arte é simétrica, e o olho direito encosta no reflexo azul da borda do visor, onde não dá para recortá-lo limpo. Cada componente recebe escala, giro e deslocamento por expressão. "Surpreso" transforma os traços em anéis com a cor e a espessura do traço original.

Aplicação nos clipes:
- `face_lock.py --face a.png@0,b.png@1.9` aceita uma linha do tempo de expressões, com mistura de 0,2 s na troca.
- A piscada automática continua funcionando.
- `reface.py` copia só os pixels do visor do vídeo com rosto novo para os quadros RGBA já recortados. O visor é opaco, então **nenhum recorte BiRefNet em CPU foi refeito**.

Correção de infraestrutura que apareceu aqui: o visor rastreado saía cortado à direita, porque o reflexo azul não conta como "escuro". Com isso, a ponta do olho direito gerado pela IA sobrava em alguns quadros.
- `visor()` agora completa o visor espelhando-o em torno da boca.
- `strokes()` acrescenta a ponta azulada dos traços à limpeza.

Script de aplicação: `fase7_rostos.sh`.

Limitações:
- "Pensativo" e "surpreso" foram montados, mas **não foram aplicados a nenhum clipe**: nenhum evento atual pede esses rostos.
- Em giros de cabeça fortes (a comemoração gira até 5°), o rosto reprojetado continua sendo uma camada plana sobre o visor, como na fase 6.

## 2. Farm (`tool/aurudo2/e/farm_rig.py`)

O app já tinha um rig de farm aprovado em produção, com o gesto pedido:
- antebraços à frente, palmas para cima e perto do corpo;
- alternância em contrafase, período de 0,9 s.

Ele está em `lib/features/aurudo_reaction/presentation/aurudo_farm_hands_animation.dart`, com camadas em `lib/assets/mascot/farm_hands/`.

`farm_rig.py` porta esse rig sem mudar a matemática:
- matrizes de manga e mão, espelho do braço esquerdo, inclinação e balanço do corpo;
- sombra da mão em #2E1065 a 45 %.

A arte é alinhada ao enquadramento da pose A (altura e pés).

| Clipe | Quadros a 60 fps | Conteúdo |
|---|---|---|
| `e1-farm-in` | 54 (0,9 s) | Braços sobem do repouso para a pose de farm |
| `e1-farm-loop` | 54 (0,9 s) | Loop exato (verificado por assert: último quadro emenda no primeiro) |
| `e1-farm-out` | 28 (0,47 s) | Volta ao repouso |

`e1-farm-sequencia-completa` junta entrada + 3 loops + saída.

O caminho por geração foi testado uma vez, como manda o limite de gerações:
- uma transição Wan 2.1 FLF2V-14B, do repouso A para a pose de farm;
- o corpo girou e mudou de proporção no meio, então foi rejeitada;
- está em `descartados/`, e não houve mais seeds.

Limitações:
- O corpo do farm é a arte em camadas da produção, não o render E1/E2. A troca idle ↔ farm-in passa por um crossfade de 100 ms entre duas artes muito próximas: mesma pose A, mesma escala, pés no mesmo lugar.
- O rosto do farm é o da arte de produção. A expressão confiante não foi aplicada nele.

## 3. Entradas (`settle.py`)

As entradas E2 paravam maiores e mais baixas que o repouso, com as pernas saindo do quadro. Um crossfade para o idle mostraria dois corpos. Agora há três passos:
1. Nos últimos 14 quadros, uma similaridade medida pelo visor leva o corpo ao tamanho e à posição do idle. Abaixo de uma linha encontrada por busca, que maximiza a sobreposição do alfa com o idle (IoU 0,86–0,87), as pernas são encolhidas na vertical.
2. Uma mistura curta de 8 quadros (0,33 s), já com os corpos sobrepostos, resolve o resto.
3. O último quadro **é** o quadro 0 do idle (verificado por assert).

O rosto também foi refeito: as entradas usavam um rosto de referência com o olho direito degradado. A entrada por baixo perdeu os 4 quadros finais, que tinham um borrão no olho, antes do ajuste.

Antes e depois: `comparativos/entradas-fase6-vs-fase7.mp4`.

## 4. Tamanho, qualidade e compatibilidade (`size_compare.py`)

O SSIM é medido contra o mestre reduzido à mesma resolução, com o quadro composto sobre cinza para que erro de alfa também conte. A prancha `formatos/prancha_96_140_200dp.jpg` mostra o quadro do meio exibido a 96, 140 e 200 dp em tela 3x (288, 420 e 600 px físicos).

| Clipe | px | VP9+alfa (WebM) | WebP animado | H.264 alfa empilhado |
|---|---|---|---|---|
| E1 idle (60 fps, 5,2 s) | 256 | 247 KB · 0,996 | 2 669 KB · 0,993 | **159 KB** · 0,993 |
| | 360 | 425 KB · 0,996 | 4 300 KB · 0,993 | **251 KB** · 0,993 |
| | 480 | 692 KB · 0,995 | 6 516 KB · 0,992 | **407 KB** · 0,993 |
| | 640 | 1 205 KB · 0,995 | 10 123 KB · 0,993 | **789 KB** · 0,993 |
| E2 aceno (24 fps, 3,2 s) | 256 | 406 KB · 0,993 | 742 KB · 0,993 | **348 KB** · 0,991 |
| | 360 | 668 KB · 0,993 | 1 164 KB · 0,992 | **593 KB** · 0,990 |
| | 480 | 1 083 KB · 0,993 | 1 643 KB · 0,992 | **972 KB** · 0,991 |
| | 640 | 2 117 KB · 0,992 | 2 266 KB · 0,992 | **1 917 KB** · 0,991 |

| Formato | Android (Flutter) | iOS (Flutter) | Web Chrome/Edge | Safari | Observação |
|---|---|---|---|---|---|
| VP9+alfa WebM | Só via player nativo com suporte a alfa. O `video_player` **não** entrega alfa | **Não** (AVFoundation não decodifica VP9 com alfa) | Sim | **Não** | Funcionar no Chrome não prova nada para mobile |
| WebP animado | Sim (codec do Flutter, o que o lab usa) | Sim | Sim | Sim | Universal, mas 5–13× maior a 60 fps e decodificado em CPU |
| H.264 alfa empilhado | Sim, decodificação em hardware + shader que junta cor e alfa | Sim, idem | Sim | Sim | Menor arquivo. Exige um player de textura + `FragmentProgram` (não implementado nesta fase) |

Recomendação:
- **H.264 empilhado em 360 px** para até 120 dp e **480 px** para 140–200 dp. Mantém E1 a 60 fps e E2 a 24 fps, sem interpolação.
- Os mestres 640 px ficam guardados.
- Nas resoluções de uso, todos os formatos ficam acima de 0,99 de SSIM. A diferença real é o tamanho e a compatibilidade.
- Os ~28,9 MB de WebM da fase 6 cairiam para cerca de 1/3 em H.264 a 480 px.
- WebP animado só vale para clipes curtos a 24 fps ou para o laboratório.

## 5. Laboratório Flutter

Arquivos:
- `lib/main_aurudo_e_lab.dart` (entrypoint separado);
- `lib/features/aurudo_lab/aurudo_e_lab_page.dart`;
- `AurudoClip.fps` no player existente: cada clipe toca na própria taxa, 24 ou 60.

Clipes em `lib/assets/mascot/aurudo2_e/`, gerados por `tool/aurudo2/e/pack_e.sh` a 360 px. Não são versionados (mesma regra de `aurudo2*`: a pasta tem um `.gitignore`).

O que a tela tem:
- Botões para todos os eventos: idle, aceno, acerto, erro, acolhimento, comemoração, entrada lateral, entrada por baixo e farm entrar/sair.
- Fundo claro e escuro, tamanhos 96/140/200 e troca rápida ×24.
- Uma questão simulada com o Aurudo numa coluna própria, sem cobrir texto ou botões. Ele reage só ao 1º acerto, a cada 3 acertos seguidos (comemoração) e após 2 erros seguidos (acolhimento). "Próxima" nunca espera o clipe.
- Confete atrás do personagem e só pelas laterais, nunca sobre o visor. Respeita o "reduzir movimento".

Validação:
- Build `flutter build web -t lib/main_aurudo_e_lab.dart`, aberto no navegador do app em desktop e em 375×812. Prints em `lab-flutter/`.
- `flutter analyze` limpo.

**Mobile não testado.** O emulador Android em execução pertence a outra sessão. O entrypoint de laboratório usa o mesmo `applicationId` do app instalado, então instalar substituiria o app de produção, e isso só pode ser feito com autorização. Não há ambiente iOS.

Para testar em aparelho, há duas opções:
- um flavor com `applicationIdSuffix ".aurudolab"`;
- `flutter run -t lib/main_aurudo_e_lab.dart` num aparelho sem o app de produção.

## 6. Robustez do controlador (lab HTML `fase7/revisao/lab/index.html`)

- Cada `play()` ganha um número de geração. Promessas, `ended`, timeouts e efeitos de gerações antigas são ignorados, então um clipe velho não reativa nada.
- O vídeo novo só aparece depois do primeiro quadro decodificado (`requestVideoFrameCallback`), sem quadro preto. Há timeout de 3 s.
- Erro de carga ou decodificação volta ao idle.
- Só um vídeo fica visível. O anterior é pausado depois do crossfade.
- Os efeitos são cancelados a cada troca: não acumulam.
- Sair do farm passa pelo `farm-out` antes do próximo clipe, porque a postura é muito diferente e o crossfade sozinho não basta.
- As entradas trocam com corte seco, partindo do palco vazio, para não misturar com o idle. A área grande usa uma máscara lateral para esconder a borda do quadro do vídeo.
- A interface nunca espera a animação.

Testes (`lab/resultados-testes.txt`):
- troca rápida ×40 terminou em idle, com 1 vídeo visível e 0 erros: **PASSOU**;
- clipe quebrado: erro detectado e volta ao idle: **PASSOU**.

O player Flutter já tinha token por troca (`_token`) e um dispose em ordem. Nesta fase ganhou só o fps por clipe.

## Scripts novos ou alterados (`tool/aurudo2/e/`)

| Script | O que faz |
|---|---|
| `expressions.py` | Monta as 7 camadas de expressão |
| `face_lock.py` | `--face` (linha do tempo de expressões), visor completado por espelho, limpeza da ponta dos traços |
| `reface.py` | Troca o rosto sem recortar de novo |
| `fase7_rostos.sh` | Aplica as expressões nos 5 clipes |
| `settle.py` | Faz a entrada terminar no idle |
| `farm_rig.py` | Farm por rig em camadas |
| `size_compare.py` | Tabela de formatos |
| `pack_e.sh` | WebP do lab Flutter |
| `e2_wan_i2v.py` | Ação `farm_entra` (só para o teste FLF2V rejeitado) |
| `refs/neutro_A_660.png`, `refs/rosto_base_640.png` | Âncora da pose A e rosto limpo |

## Pendências

1. Aprovar as expressões e o farm por rig.
2. Escolher o formato de produção. A recomendação é H.264 empilhado com shader, o que exige implementar o player com shader no Flutter.
3. Testar em Android e iOS reais com um `applicationId` de laboratório.
4. Integração no app: fora do escopo, só depois das aprovações.
