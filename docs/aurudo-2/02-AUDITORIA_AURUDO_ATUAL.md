# Aurudo 2.0 — Auditoria do Aurudo atual (app Flutter)

Data: 10/12/2026, na branch `feat/aurudo-2-motion` (base `origin/main` 4112c3bf).

## 1. Inventário de assets

**Poses inteiras.** Ficam em `lib/assets/mascot/*.webp`: RGBA, estáticas, cerca de 600 px e cada uma num canvas diferente.

| Pose | Tamanho |
|---|---|
| celebrating | 597x600 |
| farming_aura | 585x600 |
| frustrated | 600x574 |
| neutral | 584x600 |
| studying | 600x534 |
| thinking | 590x600 |

**Camadas por pose.** Cada camada ocupa o canvas inteiro da pose, transparente fora da peça. O pivô é uma fração desse canvas.

| Pasta | Canvas | Camadas |
|---|---|---|
| `neutral_wave/` | 822x800 | base, forearm, hand, cuff, strap |
| `farm_hands/` | 822x800 | body, sleeve, hand, cuff |
| `celebrating/` | 780x773 | base, right_arm, particles |
| `studying_tap/` | 899x800 | base, hand, knee, lid |
| `thinking_tap/` | 786x800 | base, hand, particles |
| `frustrated/` | 837x800 | base, scribble, sparks |

**No app, cabeça, visor, olhos, boca e sobrancelhas não são partes separadas.** Estão todos na `base`, então o rosto não muda de expressão em tempo real. Essa é a limitação estrutural mais séria.

**Fora do app:**
- `../aprovaura-brand/aurudo-animation-kit/`: 113 arquivos de recorte, com o original de cada pose.
- **Motor V3**, em `docs/marketing/aurudo-engine/`. Não é versionado. É JS, aprovado pelo dono em 09/12 e usado nos anúncios. Tem 38 partes aparadas:
  - cabeça e tronco separados;
  - braço com cotovelo e IK;
  - pernas vetoriais com joelho;
  - **rosto vetorial com 18 emoções, piscar e olhar**;
  - `evaluate(t)` puro (determinístico).

## 2. Código e animações existentes

| Arquivo | Técnica | Observação |
|---|---|---|
| `shared/widgets/aura/aurudo_idle.dart` | `Ticker` com três senoides (3,3 / 4,3 / 5,9 s) e gestos aleatórios com semente | Mexe o sprite inteiro: bob de 2,2%, rotação de 0,5°, escala Y de ±1,2%. O pivô é o centro, não os pés |
| `aurudo_illustration.dart` | Roteia a pose para o widget animado. A entrada é fade + escala de 0,92→1 em 350 ms, `easeOutCubic` | Sem antecipação nem overshoot |
| `aurudo_wave_animation.dart` | Uma junta no pulso (±8°) e uma no ombro (3°), 2 ciclos em 1,2 s, repetindo a cada 19–34 s | Pêndulo simétrico, sem cabeça nem corpo acompanhando |
| `aurudo_study_animation.dart` / `aurudo_thinking_animation.dart` | Toques de mão de 14° e 8° | Repetem o mesmo gesto, variando só a contagem |
| `aurudo_frustrated_animation.dart` | Rabisco e faíscas, tremor de 0,7%, uma vez | Sem recuperação |
| `features/aurudo_reaction/.../aurudo_celebrating_animation.dart` | Braço gira 6° e sobe cerca de 1 px, duas vezes | Quase imperceptível |
| `.../aurudo_farm_hands_animation.dart` | `CustomPainter` com cosseno de 0,9 s e esferas de Aura | O mais elaborado. Os braços sobem em V (não é o conceito do farmAura aprovado em 09/12) |
| `.../aurudo_mascot_view.dart` | Histórias de duas poses: segura 600 ms, depois `AnimatedSwitcher` de 180 ms | **Troca a imagem inteira com dissolve** entre silhuetas e canvas diferentes |
| `.../aurudo_level_up/streak/daily_goal_effect.dart` | Efeitos ao redor do mascote | O mascote fica estático |

Dependências de animação: nenhuma além do Flutter. Não há rive, lottie nem video_player.

## 3. Onde aparece

- Onboarding: só o passo 0, neutral a 72 px.
- Intro: neutral a 236 px e farm hands.
- Fim de quiz e de mapa: `AurudoReactionStage`.
- Resultado de simulado.
- Paywall: 5 poses.
- Termos legais, estados vazios (favoritos, revisar erros) e prática rápida.

**Não aparece** em:
- Home: um teste garante isso, em `home_page_test.dart:217`.
- Durante a questão.
- Trilhas, fichas, metas e loading: um comentário diz explicitamente que nunca aparece.

## 4. Por que parece "ilustração movida por código"

1. **O corpo é uma peça só.** A respiração e o idle escalam ou giram a imagem inteira pelo centro. Não há cabeça atrasando em relação ao tronco nem pés fixos no chão.
2. **O rosto é congelado.** As expressões só existem trocando a pose inteira, então ele não pisca, não olha e não reage sem trocar o desenho.
3. **Troca de pose por dissolve** (`aurudo_mascot_view.dart:95-107`). Duas silhuetas diferentes se sobrepõem por 180 ms, o que produz o fantasma clássico.
4. **Amplitudes de 1 a 8° numa única junta.** Num mascote de 72–160 px isso some. Quando aparece, parece um pêndulo, porque falta o movimento secundário: cabeça, corpo e outro braço.
5. **Nenhuma antecipação, overshoot ou follow-through.** As entradas são `easeOutCubic` de 0,92→1. Os controllers usam `Curves.linear` com seno aplicado à mão.
6. **Loops repetidos sem variação de forma** (study e thinking) e reações sem retorno ao idle (frustrated, celebrating).
7. **Custo por quadro (hipótese, não medido).** Camadas full-canvas de cerca de 800 px. `ResizeImage(AssetImage…)` é recriado no `build` a cada tick, e há `Opacity` fracionária na entrada (saveLayer).
8. **Pausa fora da tela.** Depende só de `TickerMode`, sem detectar a visibilidade real.

**Conclusão.** Ajustar curvas e durações do motor atual melhora pouco, porque o limite está na arte (partes) e não no código. A arte que resolve isso já existe, que é o rig V3. A decisão é **como levar o rig V3 para o app**: pré-renderizado ou em tempo real. Ver `03-ALTERNATIVAS_E_ARQUITETURA.md`.
