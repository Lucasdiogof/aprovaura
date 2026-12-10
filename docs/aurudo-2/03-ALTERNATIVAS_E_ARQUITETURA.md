# Aurudo 2.0 — Alternativas técnicas, arquitetura e recomendação

## 1. As três propostas

| | A. Evoluir o motor atual | B. Rig dedicado em tempo real (Rive ou rig V3 portado) | C. Pré-renderizado do rig V3 |
|---|---|---|---|
| Base de arte | Poses inteiras (rosto fixo) | Rig V3: 38 partes, rosto vetorial e IK | Rig V3 renderizado para quadros |
| Expressões | Só trocando a pose inteira | 18 emoções em tempo real, piscar e olhar | 18 emoções, gravadas no clipe |
| Movimento | Transform no sprite inteiro, juntas de 1 a 8° | Articulação real, antecipação, follow-through | Igual ao B (mesmo motor), mas fixo |
| Reatividade | Alta | **Máxima** (olhar segue o toque, parâmetros contínuos) | Por clipe: só emenda e fila |
| Tamanho | Cerca de 1 MB (já no app) | Rive: menos de 1 MB por personagem (a Lily do Duolingo); rig V3 com cerca de 1,2 MB | **WebP com alfa: cerca de 18–29 KB por quadro** (cerca de 41 MB nos 9 clipes do laboratório, 360x418). Vídeo empilhado (ver 4.2): cerca de 0,3–0,5 MB por clipe |
| Custo de CPU | Baixo | Médio (cerca de 40 partes por quadro) | Decodificar um quadro por frame |
| Trabalho para chegar lá | Baixo, mas o teto é baixo | **Rive**: redesenhar o rig no editor (trabalho artístico, de 2 a 4 semanas) e plano pago para tirar a splash. **Port do V3 para Dart**: cerca de 1.700 linhas de JS, de 1 a 2 semanas | **Já está pronto**: `tool/aurudo2/` gera os clipes a partir do motor aprovado |
| Consistência de identidade | Total | Total | Total (mesma arte, sem IA generativa) |

**Por que não usar IA de vídeo nem 3D agora.** O padrão "massinha 3D" do Enxovaly vem de um personagem modelado em 3D. Não existe um Aurudo 3D. Gerar um com IA quebraria a regra de identidade: cada geração produz um Aurudo ligeiramente diferente. Ter um Aurudo 3D é um projeto artístico próprio, de modelagem e rig no Blender. Fica no roadmap, separado deste.

**Por que não Lottie.** O Lottie exige a animação feita no After Effects. Não traz ganho sobre o Rive para personagem com state machine, e o próprio Duolingo usa Rive para personagens.

## 2. O que foi demonstrado na prática

- **A**: os widgets atuais (`AurudoIllustration`, `AurudoMascotView`, `AurudoFarmHandsAnimation`) rodam no laboratório, lado a lado com o C.
- **B**: o rig V3 em tempo real já roda no navegador (`docs/marketing/aurudo-engine/playground.html`). As gravações dele estão em `demo30/renders/`. O Rive não foi prototipado porque exige o editor e trabalho artístico manual, e não há arquivo `.riv` do Aurudo. O port do V3 para Dart não foi feito nesta etapa: é o passo seguinte se o B for escolhido.
- **C**: 7 clipes gerados pelo motor V3, um player Flutter próprio e a demo de entrada e interação. Os clipes: idle em loop sem emenda visível, aparição e aceno, acerto, erro acolhedor, e farmar Aura em três partes (entrada, loop e saída).

## 3. Arquitetura do player C (implementada no laboratório)

Arquivo: `lib/features/aurudo_lab/aurudo_clip_player.dart`.

- **`AurudoClip`** é uma ação ou estado do personagem: nome, asset e se é loop.
- **`AurudoClipController`**:
  - `play(clip, then: [...], cues: {segundo: callback})` interrompe o clipe atual e monta uma fila;
  - quando a fila acaba, volta para `restClip` (idle);
  - controla velocidade, pausa e repetição.
- **`AurudoClipPlayer`**:
  - decodifica em sequência com `ui.Codec`, então só fica um quadro em memória, mais o quadro do fade;
  - usa um relógio próprio de 60 fps e pula quadros quando atrasa;
  - o loop é feito pelo próprio codec;
  - o fade de 100 ms põe o clipe novo **por cima do último quadro do anterior**, sem queda de opacidade.
- **Preload**: `precacheAurudoClips()` guarda os bytes em cache.
- **Pausa fora da tela**: `TickerMode`. Com reduced motion, mostra só o primeiro quadro.
- **Clipe emendável**: todo clipe começa e termina na mesma pose de repouso (de frente, rosto neutro, pés no mesmo ponto). Por isso qualquer clipe emenda em qualquer outro com o mesmo fade curto do Enxovaly, sem fundo, borda, salto de tamanho ou mudança de posição. Os loops (idle e farm) são fechados no `pack.py`, que funde os quadros depois do fim nos primeiros quadros.
- **Entrada e interação** (aba "Entrada e interação" do laboratório): `AurudoEntranceTransition` move o bloco inteiro enquanto o clipe de aceno já começa (ação sobreposta à entrada).
  - **Por baixo**: sobe de trás da borda com ultrapassagem leve (`easeOutBack`) e assenta.
  - **Pela lateral**: chega inclinado para a frente e endireita (follow-through).
  - **De surpresa**: surge achatado, estica além do tamanho e volta (squash and stretch, `elasticOut`).
  - Ao lado de uma questão, ele espera vivo (idle em loop), reage ao acerto e ao erro e volta sozinho ao repouso. Três acertos seguidos disparam o farm de Aura.
- **Diretriz do dono (10/12):** o objetivo é o mascote (animação, entrada, interação), **não** replicar o fluxo de onboarding do Enxovaly. O Aurudo pode participar do onboarding, mas com o fluxo próprio do AprovAura.

### Contrato proposto para produção

Vale para qualquer tecnologia:

```
AurudoCharacter(controller)          // widget único, usado em todo o app
AurudoController
  .idle()                            // estado de repouso, com variações
  .react(AurudoReaction.correct)     // reação única que volta ao idle
  .act(AurudoAction.farmAura)        // ação longa: entrada, loop e saída
  .emotion(AurudoEmotion.curious)    // só no B (tempo real)
  .lookAt(Offset)                    // só no B
  cues: Stream<AurudoCue>            // sincronia com texto e efeitos
```

A UI fala só com esse contrato, então dá para trocar C por B depois sem mexer nas telas. É a lição do Duolingo: inputs com nomes lógicos como contrato entre animação e engenharia.

## 4. Recomendação

**Curto prazo (ganho imediato e de risco baixo): C, mas trocando o formato do arquivo.**

1. O C já entrega a qualidade do rig V3 aprovado, idêntica nas três plataformas. Não depende de ferramenta paga nem de arte nova.
2. **O WebP animado não serve para produção (cerca de 41 MB).** Para produção, usar vídeo com alfa empilhado: cor e alfa lado a lado num H.264 ou VP9 opaco, recombinados num shader. Fica com cerca de 0,3–0,5 MB por clipe e é decodificado em hardware. Exige o pacote `video_player` e um caminho de textura para o shader. É o próximo protótipo. A alternativa mais simples é WebP a 30 fps e 320 px, com cerca de 12 MB.

**Médio prazo (melhor resultado final): B, com o port do rig V3 para Dart.**
- O motor é uma função pura `evaluate(t)` e o rig são 38 imagens com cerca de 1,2 MB. Em Flutter, isso vira um `CustomPainter` com `drawImageRect` hierárquico (ou `drawAtlas`).
- Dá o que o vídeo não dá:
  - olhar que segue o dedo;
  - idle combinatório infinito (8 × 8 variações, como no Duolingo);
  - reação interrompível a qualquer momento;
  - tamanho mínimo.
- O C continua útil como fallback e para cenas longas.

**Rive** só faz sentido se houver um animador dedicado: é o caminho do Duolingo, com editor, state machine e handoff de arquivo. Sem esse profissional, o port do V3 entrega o mesmo controle com a arte que já foi aprovada.

## 5. Roadmap

1. Aprovar a qualidade dos clipes no laboratório (esta etapa).
2. Protótipo de vídeo com alfa empilhado e medição de tamanho e partida em aparelho de entrada.
3. Port do rig V3 para Dart (B): idle, aceno, acerto, erro e farm. Comparar com o C no laboratório.
4. Componente `AurudoCharacter` e troca gradual dos pontos de uso, nesta ordem:
   1. fim de quiz (reação);
   2. onboarding (participação no fluxo próprio do app);
   3. estados vazios;
   4. paywall.
5. Novas ações: pensar, estudar, dormir/acordar, dica, conquista. Ler e escrever exigem arte nova, porque o rig não tem livro nem prancheta.
6. Aurudo 3D (Blender) como projeto artístico separado, se o padrão "massinha 3D" for desejado.
