# 06. D2: fidelidade visual do Aurudo 3D

Data: 10/12/2026. Branch `feat/aurudo-2-motion`. Experimento: nada vai para produção.

## Objetivo

Manter o rig e todas as animações da D e aproximar o modelo da ilustração aprovada (`aurudo_neutral.webp`), que é mais carismática, arredondada e "de animação" do que o modelo D, que parecia um robô.

## Como foi feito

`tool/aurudo2/d/aurudo_model_d2.py` reconstrói só a geometria, os materiais e a luz. As juntas têm os mesmos nomes e posições da D, então `aurudo_anim.py` roda sem nenhuma alteração. Os 8 clipes foram renderizados de novo com o modelo D2: `MODEL=aurudo_d2 sh render_all.sh`.

| Pedido | D | D2 |
|---|---|---|
| Capacete fiel | elipsoide liso com um visor em caixa por cima | casca redonda maior, com abertura recortada (boolean) e moldura branca grossa (tubo em superelipse) em volta do visor |
| Visor com profundidade | caixa escura chapada | visor oval rebaixado dentro da moldura, verniz com reflexo e brilho de borda azul-violeta (fresnel) |
| Gola e traje | só um capuz fino | gola de traje (anel violeta escuro no pescoço) e capuz mais volumoso |
| Luvas arredondadas | antebraço, braço e mão em peças com emenda visível | braço em cápsulas cheias com bolas no ombro e no cotovelo (sem emenda), punho com faixa violeta, luva grande com dedos curtos e gordinhos |
| Botas orgânicas | caixa com placa de sola | bota arredondada com biqueira e sola azul em gota |
| Mochila | caixa escondida atrás do corpo | mochila mais larga, visível dos lados, com tampa violeta |
| Materiais e luz premium | plástico branco estourado e rims invisíveis | branco com verniz e leve subsurface; luz principal baixa e rims fortes, roxo à esquerda e azul à direita, como na ilustração |
| Cores vibrantes | roxo e azul pálidos | roxo (0.40, 0.10, 1.0) e azul da sola (0.10, 0.18, 1.0) saturados |
| Anel com o gradiente original | 2 cores | 3 paradas: magenta-violeta → azul → ciano, mais grosso e mais emissivo |
| Olhos com glow | glow 6 | glow 9 e cor mais lilás |
| Proporções | cabeça pequena, corpo magro | cabeça maior e mais larga, orelhas de gato, braços e tronco mais cheios |

Comparações (não versionadas): `docs/aurudo-2/videos/ref-x-D-x-D2.png` (ilustração | D | D2), `comparacao-D-x-D2-60fps.mp4` (mesma sequência sem cortes, D à esquerda e D2 à direita) e `d2-<clipe>-60fps.mp4`. Render: cerca de 0,4 s por quadro (o dobro da D, por causa do raytracing). WebP da D2: 16,6 MB, praticamente igual à D.

## O que ainda falta para chegar na ilustração

- **Saturação e "brilho de ilustração":** a ilustração tem um glow roxo e azul em volta de todo o contorno e brancos levemente lilás. No 3D com luz física, isso pede ajuste de cor (color grading) ou um passe de contorno no compositor. Não foi feito para não "pintar" o 3D sem aprovação.
- **Detalhes do capacete:** o recorte superior (padrão vazado) e os painéis ainda não existem.
- **Pose de repouso:** a ilustração é desenhada em 3/4, com a perna aberta e uma mão acenando. O repouso do rig é mais frontal e simétrico, então o personagem parece mais "em pé parado".
- **Proporção:** a cabeça e o corpo continuam presos às posições de junta da D, para não quebrar as animações. Uma cabeça ainda maior pediria reajustar as curvas de braço (os braços acima do capacete).
- **Aceno da entrada:** com o capacete maior, a mão que acena fica parcialmente atrás da cabeça. A curva do ombro no `entrance` precisa abrir mais na D2 (ajuste só de animação).
- O modelo continua sendo de primitivas. Um modelador num programa de escultura (Blender sculpt, Nomad) chegaria ao acabamento da arte. Agora há um esqueleto e animações prontos para receber essa malha.

## Image-to-3D: investigação

Pergunta: alguma ferramenta gera, a partir da ilustração, uma malha inicial mais fiel do que a modelagem procedural?

| Ferramenta | Licença | Roda nesta máquina (RTX 4070 Ti, 12 GB) | O que se espera para o Aurudo |
|---|---|---|---|
| TripoSR (VAST/Stability) | MIT | sim (~6 GB) | malha única fundida em segundos, textura de baixa resolução; costas inventadas |
| Stable Fast 3D (Stability) | Stability Community (grátis até US$ 1 mi/ano; modelo exige login no HF) | sim | parecido com TripoSR, com UV e textura melhores |
| TRELLIS (Microsoft) | MIT | no limite (oficial pede 16 GB; Windows é difícil) | a melhor geometria aberta para personagens estilizados |
| Hunyuan3D-2 / 2mini (Tencent) | Tencent Community (exclui UE, Reino Unido e Coreia do Sul; Brasil ok) | forma: sim (2mini); textura: compila rasterizador CUDA | muito boa forma, rosto e acessórios mais limpos |
| Meshy, Tripo, Rodin (serviços) | pagos/freemium | nuvem | boas formas, mas enviam a arte do mascote para terceiros |

Situação nesta sessão: o ambiente do TripoSR foi preparado em `C:\Users\lucas\tools\img23d` (venv isolado com PyTorch 2.6 + CUDA e o repositório clonado). **A execução foi bloqueada pela política de permissões desta sessão**, porque roda código de terceiros e baixa os pesos do modelo do Hugging Face. Nenhuma malha foi gerada, e não há resultado para comparar.

Expectativa técnica (a validar quando for liberado), por que provavelmente **não substitui** a modelagem e por que ainda vale testar:
- A saída é **uma malha única**: capacete, visor, corpo, braços e anel fundidos. Para animar, é preciso separar as peças à mão. O anel e a estrela, finos e soltos no ar, quase sempre saem quebrados ou grudados na cabeça.
- O rosto vem "pintado" na textura, e nós precisamos dele procedural (piscar, ^^, olhar). O visor teria de ser refeito.
- As costas e a mochila são inventadas pela rede, porque a ilustração só mostra a frente.
- **Uso realista:** como "argila" de referência. Importar a malha gerada no Blender, usar como guia de silhueta e volume (capacete, botas, luvas) e remodelar as peças limpas por cima, encaixando no rig existente. O rig e as animações não se perdem: as peças novas são parentadas às mesmas juntas.

Para testar, basta liberar a execução do TripoSR (ou do Hunyuan3D-2mini, que deve dar forma melhor). O teste leva cerca de 10 minutos.
