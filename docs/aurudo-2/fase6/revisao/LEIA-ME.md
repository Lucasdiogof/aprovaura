# Aurudo 2.0, Fase 6: pacote de revisão

Documento principal: `10-FASE6_ANIMACAO_HIBRIDA.md` (no ZIP, na raiz; no repositório, em `docs/aurudo-2/`).
Todo vídeo foi validado por ffprobe. A tabela completa (FPS e quadros reais) está em `metadados/ffprobe.tsv`.
Os vídeos E2 rodam a 24 fps nativos e os E1 a 60 fps nativos. Os comparativos lado a lado são renderizados a 60 fps, segurando os quadros, sem interpolar.

## Ordem de avaliação

1. **`poses-neutras/comparativo-poses-neutras-A-B-C-D.png`**: escolher a pose neutra oficial. A **A** é a provisória e a base de todos os clipes.
2. **`comparativos/demo-interacao-claro.mp4`** e **`-escuro.mp4`**: o Aurudo dentro de um cartão de questão, a 96, 140 e 200 px. A sequência é entrada, espera, acerto, erro, sequência, comemoração, interrupção, farm e volta ao idle. É o teste principal: "parece parte da interface?".
3. **`clipes/`**, cada ação isolada (`-claro.mp4`, `-escuro.mp4`; `.webm` tem transparência real):

   | Ordem | Clipe | Status |
   |---|---|---|
   | 1 | `e2-aceno` | Candidato |
   | 2 | `e2-acolhe` | Candidato (erro/incentivo, polegar para cima) |
   | 3 | `e2-idle` e `e1-idle` | Comparar os dois idles. E1 é leve e roda em tempo real |
   | 4 | `e1-acerto` e `e1-erro` | Reações curtas do E1 sobre a pose neutra |
   | 5 | `e2-entrada-lateral` e `e2-entrada-por-baixo` | Entradas |
   | 6 | `e2-comemora` (rodada 2) e `e2-comemora-alt-r1s202` (rodada 1) | Sem o punho erguido. Ver o doc |
   | 7 | `e2-farm-NAO-APROVADO` | O gesto de farm ainda não está correto. Mostrado só para referência |

4. **`comparativos/protecao-facial-antes-depois-*.mp4`**: rosto gerado pela IA (esquerda) × rosto do original reprojetado no visor (direita).
5. **`comparativos/fundo-variavel-*.mp4`**: o mesmo clipe sobre branco, escuro, roxo, verde, gradiente, cards e xadrez, para checar a transparência.
6. **`comparativos/fps-24-30-60-aceno.mp4`**: o RIFE interpola 24 → 30 → 60 fps. Olhar mão, rosto, anel e brilho.
7. **`comparativos/flf2v-14b-*`** (se presente): teste do Wan 2.1 FLF2V-14B quantizado.
8. **`descartados/`**: exemplos do que a triagem ou a revisão visual rejeitou e por quê (nome do arquivo).
9. **`lab/index.html`**: laboratório interativo. Abrir no navegador a partir desta pasta, porque ele lê `../clipes/*.webm`. Tem botões de eventos, troca de tamanho e tema e idle E1/E2.
10. **`metadados/`**:
    - parâmetros completos de cada geração usada (`*.json`: modelo, prompt, negativo, seed, passos, tamanho, tempo, VRAM);
    - triagem automática (`triagem.tsv`);
    - ffprobe de todos os vídeos.
11. **`scripts/`**: o código que gerou tudo (Python e bash). Não inclui pesos nem ambientes.

## O que NÃO está aprovado

Nada foi integrado ao app. A pose neutra é provisória. Farm não está aprovado. A comemoração não tem o punho erguido. Nada foi testado em Android/iOS.
