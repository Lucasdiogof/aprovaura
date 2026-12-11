# 07. D3: image-to-3D, modelo mestre e formatos de produção

Data: 10/12/2026. Branch `feat/aurudo-2-motion`. Experimento: nada integrado ao app.

## 1. Image-to-3D: o que roda nesta máquina

Máquina: RTX 4070 Ti (12 GB), 64 GB de RAM, Windows 11. Todos rodaram localmente e de graça, em ambientes isolados (`C:\Users\lucas\tools\img23d`, fora do repositório).

| Ferramenta | Procedência e licença | Pesos | Rodou? | Tempo | VRAM pico | Resultado para o Aurudo |
|---|---|---|---|---|---|---|
| **TripoSR** | `VAST-AI-Research/TripoSR` (commit 107cefd), MIT | `stabilityai/TripoSR` (MIT) + `facebook/dino-vitb16`; `.ckpt` carregado com `weights_only` (PyTorch 2.6) | **sim** | 35 s | 3,0 GB | silhueta frontal fiel (cabeça, braço acenando, botas), superfície irregular, rosto esculpido na malha, **costas inventadas** (um volume enorme atrás da cabeça), anel fundido |
| **Hunyuan3D-2mini** (só forma) | `Tencent-Hunyuan/Hunyuan3D-2` (commit f8db630), Tencent Hunyuan 3D 2.0 Community License (não vale na UE, no Reino Unido e na Coreia do Sul; vale no Brasil) | `tencent/Hunyuan3D-2mini`, safetensors | **sim** | 46 s | 4,6 GB | **a melhor forma**: capacete redondo com moldura e visor rebaixado, orelhas, mão acenando, luvas, botas e mochila plausíveis, superfície limpa; o anel sai como disco fino |
| **Hunyuan3D-2mv** (multivista) | idem | `tencent/Hunyuan3D-2mv`, safetensors | **sim** | 204 s | 5,7 GB | frente = ilustração, lado e costas = renders da D2: capacete mais redondo e costas coerentes com o desenho da D2 em vez de inventadas |
| Hunyuan3D-2 (textura) | idem | — | não testado | — | — | exige compilar rasterizador CUDA (`custom_rasterizer`) no Windows; dispensável: as cores vêm da ilustração projetada |
| Stable Fast 3D / SPAR3D (Stability) | Stability Community License | modelo **restrito** no Hugging Face (login e aceite de termos) | não | — | — | precisa da sua conta HF; não acessado |
| TRELLIS (Microsoft) | MIT | ~16 GB recomendados; spconv, kaolin, nvdiffrast, xformers no Windows | não | — | — | provavelmente não cabe nos 12 GB sem ajustes; instalação pesada no Windows |
| TripoSG / Hi3DGen | MIT / acadêmico | — | não | — | — | alternativas recentes com boa forma estilizada; próximos candidatos |

Comparativo das malhas (em argila, 4 vistas): `docs/aurudo-2/vistas/malhas-ia.png`. Scripts: `tool/aurudo2/d3/img23d_triposr.py`, `img23d_hunyuan.py` e `mesh_views.py`. Nenhum dos scripts modifica o repositório original da ferramenta. O `torchmcubes` foi trocado por PyMCubes e o rembg dispensado, porque a arte já tem alfa.

**Conclusão:** o Hunyuan3D-2 é a ferramenta útil. Ele captura volumetria, proporções, capacete, visor, luvas e botas melhor do que a modelagem procedural. O TripoSR não serve como base.

## 2. D3: híbrido IA + rig

`tool/aurudo2/d3/aurudo_model_d3.py` monta a D3 assim:
1. constrói a D2 (rig, braços, mãos, pernas, rosto procedural, anel, estrela, luz);
2. importa a malha do Hunyuan, reduz para cerca de 220 mil faces e encaixa pela altura do capacete (sola em z=0);
3. projeta a **ilustração original de frente** como cor. Onde a arte é transparente ou a face não está de frente, usa o branco-lilás do traje; a mochila fica roxa;
4. recorta a malha em peças **rígidas** presas às juntas: cabeça (capacete), tórax (moletom e mochila) e cada bota. Esconde as peças equivalentes da D2;
5. empurra o visor procedural para dentro da abertura do capacete.

O rig e **todas** as animações continuam valendo sem nenhuma alteração.

**Resultado honesto:**
- **De frente e em 3/4, é a versão mais próxima da arte:** volume do capacete, capuz, logo, botas com sola azul e proporção atarracada.
- **De lado e de costas, não está pronta:** a malha da IA traz o anel e as orelhas fundidos à cabeça. O recorte deixa lascas e buracos, e a cor projetada de frente fica esticada nas laterais. No giro de 360° da conquista e na caminhada de perfil isso aparece.
- A geometria não é limpa (malha triangulada da IA, sem topologia de animação). Por isso foi usada só em peças rígidas, sem deformação.

**Para a D3 virar o modelo final** é preciso um passo manual no Blender, de 1 a 2 dias de um modelador:
- usar a malha do Hunyuan como guia (ou retopologizar por cima dela);
- separar e fechar capacete, orelhas, fones, tronco, mochila e botas;
- descartar o anel da IA;
- pintar a textura em vez de projetar.

Depois disso, basta parentar as peças às mesmas juntas: o rig e as animações já estão prontos. Uma etapa automática de limpeza (remover o anel, fechar os buracos) é possível, mas não foi feita aqui.

## 3. Modelo mestre

Arquivos-fonte em `tool/aurudo2/d/` e `tool/aurudo2/d3/`:

| Parte | Onde | Como editar |
|---|---|---|
| Geometria e materiais | `aurudo_model.py` (D), `aurudo_model_d2.py` (D2), `d3/aurudo_model_d3.py` (D3) | parâmetros e funções de peça; o `.blend` é regenerado pelo script |
| Esqueleto (27 juntas) | criado pelo script de modelo; nomes e posições são o contrato com a animação | não renomear juntas; peças novas são filhas das mesmas juntas |
| IK das pernas | `aurudo_anim.py` (`_leg`, `stance_feet`, `walk_feet`) | pés no mundo; o joelho se resolve sozinho |
| Controles independentes | `Rig.set(pose)` com chaves `junta.eixo` (ex.: `shoulder.R.ry`) e `curl.L/R` para os dedos | cada membro é um canal separado |
| Rosto (olhos, pálpebras, boca, glow) | nós de valor no material `visor` (`eye_open`, `happy`, `look_x/y`, `lid`, `lid_tilt`, `smile`, `mouth_open`, `glow`) | animáveis como qualquer canal |
| Luz e câmera | `setup_scene` (D) e `lights` (D2) | câmera de 85 mm do app; `d3/turnaround.py` gira o personagem para as vistas |
| **Biblioteca de poses** | `d/poses.py` (`POSES`: repouso, caminhada, aceno, comemoração, antecipação, conquista no ar, punhos, acolhimento, farm, 3/4) | nova pose = nova entrada; render: `blender -b <modelo>.blend --python glow.py --python poses.py -- <pasta>` |
| **Biblioteca de animações** | `d/aurudo_anim.py` (`CLIPS`: idle, entrance, celebrate, celebrate_big, comfort, farm_in/loop/out) | uma função `clip_x(rig, t)` por animação: poses-chave + easing + camadas de vida |
| Pipeline de render | `d/render_all.sh` (`MODEL=aurudo_d2` ou `aurudo_d3`), `d/glow.py` (glow com alfa) | PNG RGBA 720x720 a 60 fps |
| Exportação com transparência | `d/pack_d.py [--model d2|d3] [--formats]` | WebP alfa do lab, VP9 com alfa, H.264 com alfa empilhado, vídeos de prévia |

Para criar uma animação nova sem reconstruir o personagem: escrever `clip_nova(rig, t)` em `aurudo_anim.py`, registrar em `CLIPS` e rodar `render_all.sh nova` e `pack_d.py`. O mesmo clipe sai em D, D2 e D3.

Limite atual: o rig usa Empties controlados por script, não uma Armature do Blender. Funciona e é reproduzível, mas um animador que prefira animar à mão na interface do Blender (com a timeline e o Pose Library nativo) precisaria de uma Armature. A conversão é mecânica (as mesmas juntas viram ossos) e é o próximo passo natural do modelo mestre.

## 4. Animações nesta fase

- **Aceno corrigido sem diminuir o capacete:** o braço fica quase na horizontal e levemente à frente, com o antebraço em pé e o pulso inclinado. A mão aberta acena abaixo da aba e à frente do capacete, como na ilustração. Antes, a abdução de 108° levava a mão para trás da cabeça.
- As demais animações seguem as da fase 2. O refinamento de idle, caminhada, comemoração, acolhimento e farm continua pendente (ver seção 6).

## 5. Formatos de produção: player experimental

`tool/aurudo2/player/stacked_player.html` é um player web com shader WebGL que reconstrói a transparência do H.264 empilhado (cor premultiplicada em cima, alfa embaixo). Ele roda lado a lado com o VP9 com alfa nativo. Para rodar: `python -m http.server` em `tool/aurudo2` e abrir `player/stacked_player.html?dir=../_frames/_formats`.

Medições no Chrome desktop (RTX 4070 Ti), clipes da D a 360 px:

| Medida | H.264 empilhado + shader | VP9 com alfa |
|---|---|---|
| Início da reprodução (primeiro carregamento) | 202 ms | 14 ms |
| Início nas trocas seguintes | 11–17 ms | 12–16 ms |
| Fluidez | 59,7–60,2 quadros/s | 59,6–60,5 quadros/s |
| Quadros perdidos | 0 em todos os clipes | 0 (1 no idle) |
| Troca rápida (8 clipes a cada 120 ms) | sem erro, 0 perdidos | sem erro, 0 perdidos |
| Heap JS | 1,0–1,7 MB | (mesmo processo) |
| Transparência e bordas | correta sobre claro e escuro; erro médio 0,3 % no pixel | correta; erro médio 0,2 % |
| Tamanho (8 clipes) | **0,64 MB** | 2,8 MB |

Não medido e por quê:
- **Android:** o Chrome do emulador parou na tela de primeiro uso, que exige aceitar os Termos do Google. Não aceitei sem a sua autorização. O emulador também usa GPU por software, então as medidas de fluidez dele não valeriam.
- **iOS:** sem Mac nem iPhone nesta máquina.
- **CPU, GPU e bateria por processo:** ficam para um aparelho físico.

Caminho para Flutter, quando chegar a hora: o `video_player` desenha numa `Texture`, que o `FragmentShader` do Flutter não lê. As opções são:
- (a) plugin nativo que aplica o shader no próprio SurfaceTexture (ExoPlayer/AVPlayer + GL/Metal), que é o mais eficiente;
- (b) na web, `HtmlElementView` com este player;
- (c) VP9 com alfa direto no Android, se o decodificador do aparelho suportar o canal de alfa, e HEVC com alfa no iOS.

## 6. Pendências desta fase

- Assets do lab em 720 px para a aba Personagem: os de 360 px ficam suaves no modo "Grande".

- Limpeza manual (ou semiautomática) da malha da D3 para lateral e costas.
- Converter o rig para Armature (modelo mestre editável à mão).
- Refinar a atuação de idle, caminhada, comemoração, acolhimento e farm.
- Medir em aparelho Android físico e em iOS.
- Testar TripoSG e TRELLIS se a D3 seguir pela IA.
