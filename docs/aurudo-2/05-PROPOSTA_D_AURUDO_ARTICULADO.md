# 05. Proposta D: Aurudo 3D articulado

Data: 10/12/2026. Branch `feat/aurudo-2-motion`. Fase 2 (qualidade artística e corpo inteiro).

## 1. Por que a C não basta

A proposta C anima o rig V3, que é 2D por recortes: cada peça é um desenho fixo visto de frente. Por isso:

- o corpo mantém sempre a mesma pose base, e só braços, olhos e expressões variam;
- não dá para girar o corpo, mostrar perfil ou costas, nem dobrar as pernas de verdade, já que a perna é um desenho só;
- cada pose nova (mão aberta num ângulo diferente, por exemplo) exige arte nova desenhada à mão. Os "pops" de troca de arte da fase 1 vêm daí.

60 fps e transições suaves não resolvem isso. O limite está no rig, não na interpolação.

## 2. O que a proposta D é

Um Aurudo 3D modelado por script no Blender, com o esqueleto inteiro articulado. As animações são produzidas fora do app e renderizadas em vídeo ou WebP com alfa. O Flutter só reproduz os clipes, com o mesmo player da fase 1.

| Parte | Como foi feita |
|---|---|
| Modelo | Primitivas paramétricas (elipsoides, caixas arredondadas, toros) ajustadas por comparação com `aurudo_neutral.webp`. Visor, capacete, orelhas, fones, anel, estrela, moletom com o logo recortado da arte original, mochila com alças, short, luvas com 3 dedos e polegar, botas com sola índigo |
| Rosto | Shader procedural no visor: olhos ovais ou em arco (^^), piscada, direção do olhar, pálpebra inclinada (compreensão), sorriso e boca aberta. Tudo animável quadro a quadro, sem trocar arte |
| Esqueleto | 27 juntas: raiz, quadril, tórax, pescoço, cabeça, anel, estrela, ombros, cotovelos, punhos, 3 dedos e polegar por mão, quadris, joelhos e tornozelos |
| Pernas | IK analítica de 2 ossos: os pés ficam plantados no chão, e o peso, o agachamento e a caminhada dobram os joelhos sozinhos |
| Animação | Poses-chave com curvas de easing por trecho (antecipação, ultrapassagem, chegada suave), mais camadas procedurais (respiração, transferência de peso, molas no anel). Gravada quadro a quadro a 60 fps |
| Render | Eevee (GPU), 720x720, cerca de 0,2 s por quadro numa RTX 4070 Ti; glow do compositor só sobre o passe de emissão, com o alfa preservado |

Arquivos: `tool/aurudo2/d/` (`aurudo_model.py`, `aurudo_anim.py`, `glow.py`, `render_all.sh`, `pack_d.py`, `still.py`, `still_at.py`, `sheets.sh`, `logo.png`).

## 3. O que o rig D consegue (checklist do pedido)

| Movimento | Situação | Onde aparece |
|---|---|---|
| Girar fisicamente | Sim (360° no ar, perfil e costas renderizados) | `celebrate_big` |
| Caminhar | Sim (passos alternados, pés plantados, balanço do quadril, braços opostos) | `entrance` |
| Flexionar as pernas | Sim (IK) | todos: agachamento, aterrissagem, peso no idle |
| Ombros, cotovelos e pulsos | Sim, independentes | aceno, farm, acolhimento |
| Postura do tronco | Sim (inclina, torce, respira) | todos |
| Inclinar a cabeça e olhar em direções diferentes | Sim (cabeça e olhos separados; o olhar lidera, a cabeça segue) | idle, acolhimento |
| Pular | Sim, com agachamento, impulso, voo, aterrissagem com amortecimento e recuperação | `celebrate`, `celebrate_big` |
| Sentar e levantar | Viável no rig (quadril e joelhos por IK), sem clipe nesta etapa | — |
| Interagir com objetos | Viável (objetos filhos da mão, como o notebook do motor A), sem clipe nesta etapa | — |

## 4. Ferramentas avaliadas

Prioridade dada a ferramentas gratuitas e open source.

| Ferramenta | Tipo | Licença ou custo | Resultado |
|---|---|---|---|
| **Blender 5.3** (Eevee, Python) | Modelagem, rig, animação e render | GPL, gratuito | **Usado.** Tudo por script, reproduzível a partir do repositório |
| Rigify (do próprio Blender) | Auto-rig humanoide | GPL | Não usado: o Aurudo tem peças rígidas, e juntas simples (Empties) com IK própria resolveram sem pesos de malha |
| Mixamo / AccuRIG | Auto-rig e biblioteca de movimentos | Gratuitos, com conta | Não usados: pensados para proporção humana; o Aurudo tem cabeça do tamanho do corpo e braços curtos, então o movimento redirecionado atravessaria o capacete |
| TRELLIS, Hunyuan3D, TripoSR, Stable Fast 3D, InstantMesh | Imagem para 3D | Abertos, cada um com licença própria (do MIT a licenças comunitárias com restrições de região ou faturamento) | **Não testados nesta etapa.** Geram uma malha única e fundida, com as costas inventadas, textura de baixa resolução e sem separação de membros. Para animar, seria preciso retopologia e segmentação manual. Arriscam a identidade (rosto, logo, proporções), que aqui é inegociável |
| Meshy, Tripo, Rodin | Imagem para 3D | Pagos (freemium) | Mesmas limitações; descartados antes dos gratuitos |
| Captura de movimento por vídeo (FreeMoCap, Rokoko Video, DeepMotion) | Movimento a partir de referência | Do gratuito ao pago | Úteis só como referência de tempo e arco; retargeting para a proporção chibi exige retrabalho |
| Rive / Spine / Live2D / Inochi2D | 2D com deformação de malha | Rive e Inochi2D gratuitos; Spine pago; Live2D grátis para pequenos | Ótimos para o "2,5D" (rosto e corpo deformando), mas exigem editor gráfico e um animador. Não dá para automatizar por script como no Blender |

Conclusão: o caminho de melhor relação qualidade e controle foi um modelo próprio, construído a partir da arte aprovada, em vez de gerado por IA a partir de imagem.

## 5. Clipes produzidos (atuação)

| Clipe | Duração | Intenção | O que acontece no corpo |
|---|---|---|---|
| `idle` (loop) | 6,0 s | presente, calmo, atento | respiração no tórax, peso passa de uma perna para a outra (joelhos dobram por IK), cabeça segue o olhar com atraso, piscadas em intervalos irregulares, anel com mola |
| `entrance` | 5,4 s | chegar e cumprimentar | entra caminhando de perfil (passos alternados, braços opostos), os olhos e depois a cabeça viram para o estudante antes do corpo, freia com peso, vira de frente, olhos ^^ trocados dentro de uma piscada, aceno com o braço por fora do capacete |
| `celebrate` (acerto) | 2,0 s | "isso!" discreto | agacha, pequeno salto, punho direito sobe com o cotovelo dobrado, aterrissa com amortecimento e um quique, volta ao repouso |
| `celebrate_big` (conquista) | 3,2 s | euforia | antecipação funda, salto alto com giro de 360°, os dois braços sobem, aterrissa com squash, dois pulinhos com os punhos batendo no ritmo, relaxa |
| `comfort` (erro) | 3,8 s | "tudo bem, vamos de novo" | cabeça inclina, pálpebras em arco empático, olhar para o estudante, mão estendida com a palma para cima, aceno de cabeça e retorno gradual à confiança (olhos ^^ no fim) |
| `farm_in` / `farm_loop` / `farm_out` | 0,8 / 3,2 / 0,8 s | confiante, ritmado | tronco ereto, cotovelos junto ao corpo, antebraços à frente, palmas para cima; mãos alternam na vertical (uma sobe, a outra desce) com o pulso acompanhando; entrada, loop sem emenda e saída encadeados |

Vídeos 60 fps (fundo claro, não versionados): `docs/aurudo-2/videos/d-<clipe>-60fps.mp4` e `d-sequencia-sem-cortes-60fps.mp4` (encadeamento com o mesmo fade de 100 ms do player). Laboratório: `comparacao-A-x-C-x-D-web.mp4` (as três propostas recebendo o mesmo comando ao mesmo tempo, fundo claro e escuro) e `d-interacao-web.mp4` (quiz: entra caminhando, erro acolhe, 3 acertos levam à conquista e ao farm).

## 6. Formatos medidos (arquivos reais, 360 px, 8 clipes, 1.517 quadros)

| Formato | Total | Reprodução testada | Observação |
|---|---|---|---|
| WebP animado 60 fps (q75) | 16,0 MB | Flutter web (lab), sem erro | o que o lab usa hoje; decodificação ~1 ms/quadro |
| WebP animado 30 fps | 8,3 MB | não | metade do tamanho, perde a fluidez pedida |
| Sprite sheet WebP 180 px | 6,4 MB | não | resolução baixa demais para o tamanho de tela usado |
| **VP9 com alfa (WebM)** | **2,8 MB** | **Chrome: alfa real sobre claro e escuro, 1 quadro perdido em 444** | Android decodifica VP9 nativamente (alfa precisa de player que leia o canal extra); iOS/Safari não tem VP9 com alfa |
| H.264 com alfa empilhado (cor em cima, alfa embaixo) | **0,64 MB** | decodificado e reconstruído por script: erro médio 0,3 % por pixel, sem diferença visível | universal (Android, iOS, web), mas exige um shader de 10 linhas para juntar cor e alfa |
| HEVC com alfa | não gerado | — | o libx265 do ffmpeg deste Windows não codifica a camada de alfa; só o encoder da Apple (macOS) gera. Fica para quando houver Mac |

A estimativa de "menos de 5 MB" está **comprovada para VP9 com alfa (2,8 MB) e para H.264 empilhado (0,64 MB)**, ambos com arquivos reais. Fidelidade do VP9: erro médio 0,2 %. A reprodução no Android e iOS ainda **não foi testada em aparelho**.

## 7. Desempenho (lab web, Chrome, máquina de desenvolvimento)

- UI a 239–240 fps, build 0,6–0,9 ms, raster 0,8–1,0 ms com os três personagens animando juntos.
- Espera de decodificação: C 0,7–1,0 ms/quadro, D 1,0–1,2 ms/quadro. Quadros pulados: 9 em 3.623 numa sequência de 60 s com trocas rápidas.
- Nenhum erro de console. A correção de concorrência da fase 1 continua valendo (o teste de troca rápida passa).
- Não medido: memória, bateria e decodificação em celular real.

## 8. Análise artística (honesta)

O que a D entrega que A e C não entregam:
- o corpo **realmente se move**: joelhos dobram ao pousar e ao transferir peso, o tronco gira e inclina, os ombros e cotovelos trabalham separados, a cabeça segue o olhar com atraso;
- **giro físico** (perfil e costas) e **caminhada** de verdade;
- antecipação, ultrapassagem, amortecimento e recuperação em todos os clipes;
- o rosto não troca de arte: piscar, olhar, ^^ e empatia são contínuos.

Onde a D ainda perde para a ilustração (A e C):
- **é uma interpretação 3D do Aurudo, não a ilustração animada.** O rosto, as cores, o anel, a estrela e a roupa estão lá, mas o capacete é mais liso (sem o recorte superior), o branco fica mais "plástico" e menos saturado, e os braços são segmentados;
- o glow é mais contido que o do desenho;
- o personagem aparece um pouco menor no quadro (enquadramento de câmera fixo);
- falta o acabamento de um modelador: este modelo foi construído por script, em primitivas, numa tarde.

Em síntese: a D resolve o problema pedido (movimento corporal completo e atuação) e prova a tecnologia, mas **não substitui a arte aprovada sem um passo de modelagem profissional** que traga o modelo para o nível da ilustração.

## 9. Limitações

- Sentar com notebook e interação com objetos não foram feitos (o rig suporta).
- Sem teste em aparelho Android/iOS; HEVC com alfa não produzido.
- Image-to-3D não foi experimentado (motivos na seção 4).
- O emulador é compartilhado com outra automação; as medições foram só na web.

## 10. Recomendação

1. **Adotar a direção D (3D articulado pré-renderizado)** para as animações principais. É a única que entrega corpo inteiro e atuação; o custo em tempo de execução é o mesmo da C.
2. **Antes de produção, encomendar (ou fazer) a modelagem final** a partir deste rig: capacete com o recorte, materiais com o brilho da ilustração, mãos mais orgânicas. O script, o esqueleto e as animações são reaproveitados: trocam-se as malhas, não a animação.
3. **Formato de entrega:** H.264 com alfa empilhado (0,64 MB para os 8 clipes, toca em qualquer aparelho) com um shader no Flutter; VP9 com alfa como alternativa na web. Validar em aparelho antes de decidir.
4. Manter o motor A para as poses estáticas e cenas com objetos (notebook) até a D ter esses clipes.

## 11. Como reproduzir

```
cd tool/aurudo2/d
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python aurudo_model.py -- aurudo_d.blend logo.png
sh render_all.sh                      # ~6 min numa RTX 4070 Ti; quadros em tool/aurudo2/_frames/d_<clipe>
cd ../../.. && python -I tool/aurudo2/d/pack_d.py --formats   # WebP do lab, vídeos e medições
```
