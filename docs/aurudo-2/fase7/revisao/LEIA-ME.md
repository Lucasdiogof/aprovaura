# Aurudo 2.0, Fase 7: pacote de revisão

Documento principal: `11-FASE7_REFINAMENTO_E_VALIDACAO.md` (no ZIP, na raiz; no repositório, em `docs/aurudo-2/`).
Este pacote traz só material novo. Os clipes que não mudaram desde a fase 6 (idle E1/E2, acerto E1, erro E1) ficam no pacote da fase 6.
Todo vídeo foi validado por ffprobe (`metadados/ffprobe.tsv`). E2 roda a 24 fps e E1 a 60 fps, sem interpolação.

## Ordem de avaliação

1. **`expressoes/expressoes.png`**: as 7 expressões montadas com os traços originais. Os `*.png` avulsos são as camadas de rosto (só o rosto, com transparência).
2. **`clipes/`**: expressões aplicadas nos clipes aprovados (`-claro.mp4`, `-escuro.mp4`; o `.webm` tem alfa).
   - `e2-acolhe-compreensivo`: compreensivo e depois confiante (incentivo).
   - `e2-comemora-empolgado`.
   - `e2-aceno-expressoes`: feliz, com uma piscadela.
   - `e2-entrada-lateral` e `e2-entrada-por-baixo`: rosto corrigido; terminam exatamente no quadro 0 do idle.
3. **`comparativos/`**: antes (fase 6) e depois (fase 7) de acolhimento, comemoração e entradas.
4. **`farm/`**: farm definitivo pelo rig em camadas, a 60 fps: `e1-farm-in`, `e1-farm-loop` (loop exato), `e1-farm-out` e `e1-farm-sequencia-completa`. `pose-base-farm.png` é a pose base.
5. **`formatos/`**:
   - `tamanhos.csv`: 256/360/480/640 px × VP9+alfa, WebP animado e H.264 com alfa empilhado, com KB e SSIM;
   - `prancha_96_140_200dp.jpg`: exibição a 96, 140 e 200 dp em tela 3x;
   - amostras em 360 px. O `.mp4` de 360×720 é o formato empilhado: cor em cima, alfa embaixo.
6. **`lab-flutter/`**: prints do laboratório Flutter (web, desktop e 375×812). O código está em `scripts/flutter/`.
7. **`lab/index.html`**: laboratório HTML com o controlador robusto e os testes. Precisa do repositório para rodar, porque lê os clipes E1 da fase 6. Resultados em `lab/resultados-testes.txt`; prints em `lab/print-*.jpg`.
8. **`descartados/`**: a transição FLF2V-14B repouso → farm. O corpo gira e muda no meio, por isso foi rejeitada.
9. **`scripts/`**: código Python, bash e Flutter desta fase.

## O que NÃO está aprovado

- Nada foi integrado ao app nem publicado.
- Nada foi testado em Android/iOS: o emulador é de outra sessão e o lab usa o mesmo `applicationId` do app instalado.
- "Pensativo" e "surpreso" existem só como expressões, sem clipe.
