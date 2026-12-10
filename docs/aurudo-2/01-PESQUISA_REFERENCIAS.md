# Aurudo 2.0 — Pesquisa de referências (Enxovaly e Duolingo)

Pesquisa feita em 10/12/2026. Legenda: **[FATO]** confirmado com evidência direta; **[EVIDÊNCIA]** indício técnico concreto; **[HIPÓTESE]** inferência não comprovada.

Nenhum asset de terceiros foi copiado para o repositório. As medições foram feitas no navegador, sobre arquivos públicos servidos pelo site, e no vídeo enviado pelo dono.

## 1. Enxovaly

### 1.1 Fontes analisadas

- Vídeo do onboarding enviado pelo dono (`ssstwitter.com_1796927333937.mp4`): 480x784, H.264, 60 fps, 24,7 s, com trilha de áudio contínua (média −18 dB).
- Site `https://enxovaly.com/`: bundle público `assets/index-CV1tjZzo.js` (2,4 MB, React + Vite/TanStack), CSS e mídias servidas.
- O app Android (`app.enxovaly`) **não** foi instalado nem extraído. Não havia caminho legítimo sem conta Play num dispositivo de teste. Essa é a principal lacuna.

### 1.2 Respostas às 10 perguntas

**1. Que tecnologia usa?**
- [FATO, site] O site usa **vídeo pré-renderizado**: `hero-lia-pt-BR.webm` (VP9, 1292x1248, 5,04 s, 262 KB) e `.mp4` (H.264, 449 KB) como fallback. Os dois são gerados pelo FFmpeg (`Lavf62.12.102`).
- [FATO, site] No bundle não há Rive, Lottie, Three.js nem GSAP. As ocorrências de "rive" e "three" são texto comum, como "derive" e "three identical bathtubs".
- [EVIDÊNCIA, vídeo] O personagem é **3D renderizado**, com sombreamento suave tipo massinha, giro de 360° no eixo vertical (0,0–1,4 s) e oclusão real dos braços. Uma ilustração 2D recortada não faz isso.
- [HIPÓTESE] O app usa o mesmo pipeline: clipes 3D (Blender ou ferramenta de IA de vídeo sobre um modelo 3D), exportados como vídeo e tocados em sequência.

**2. Há evidência concreta?**
Sim, no site. É o componente `Gx` do bundle, a "LiaScene":
- `<img poster>`, depois `<video muted playsinline preload>` com `<source webm>` e `<source mp4>`, e por fim `<img end>`.
- Estados `poster`, `playing` e `rest`. O vídeo começa 350 ms após o load, ou quando 45% dele entra na tela (`IntersectionObserver`, threshold 0.45).
- O vídeo entra com `opacity 0 → 1` em **240 ms** sobre o poster. Como o poster é o primeiro quadro, a troca não aparece.
- Ao terminar, o vídeo é substituído por `end.webp` (o último quadro). O personagem fica parado sem um vídeo em loop.
- Um `cueAt` lê `video.currentTime` a cada `requestAnimationFrame` e dispara um callback num instante exato do clipe. É assim que a UI se sincroniza com a animação.
- Com `prefers-reduced-motion`, vai direto para o quadro final.

**3. Vídeo pré-renderizado ou tempo real?**
[FATO, site] Pré-renderizado. [EVIDÊNCIA, vídeo do app] Tudo indica o mesmo no app: os clipes têm sombreamento 3D idêntico ao do site, e as trocas de pose são cortes com fade.

**4. Como as cenas são conectadas?**
[EVIDÊNCIA, quadro a quadro] Por **fade-in rápido do clipe novo**, de ~4 a 6 quadros a 60 fps (≈ 70–100 ms). Em 7,0 s aparece um quadro com o clipe novo semitransparente e sem o anterior. Os clipes começam e terminam em poses parecidas (de frente, centralizado, mesma escala), então a troca rápida engana o olho. O vídeo não interpola uma pose na outra.

**5. Como o mascote interage com a UI?**
[EVIDÊNCIA] O personagem é um bloco de mídia dentro do layout, não flutua sobre a UI. Quando o formulário (bottom sheet) sobe, o personagem **encolhe ~40% e sobe para o espaço livre**. O texto desce e some atrás do sheet, e o clipe continua tocando durante a transição.

**6. Escala e posição?**
[EVIDÊNCIA, medido] É transformação 2D do contêiner, não da animação. Da folga à posição final: ~14 quadros (≈ 230 ms) com desaceleração forte (ease-out). A gravação tem um salto de quadros no início da transição, então não dá para medir o começo.

**7. Como ele fica vivo durante a espera?**
[EVIDÊNCIA] Cada clipe já inclui micro-movimentos: respirar, piscar, balançar e mexer o lápis. No app, enquanto o usuário digita, o clipe "escrevendo na prancheta" continua tocando. [FATO, site] Fora do vídeo, a Lia estática usa `lia-float`: `translateY(0 → −6 px)`, 3,6 s, `ease-in-out` forte, `alternate infinite`, e desliga com reduced motion.

**8. Mudanças de expressão?**
[EVIDÊNCIA] Fazem parte do clipe: piscar, olhos fechados de satisfação e boca em "o". Não há troca de rosto em tempo real. Cada intenção da fala tem seu próprio clipe: aceno, fita métrica, roupinha, óculos com prancheta e mãos juntas.

**9. Sincronia de falas, textos, poses e ações?**
- [EVIDÊNCIA] O texto aparece **palavra por palavra** (efeito karaokê: a palavra atual em roxo, as seguintes em cinza claro). O ritmo é de ~3–4 palavras/s.
- [EVIDÊNCIA] Cada frase dispara um clipe ao começar.
- [HIPÓTESE] O áudio contínuo pode ser locução com tempos por palavra (como o `cueAt` do site), mas não foi confirmado que é voz e não só música.

**10. O que podemos reproduzir?**
O que funciona no Enxovaly vem mais da **direção** do que da tecnologia:
1. Clipes curtos com começo e fim em pose "de repouso" compatível, para que qualquer clipe emende em qualquer outro.
2. Poster (1º quadro) e quadro final em imagem estática, para entrada e saída sem salto.
3. Fade de 70–240 ms entre clipes.
4. Personagem como bloco do layout, que encolhe e se reposiciona com ease-out quando a UI precisa de espaço.
5. Texto revelado em sincronia com a ação.
6. Micro-movimento permanente embutido em cada clipe.
7. Reduced motion pula direto para o quadro final.

Nada disso exige o personagem do Enxovaly nem os assets dele. A qualidade de "massinha 3D" exige um Aurudo 3D, que não temos (ver o documento 03).

## 2. Duolingo

Fontes oficiais: [blog.duolingo.com/world-character-visemes](https://blog.duolingo.com/world-character-visemes), [rive.app/blog/duolingo-s-ai-powered-video-call-brings-lily-to-life](https://rive.app/blog/duolingo-s-ai-powered-video-call-brings-lily-to-life), [rive.app/blog/creative-technologists-…](https://rive.app/blog/creative-technologists-duolingo-s-solution-to-the-designer-to-developer-handoff).

- [FATO] Usam **Rive**: arquivo `.riv` com state machine entregue aos engenheiros, escolhido por tamanho, integração e handoff. O Lottie também aparece num case da LottieFiles (só li o resumo).
- [FATO] **Tempo real, não vídeo.** A state machine mistura animações em execução.
- [FATO] Idle sem loop perceptível: **8 animações de cabeça × 8 de corpo = 64+ variações** neutras, combinadas.
- [FATO] Cabeça e corpo em artboards aninhados, que se movem de forma independente. A boca é uma camada paralela à pose.
- [FATO] Lip sync: fonema → viseme, com tempos vindos dos modelos de fala deles. Cada personagem tem ~20 bocas próprias.
- [FATO] Reação final conforme acerto ou erro. Tocar numa palavra faz o personagem falar. Se o aluno termina antes, ele para de falar.
- [FATO] O `.riv` da Lily tem < 1 MB.
- [FATO] Existe o cargo de "creative technologist", que monta a state machine e documenta os inputs entre animador e engenheiro.
- Não encontrado: bones e meshes, curvas, FPS, renderer e fallback em aparelho fraco.

**Lições aplicáveis ao Aurudo**
1. Camadas independentes: corpo, cabeça e rosto, cada uma com o próprio relógio.
2. Idle combinatório em vez de um loop único.
3. Estados com entrada e saída definidas, e reação como "estado final" que volta ao idle.
4. Um único arquivo ou motor por personagem, com inputs nomeados como contrato com a UI.

### Rive para Flutter (verificado em 10/12/2026)
- Pacote `rive` 0.14.11 (MIT), com suporte a Android, iOS, Web e desktop, sobre `rive_native` (exige Flutter ≥ 3.28).
- Editor: plano Free exporta com splash. Cadet custa US$ 9 por assento/mês e exporta sem splash. Um post do Rive sugere mudança nessa regra: **confirmar antes de assinar**.
- O Rive exige **trabalho artístico manual no editor**: rig, bones e timelines. Esse trabalho não pode ser gerado nesta sessão (ver 03).
