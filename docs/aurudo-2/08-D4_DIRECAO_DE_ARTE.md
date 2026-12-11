# 08. D4: laboratório de direção de arte (personagem estilizado)

Data: 10/12/2026. Branch `feat/aurudo-2-motion`. Nada integrado ao app. **Nenhuma versão foi escolhida: a decisão é sua.**

## Mudança de direção

- A D3 (malha de IA) foi preservada como experimento técnico e saiu da linha principal.
- A D4 parte da D2 e reaproveita a geometria procedural, o rig, o rosto procedural, a biblioteca de poses e animações, o render e a exportação.
- Só mudam a direção de arte (materiais, luz, proporções, peças, olhos) e as poses de avaliação.
- Nenhum clipe da biblioteca foi re-renderizado. Esta fase gerou apenas imagens estáticas e uma demonstração curta.

## As quatro propostas

| | D4-A Soft Cartoon | D4-B Toy Premium | D4-C Cartoon Expressivo | D4-D Original Refinado |
|---|---|---|---|---|
| Ideia | macio, simples, simpático | brinquedo colecionável | personalidade primeiro | máxima fidelidade à ilustração |
| Material | fosco (rug. 0,62), sem verniz, subsuperfície forte | plástico acetinado com verniz suave | semifosco | acetinado, verniz leve |
| Luz | difusa, quase sem sombra, ambiente claro | estúdio de produto: luz principal pequena, contraste e sombra definidos | intermediária | a da D2 com os contornos coloridos reduzidos à metade |
| Cores | pastel (lilás claro, short arroxeado) | saturadas (roxo puro, sola azul viva) | roxo médio | as da ilustração |
| Cabeça / olhos | 1,10× / olhos maiores | 1,00× / olhos da D2 | **1,30× / olhos muito maiores** | 1,06× / olhos um pouco maiores |
| Luvas / botas | 1,25× / 1,18× | 1,22× / 1,12×, sola grossa | **1,55× / 1,32×**, corpo 0,86× | 1,15× / 1,12×, sola azul grossa |
| Peças | sem gola, alças, tampa da mochila nem barra (menos segmentação) | todas, mais definidas, corpo 1,08× | sem barra e alças | todas; orelhas 1,18× |
| Glow | 0,5 | 0,75 | 0,65 | 0,8 |

Ajustes comuns às quatro:
- **luzes em disco**: o visor reflete manchas redondas e suaves, não retângulos;
- **verniz do visor reduzido**: menos espelho;
- **dedos mais gordos e sobrepostos**: a mão lê como luva macia, não como bolinhas;
- **anel mais baixo**: passa abaixo da linha dos olhos;
- **braços 15–25 % mais longos**, sem diminuir o capacete. Assim o punho da comemoração e a mão do aceno saem da silhueta do capacete. Com os braços da D2, qualquer braço erguido ficava escondido atrás da cabeça.

## Poses de avaliação

Ficam em `tool/aurudo2/d/poses.py`, no conjunto `SET_D4`:
- **repouso natural**: peso numa perna, cabeça inclinada, cotovelos dobrados;
- **3/4**: corpo girado, cabeça voltada para a câmera;
- **sorrindo**: olhos felizes, boca aberta, mãos à frente;
- **acenando**: o aceno corrigido da fase 3;
- **comemorando**: punho erguido ao lado do capacete e outro punho à frente, como na ilustração;
- **farmando aura**.

## Arquivos para avaliar (`docs/aurudo-2/d4/`)

| Arquivo | O que mostra |
|---|---|
| `comparativo-D4-claro.png` / `-escuro.png` | Original × D2 × D4-A/B/C/D nas 6 poses, mesma câmera, mesma escala |
| `grande-<versão>-claro.png` / `-escuro.png` | repouso e 3/4 em 1024 px por versão |
| `tamanhos-do-app.png` | 96, 140 e 200 px, fundo claro e escuro |
| `poses/<versão>/*.png` | cada pose em 1024×1024 com alfa |
| `videos/d4-idle-aceno-60fps.mp4` | demonstração curta de idle + aceno das 5 versões, claro e escuro |

## Como regenerar

```
sh tool/aurudo2/d4/render_d4.sh          # gera os 4 .blend e as 6 poses de cada um (e da D2)
python tool/aurudo2/d4/sheet_d4.py docs/aurudo-2/d4 lib/assets/mascot
sh tool/aurudo2/d4/demo.sh                # idle + aceno curtos
python tool/aurudo2/d4/demo_video.py tool/aurudo2/_frames/d4demo docs/aurudo-2/videos/d4-idle-aceno-60fps.mp4
```

- Para mudar uma proposta, edite o dicionário `STYLES` em `tool/aurudo2/d4/aurudo_model_d4.py`: materiais, luz, escalas, peças ocultas e tamanho do rosto.
- Os `.blend` da D4 usam as mesmas juntas. Depois da escolha, `render_all.sh` e `pack_d.py` geram a biblioteca completa sem mudança de código (`MODEL=../d4/aurudo_d4_x`).

## Limites honestos

- As quatro propostas compartilham a mesma topologia procedural. As diferenças são de proporção, material, luz e simplificação, não de modelagem nova.
- Um acabamento de mascote de estúdio (luva com dedos esculpidos, capacete com moldura única e botas modeladas em uma peça) pede modelagem manual sobre a direção escolhida.
- A ilustração original não tem vistas de 3/4 nem expressões isoladas; essas células do comparativo ficam vazias.
- Na D4-C, a cabeça 1,30× ainda cobre parte do punho erguido. Se essa for a escolhida, a comemoração precisa de outra pose, com o braço mais aberto.
- Android e iOS continuam pendentes até haver os ambientes.

## Alternativa 2D / 2.5D

- O 3D não é exigência. A proposta C do lab já é um rig 2D da própria ilustração. Um caminho 2.5D profissional seria recortar a ilustração em camadas: capacete, visor, rosto, braços, mãos, pernas, mochila e anel. As camadas seriam animadas com deformação de malha num editor de animação 2D com exportação para Flutter, ou pré-renderizadas no mesmo pipeline de alfa.
- Vantagem: fidelidade total ao desenho aprovado.
- Custo: a arte precisa ser redesenhada em partes, porque a ilustração atual é uma imagem única, e giros de 3/4 ou de costas ficam limitados.
- Recomendação: decidir depois da sua avaliação das quatro D4. Se nenhuma convencer, o 2.5D é o próximo teste.
