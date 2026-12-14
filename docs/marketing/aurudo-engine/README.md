# Aurudo Animation Engine

Motor de animação do Aurudo para os vídeos de anúncio do AprovAura. Feito só com HTML, CSS e JS, com integração opcional ao GSAP. Não usa Flutter, Rive nem serviço pago, e não mexe no app.

O motor usa a arte oficial do Aurudo recortada em partes (um rig *cut-out*, como nos desenhos animados de recorte). Por cima vai um rosto vetorial animável. Assim ele anda alternando as pernas, mexe os braços, troca de expressão e olha para as coisas, sem mudar o desenho nem as cores do mascote.

## Arquivos

| Caminho | O que é |
|---|---|
| `aurudo.js` | O motor (global `Aurudo`). |
| `rig/` | Partes do corpo em webp mais `rig-data.js` / `rig.json` (pivôs, juntas, âncoras do rosto, poses inteiras). Cerca de 1 MB. |
| `tools/build_rig.py` | Gera o `rig/` a partir dos kits oficiais em `aprovaura-brand/aurudo-animation-kit/`. |
| `tools/sync.py` | Copia `aurudo.js` e `rig/` para `<projeto>/assets/aurudo-engine/` de um projeto HyperFrames. |
| `tools/lab.py` | Renderiza uma tira de quadros de um movimento (validação rápida, sem vídeo). |
| `lab.html` | O rig parado sobre a arte original (`?ref=0.5` controla a opacidade da referência), para calibrar. |
| `strip.html` / `lab/` | Tira de quadros de roteiros de teste (`?s=walk&from=0.9&to=2&n=10`; `s=emotions` mostra todas as emoções). |
| `playground.html` | Playground interativo: categorias, controles, juntas, fundos, comparação com o método antigo. |
| `demo20/` | Demo de validação só do personagem (20 s, 1080x1920): repouso, andar, parar, acenar, pensar, ideia e apontar, comemorar, repouso. Renders em `demo20/renders/` (30 e 60 fps). |
| `demo30/` | **Demo V3** (30 s, 1080x1920, 60 fps): repouso, percebe algo e se vira, caminha, para e olha, acena, pensa, ideia e aponta, comemora com salto, recupera. Render em `demo30/renders/`. |
| `demo-walk/`, `demo-wave/`, `demo-celebrate/` | Demos isoladas da V3 (caminhada, aceno, comemoração), 60 fps, em `renders/` de cada pasta. |
| `aurudo-v2-backup.js`, `tools/build_rig_v2_backup.py`, `../aurudo-rig-v2-backup/` | Cópia da V2 (motor, gerador e rig), usada ainda por `video-enem`. |
| `demo/` | Demo antiga de 12 passos (18 s). Usa durações da versão anterior; serve só como referência. |

Ver no navegador (servidor estático na pasta `docs/marketing`):

```powershell
python -m http.server 8765 --bind 127.0.0.1
```

Depois abra `http://localhost:8765/aurudo-engine/playground.html`.

## Arquitetura

1. **Rig** (`class Rig`): monta o DOM, com uma `<img>` por parte e o SVG do rosto. `draw(pose)` aplica matrizes 2D em hierarquia:
   - pelve → tronco → cabeça;
   - ombro → antebraço → mão;
   - quadril → coxa → bota.
2. **Ator** (`class Aurudo`): uma agenda declarativa de ações (`walkTo`, `wave`, `emotion`…). Cada ação vira um segmento de locomoção, um *clip* de gesto com envelope de peso, uma chave de emoção/olhar ou um cartão de pose.
3. **`evaluate(t)`** é uma função pura do tempo: soma respiração e idle, locomoção, gestos, rosto e piscadas, e devolve a pose. **`render(t)`** desenha. Não há estado entre quadros, então qualquer instante pode ser renderizado em qualquer ordem. Isso cobre o seek do HyperFrames, o scrubber, o render quadro a quadro e o determinismo.
4. **Aleatoriedade controlada**: piscadas e micro-movimentos usam PRNG com semente (`seed`). A mesma semente gera o mesmo vídeo.

### Partes e juntas

As partes são cortadas do kit `neutral-wave` (arte de 1254 px) e exportadas a 62 %. As áreas que ficariam vazias quando uma parte se move foram preenchidas por inpainting. Partes:

| Parte | Observação |
|---|---|
| `head` | Capacete e halo, visor sem o rosto. |
| `torso` | Moletom e mochila, sem braços e sem logo. |
| `logo` | Contra-espelhado quando ele vira para a esquerda, para o "A" não ficar invertido. |
| `pack_far` | (V3) Lateral da mochila do lado de longe, camada própria atrás do braço de longe. O kit corta ali a raiz do braço que acena; a lateral foi reconstruída estendendo o roxo de baixo. |
| `sleeve_up`, `sleeve_lo`, `glove_r`, `glove_point` | (V3) Braço direito com cotovelo: manga dividida no cotovelo com o mesmo disco de junta nas duas metades (a dobra fica redonda), tampa de ombro esfumada, luva fechada ou com indicador (dedo desenhado com o sombreado das luvas oficiais). |
| `sleeve_up_far` | Manga de cima sem tampa de ombro, para o braço de longe (espelhado). |
| `wave_up`, `wave_lo`, `wave_hand`, `wave_cuff`, `strap` | Braço esquerdo erguido, do kit de aceno, agora dividido no cotovelo. A alça só aparece com esse braço. |
| `boot_l`, `boot_r` | Botas. As coxas raster da V2 (bordas serrilhadas) foram trocadas por **pernas vetoriais** (SVG, gradiente do short, joelho que dobra quando a perna encurta). |

O braço esquerdo abaixado é o direito espelhado. Atrás do tronco por padrão; na frente (`armLFront`) quando cruza o corpo, como no pensar. Acima de 76° de elevação o motor troca para o braço oficial do aceno, que passa na frente do capacete quando sobe.

**Cinemática inversa** (`_ik(lado, x, y, 'out'|'down')`): resolve ombro e cotovelo de qualquer braço para levar o punho a um ponto do canvas. Pensar (mão no queixo), apontar (alvo no mundo) e comemorar (punho erguido) usam isso.

**Orientação do corpo** (`orient(0..1)`, trilha `turn`): sem espelhar a imagem, o corpo se vira para a direção do olhar. Rosto desliza e o olho de longe estreita; cabeça, tronco, logo e ombros se deslocam juntos. `walkTo` orienta o corpo ao sair e devolve para a câmera ao parar.

**Movimentos secundários**: luz que percorre o arco da frente do anel de Aura (a cada 7 s), cintilar da estrela, sombra que encolhe no salto, torção do tronco e cotovelos com atraso na caminhada. As interrogações do pensar e o confete da comemoração são efeitos à parte (camadas da arte oficial animadas sozinhas), não trocam o corpo.

Juntas (coordenadas do canvas de 1254 px):

| Junta | Coordenada |
|---|---|
| waist | (640, 915) |
| neck | (650, 640) |
| shoulder_r | (470, 725) |
| wrist_r | (385, 842) |
| shoulder_l (erguido) | (826, 748) |
| wrist_l | (1012, 672) |
| elbow_r / elbow_l | (422.7, 791.2) / (919, 721.7) |
| fist_c / finger_tip | (370.3, 898.9) / (308.9, 1018.6) |
| hip_l / hip_r | (545, 915) / (740, 915) |
| knee | topo de cada bota |
| chão | 1182 |
| centro | 645 |

### Rosto

SVG recortado pelo contorno do visor, com brilho (glow). Os olhos são curvas paramétricas que vão de oval aberto a meia-lua feliz, com inclinação, apertar, piscar e direção do olhar. Também há sobrancelhas, boca (linha, sorriso ou aberta) e brilhos. Cada emoção é um conjunto de parâmetros do rosto mais um ajuste do corpo (cabeça, inclinação, postura).

Emoções: `happy, neutral, curious, thinking, focused, confident, surprised, excited, confused, worried, sad, angry, motivated, proud, satisfied, laughing, celebrating, idea`.

### Caminhada sem patinar

O corpo segue um perfil de velocidade com aceleração e desaceleração. Os passos são planejados com antecedência (`_planSteps`):

- o pé apoiado fica **fixo no mundo**;
- o pé em balanço faz um arco até o próximo apoio;
- o último passo junta os pés.

A coxa é esticada e girada do quadril até o topo da bota, o que simula o joelho. A bota inclina no calcanhar e na ponta. Os braços balançam em oposição às pernas, com bob vertical, balanço lateral e sombra que encolhe quando o corpo sobe. A distância percorrida define o número de passos, então a cadência acompanha a velocidade.

Andaduras (`Aurudo.GAITS`): `walk`, `step` (passinhos), `run` (com fase de voo) e `sneak`. Todos os parâmetros podem ser ajustados.

Parâmetros da caminhada (`walk`), em pixels do canvas do rig:

| Parâmetro | Valor | Efeito |
|---|---|---|
| `stepT` | 0,62 s | Duração de um passo; o ciclo completo (dois passos) leva 1,24 s. |
| `step` | 190 | Avanço do corpo por passo, multiplicado pela escala do personagem. |
| `bob` / `sway` / `hipRot` | 6 / 4 / 1,2° | Subida e descida, balanço lateral e giro da pelve, contínuos ao longo do ciclo. |
| `arm` | 10° | Balanço discreto dos braços. |

O número de passos sai da distância: `n = round(dist / passo) + 1`, com o primeiro e o último sendo meio passo. Quando `duration` é dada, o motor escolhe o número de passos que mantém ao mesmo tempo o passo e a cadência perto do natural, em vez de acelerar. A aceleração e a desaceleração ocupam um passo cada. Ao parar, há 0,7 s de assentamento (a pelve desce e volta, e a cabeça acompanha com atraso).

### Por que ele parecia 5x mais rápido e tremia (corrigido)

| Causa | Correção |
|---|---|
| Passo de `70 x escala` (cerca de 30 px na tela), então eram muitos passos curtíssimos por segundo. | Passo de 190 e cadência perto de 0,62 s por passo (com `speed`, entre 0,46 e 0,87 s); distância maior vira mais passos, não passos mais rápidos. |
| O bob vertical era calculado por passo e saltava na troca de pé. | Bob, balanço e braços seguem uma fase contínua `(t - t0) / T`. |
| `moving` era 0 ou 1: o idle desligava de uma vez ao começar e voltar ao parar. | Peso de atividade contínuo, com rampa de 0,4 s. |
| Chaves de emoção e olhar recomeçavam do valor neutro, dando um pulo. | `Aurudo._track`: cada chave parte do valor interpolado do momento. |
| O braço esquerdo trocava de desenho a 76° e saltava de ângulo. | Ângulos compensados dos dois lados da troca. |
| Poses oficiais entravam com crossfade de 0,12 s (fantasma). | Corte seco em `fade <= 0,02`, depois de o rig chegar a uma silhueta parecida. |
| `pointAt` lia matrizes do quadro anterior. | Calcula o ombro a partir da pose atual. |

## API

```js
const au = new Aurudo(container, { x: 540, y: 1800, scale: 0.48, facing: -1, seed: 7, assets: 'assets/aurudo-engine/rig/' });

au.at(2.4).walkTo(540, { duration: 1.7 })   // cursor encadeado: cada ação começa quando a anterior acaba
  .turnTo('right').lookAt('camera').emotion('happy')
  .wave({ duration: 1.2 });
au.collect({ at: 6.6, wait: false });        // at = instante absoluto; wait:false = não empurra o cursor (simultâneo)
au.attach(tl, 0, 24);                         // liga a uma timeline GSAP pausada (seek-safe)
```

| Grupo | Métodos |
|---|---|
| Agenda | `at(t)`, `wait(s)`, `place(x, y, {scale, facing})`, `cursor`, `duration` |
| Locomoção | `walkTo(x, y?, {speed, duration, stride, gait, scaleTo, accel, decel, turn})`, `runTo`, `stepTo`, `walkToward(dy)`, `walkAway(dy)`, `enter(side, x)`, `exit(side, {run})`, `turnTo('left'\|'right'\|'front')`, `jump({height, x, duration, arms})` |
| Gestos | `wave({cycles})`, `pointAt('up'\|'down'\|'forward'\|{x,y})`, `present`, `fistPump`, `thumbsUp`, `crossArms`, `talk`, `nod`, `shakeHead`, `tiltHead(graus)`, `adjust`, `callAttention`, `dance({bpm})`, `pickUp`, `collect` |
| Poses oficiais | `think`, `study` / `sit`, `frustrated`, `celebrate`, `pose(nome, {duration, dx, dy, k, fade})` (o cartão antigo de farmar continua em `pose('farm')`) |
| Farmar Aura (padrão) | `farmAura({at, duration: 8, cycleDuration: 1.9, amplitude: 1, enterDuration: 0.8, exitDuration: 0.8, expression: 'cool', secondary: 1, energy: 0, palmScale: 1.6})`: gesto do meme, com cotovelos colados ao tronco, antebraços para a frente (tubo vetorial encurtado pela perspectiva) e mãos abertas com a palma para cima (`rig/palm_up.webp`, gerada por `tools/build_palm.py`), alternando em oposição de fase entre a cintura e o peito. `energy: 1` põe energias sobre as palmas. `farmAuraPeaks(opts)` devolve `[{t, hand}]` com a mão no alto, para efeitos “+ Aura” em `worldPoint('palmUpR'/'palmUpL')`. Demo: `demo-aura-farming/` (MODE clean, energy ou compare) |
| Farmar Aura (antigo) | `farm({at, beats, period, style})`: braços em V bombeando; usado nos anúncios atuais até a troca pelo `farmAura` |
| Rosto e olhar | `emotion(nome, {duration, intensity})` / `showEmotion`, `lookAt(alvo, {duration, head})`, onde o alvo é `'camera'`, uma direção, `{x, y}` no mundo ou uma função `t => {x, y}` para seguir algo; `blink()` |
| Objetos | `hold(el, {anchor, until})` prende um elemento à mão; `worldPoint('palmL'\|'fistR'\|'head'\|'chest')` |
| Render | `evaluate(t)`, `render(t)`, `attach(tl, offset, duration)` |

Durações padrão (ritmo calmo): `wave` 2,4 s, `pointAt` 1,8 s, `collect` 1,6 s, `turnTo` 0,5 s, emoção 0,4 s, olhar 0,35 s.

Transições com movimento intermediário (sem dissolver uma imagem na outra):

- **`think({duration})`** ocupa `0,45 + duration + 0,5` s. Primeiro o rig leva a mão ao queixo e inclina a cabeça; quando a silhueta bate com a da arte oficial, há um corte seco para ela (pés no mesmo ponto, visor a menos de 10 px). Na saída, corte de volta e a mão desce do queixo em 0,5 s.
- **`celebrate({duration})`**: 0,34 s de agachamento (antecipação), corte para a arte do salto, um pulo de 95 px com aterrissagem amortecida e, no fim, 0,55 s em que o punho desce e a pelve assenta.
- **Parar**: desacelera no último passo, junta os pés, assenta e só então o idle volta.

Todas as ações aceitam `at`, `duration`, `wait` e `intensity` (gestos). Os gestos entram e saem com envelope de peso, então duas ações simultâneas se misturam e a última sobrepõe a anterior nas mesmas articulações. Isso serve tanto para encadear quanto para interromper.

## Integração em um vídeo HyperFrames

1. Copie o motor para o projeto:

   ```powershell
   python tools/sync.py ../video-enem
   ```

2. No `<head>` do `index.html` raiz, depois do GSAP:

   ```html
   <script src="assets/aurudo-engine/rig/rig-data.js"></script>
   <script src="assets/aurudo-engine/aurudo.js"></script>
   ```

3. Numa sub-composição (veja `../video-enem/compositions/aurudo.html`): crie um `<div id="ar-stage">` em tela cheia, monte a agenda, chame `au.attach(tl, 0, duracao)` e registre `window.__timelines[id] = tl`.
4. Para efeitos que dependem da mão (Aura voando até ela, por exemplo), use `au.render(t); au.worldPoint('palmL')` na montagem, para saber onde a mão vai estar no instante `t`.
5. Valide:

   ```powershell
   npx hyperframes check
   npx hyperframes snapshot --at ...
   ```

### O que o vídeo do ENEM faz agora

As caminhadas longas entre cenas foram trocadas por mudanças de lugar escondidas atrás da faixa de transição (a camada do Aurudo fica sob o wipe). Dentro de cada cena ele só anda distâncias curtas.

| Momento | Ação |
|---|---|
| 1 s | Entra calmamente pela direita (2,9 s de caminhada), para, olha para a câmera, sorri e acena. |
| 5,6 s | Já no canto: olha as matérias e coleta 3 vezes a Aura que voa até a mão. |
| 10,4 s | Ao lado do celular: observa curioso, pensa (mão no queixo, 11 s), tem uma ideia (lâmpada) e aponta para a tela com o indicador (13,8 s). |
| 14,8 s | Embaixo dos prints: olha, aponta o selo "Resposta correta" (16,4 s) e comemora com salto contínuo, punho erguido e confete atrás dele (17,4 s). |
| 19,6 s | Sai de cena no corte para os preços. |

## Como adicionar

- **Uma emoção**: inclua uma entrada em `EMOTIONS` com `face` (parâmetros de `BASE_FACE`) e `body` (`headRot`, `headDy`, `lean`).
- **Um gesto**: escreva um método com `this._gesture(nome, o, duração, (p, t, w, c) => {...})` e altere `p.armL.e` / `wr`, `p.armR`, `p.torso`, `p.head`, `p.pelvis` sempre interpolando com o peso `w`.
- **Uma pose oficial nova**:
  1. Adicione o kit na seção de cartões do `tools/build_rig.py`.
  2. Rode o script.
  3. Ajuste `k`, `dx` e `dy` olhando no `lab.html`.
  4. Exponha um atalho que chame `pose(nome)`.
- **Uma andadura**: inclua uma entrada em `Aurudo.GAITS`.

## Validação feita

- Tiras de quadros (`tools/lab.py`) da caminhada, do aceno, do pensar e do comemorar, quadro a quadro na troca de braço e nos cortes de pose.
- `demo20/` renderizada em 30 e 60 fps e medida quadro a quadro (posição do corpo e da sola extraídas do vídeo):

  | Trecho | Tremor (resíduo após suavizar 0,1 s) | Sola |
  |---|---|---|
  | Repouso | 0,05 px | parada no chão |
  | Andar | 0,17 px; no máximo 3,6 px por quadro a 60 fps (cerca de 215 px/s) | nunca abaixo do chão |
  | Parada, aceno | ≤ 0,07 px | parada no chão |

  Os únicos saltos são os cortes de propósito: pensar (alinhado: pés iguais, visor a menos de 10 px) e comemorar (antecipação para o salto, como na animação 2D).
- `video-enem` (V3): `check` sem erros; snapshots de todas as cenas conferidos; MP4 renderizado em `video-enem/renders/`.
- Música do `video-enem`: faixa do catálogo HeyGen (busca via `hyperframes media-use`, track `6c362f1880464b1896f640421ce1a70c`), em `video-enem/assets/bgm/bgm-enem.wav`, a partir de 7 s para o final natural coincidir com o fim do vídeo. MP4 com música: `video-enem/renders/aprovaura-enem-60fps-musica.mp4` (-15,3 LUFS, pico -1,1 dBTP).

### V3 (qualidade de personagem)

- Pensar, comemorar e apontar não trocam mais o corpo por arte inteira: são feitos com o rig articulado. Comemorar é uma trajetória contínua (alegria, agacha, impulso, salto em parábola com punho erguido, pouso, joelhos absorvem, equilíbrio, repouso), sem salto de tamanho nem silhueta.
- Pensar usa o braço de perto: a mão percorre um arco do repouso ao queixo e a cinemática inversa resolve ombro e cotovelo a cada quadro (o cotovelo sai para fora, sem passar por braço esticado). A lateral do tronco sob esse braço foi reconstruída (mochila, aro da alça, barra do moletom), então erguer o braço não mostra mais o recorte.
- `pointAt` e `celebrate` encolhem os tempos internos em gestos curtos (cenas de anúncio); `celebrate({ burst: false })` desliga o confete embutido quando a cena tem o seu.
- Aprovada pelo dono e aplicada ao `video-enem` (MP4 em `video-enem/renders/`).

## Limitações técnicas

- **Sem vista de costas nem de perfil.** A arte oficial é 3/4. `walkAway` e `walkToward` aproximam e afastam com escala, e virar para a esquerda espelha o corpo (o logo é corrigido).
- **Só a mão esquerda abre e acena**: a direita é punho ou indicador (`glove_point`, V3). Os braços são curtos (proporção chibi): o punho erguido chega perto do queixo, não acima da cabeça.
- **Ainda são cartões** (pose oficial inteira): sentar, estudar, ler e escrever (`study`), farmar e frustrado. Pensar e comemorar viraram rig na V3. O corpo é trocado pela arte inteira do kit, com transição rápida e animação das camadas do kit, sem rig articulado completo. Ajustes de encaixe: `think` (dx -28, dy -1, k 1,05, medido no vídeo), `celebrate` (k 1,15), `farm` (1,60). Os de `study`, `farm` e `frustrated` não foram medidos no vídeo.
- **O joelho é simulado** pela perna vetorial que curva quando encurta, porque a arte não tem canela separada.
- **A mochila não balança separada**: ela faz parte do tronco na arte (só a lateral de longe virou camada própria).
- **Orientação é parcial**: o corpo gira até perto de um perfil 3/4 mais fechado; vista de perfil verdadeira ou de costas exigiria arte nova.
- **Correr** é a mesma estrutura da caminhada com fase de voo: funciona em velocidade, mas não tem pose de corrida desenhada.
- Leitura de livro, computador, troféu e certificado não têm arte própria. Podem ser feitos com `hold()` e elementos HTML/SVG da cena, mas não foram criados.


## Texto em gradiente nos anúncios

Texto com `background-clip:text` dentro de um elemento animado some em quadros alternados no render do Chrome. O gradiente fica num `span` interno com `display:inline-block; will-change:transform` (classe `.g` dos títulos e `span` do "+10 Aura"); o elemento animado é o de fora.
