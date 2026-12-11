# 09. Fase 5: animar o Aurudo original (E1, E2, E3)

Data: 11/12/2026. Branch `feat/aurudo-2-fase5` (worktree `aura-fase5`, criada a partir de `c0dce531`). Nada integrado ao app. **Nenhuma direção escolhida: a decisão é sua, depois da revisão visual.**

## 1. Diagnóstico inicial

- O checkout principal (`aura`, branch `feat/aurudo-2-motion`) tinha a D4 sem commit, misturada a alterações de outras sessões (branding, ícones, auth, `main.dart`, marketing e web).
- **Checkpoint D4 isolado:** commit `c0dce531`, só com os arquivos da D4 (doc 08, `d4/`, `tool/aurudo2/d4/*.py|*.sh|*.blend`, ajustes de `glow.py`/`poses.py` e a seção do README). Os `.blend1` e o `videos.rar` ficaram de fora, e o trabalho das outras sessões não foi tocado.
- Esta fase roda em worktree separado para não interferir nas outras sessões.

## 2. Referências lidas

- Prompt da fase 5 e ZIP de handoff (docs 07/08, comparativos D4, vídeo D3 e vídeo do Enxovaly).
- **Enxovaly** (`referencias/01-enxovaly.mp4`, 480×784 a 60 fps, 24,7 s). A personagem é 3D renderizada e cada fala é um clipe pré-renderizado. A entrada é um rolamento em 3D, inclusive de costas, e termina em aceno. Entre clipes com poses diferentes há **crossfade** (o vídeo mostra quadros com a personagem semitransparente). A fluidez vem do movimento dentro de cada clipe, não da transição.
- Vídeo D4 (`videos/d4-idle-aceno-60fps.mp4`) e os comparativos D4.
- Docs 02 e 04, com as lições da proposta C: recortes rígidos com rotação de 1 a 8°, partes ocultas não reconstruídas, "pop" nas trocas de arte e rosto achatado na base.

## 3. Inventário dos originais

Galeria: `fase5/originais-claro.png` e `fase5/originais-escuro.png`.

| Fonte | Resolução | Observação |
|---|---|---|
| `lib/assets/mascot/aurudo_*.webp` (6) | ~600 px, RGBA | Versões reduzidas usadas no app |
| `aprovaura-brand/1x-aurudo-*.webp` | **1254×1254, RGBA** | **Masters aprovados.** Neutro acenando (17), comemorando (14), farm v1/v2 (10/16), pensativo (12), frustrado (15), estudando (13). Fonte desta fase |
| `aprovaura-brand/11-aurudo-pose-sheet.webp` | 1448×1086 | Pose sheet oficial |
| `aprovaura-brand/aurudo-animation-kit/*` | 1254, camadas | Recortes da C (base, antebraço, mão, punho, alça…) com underpaint só nas juntas |
| `docs/marketing/aurudo-rig-v2-backup/`, `aurudo-engine/` | variados | Rig do marketing (não alterado) |

Melhores imagens por ação: **repouso e aceno** = 17 (neutro, já com a mão erguida); **acerto** = 14 (comemorando); **acolhimento** = 12 (pensativo) ou o 17 com a mão abaixada; **farm** = 10/16. Nenhuma ilustração tem rosto ou visor em camada separada.

## 4. E1: rig 2.5D com malha deformável (prova de conceito executável)

Script: `tool/aurudo2/e/e1_rig.py`. Usa as camadas do kit `neutral-wave` sobre o master 1254.

- **Não gira recortes.** Cada camada é deformada por *linear blend skinning*: pesos suaves por osso (raiz, tronco, cabeça, rosto, olhos, braço de baixo, ombro e punho do aceno, brilho), em cadeia hierárquica (raiz → tronco → cabeça → rosto → olhos), com warp inverso por ponto fixo. Ombro e punho dobram de forma contínua, sem fresta, e o capacete inclina deformando o pescoço.
- **Rosto 2.5D:** olhos e boca deslizam dentro do visor mais que o capacete (paralaxe), o que sugere giro de cabeça. A piscada comprime os olhos fechados em arco.
- **Partes ocultas:** o kit deixava um buraco no halo do anel atrás da mão e lascas brancas. O script apaga o underpaint fora da raiz do ombro (atrás do braço é ar) e reconstrói por inpainting só a faixa do anel.
- **Atuação:** entrada com esticada, aterrissagem amassando e assentamento com overshoot. Idle com respiração, balanço com defasagem cabeça/tronco, piscada e brilho flutuando. Aceno com antecipação, três balanços amortecidos, cabeça inclinando para a mão, corpo compensando e retorno ao repouso. Curvas Catmull-Rom.
- **60 fps nativos** (procedural, sem interpolação). Idle em loop exato de 5,2 s: a emenda difere do quadro seguinte tanto quanto um passo normal (0,96 contra 0,96 de erro médio).
- **Fidelidade:** na pose zero, a remontagem bate com o original, exceto 1.615 px (0,06 %) na região reconstruída atrás da mão.
- **Limites:** nada de rotação 3D real (não vira de lado). As amplitudes têm teto: acima de ~25° no punho, a mão deforma. Gestos que exigem membros que não existem no desenho, como abaixar o braço erguido ou outra mão aberta, pedem novas camadas desenhadas. Custo: ~1 s/quadro em numpy (offline). No app, o mesmo rig roda em tempo real com `Canvas.drawVertices` + `ImageShader` (malha texturizada, padrão Spine), com assets de ~1,4 MB (as 5 camadas PNG 1254). **Isso não foi prototipado em Dart.**

Ferramentas avaliadas sem instalar: **Spine** (licença paga por empresa, runtime exige licença), **Live2D Cubism** (grátis só abaixo do teto de receita, pago acima), **Rive** (editor freemium, runtime MIT; exige animador no editor), **Blender** (GPL, saída livre). O E1 foi feito em Python/OpenCV para não depender de nenhuma delas. A técnica é a mesma (malha + ossos + pesos) e pode migrar para Rive ou Spine se um animador assumir.

## 5. E2: image-to-video local (prova de conceito executável)

Script: `tool/aurudo2/e/e2_wan_i2v.py`. Modelo **Wan 2.2 TI2V-5B** (`Wan-AI/Wan2.2-TI2V-5B-Diffusers`).

- **Licença:** Apache-2.0, sem gate, uso comercial permitido e sem restrição de região. Descartados: HunyuanVideo-I2V (licença exclui UE, Reino Unido e Coreia do Sul), CogVideoX-5B (licença própria com registro comercial), LTX-Video (licença própria com teto de receita).
- **Ambiente:** venv isolado em `C:\Users\lucas\tools\i2v\venv` (torch 2.6 cu124, diffusers 0.39). Pesos (~32 GB) no cache do Hugging Face. Nenhum serviço pago.
- **12 GB de VRAM:** transformer guardado em fp8 e calculado em bf16, offload por modelo, VAE com tiling e UMT5-XXL na CPU. A **768×768 × 121 quadros transbordou 2,6 GB para a memória compartilhada** e não terminou em 75 min. A **640×640 × 81 quadros**, 30 passos: **4–6 min por clipe, pico de 9,0 GB**.
- **FPS nativo: 24.** Os clipes de revisão estão a 24 fps. Nada foi interpolado para 60 fps.
- **Sem âncora (só 1º quadro):** reprovado. As orelhas do capacete viram uma crista roxa, os olhos trocam de arco para olhos abertos, a mão borra, o anel se desfaz e o fundo deriva para rosado (`e2-wan-aceno-SEM-ancora-bruto-24fps.mp4`).
- **Com âncora no último quadro** (técnica nova, `--last`): o 5B só fixa o 1º latente. O script fixa também o último latente no original. Isso **segura a identidade** (orelhas, olhos em arco, anel e logo preservados). O aceno sobe a mão aberta, balança e volta, e o idle tem piscada e um baixar e subir do braço bem naturais. O último bloco latente (4 quadros) sai lavado e é descartado. O quadro 76 fica a ~4–5 de erro médio do quadro 0, igual a um passo normal, então **o clipe vira um loop sem emenda que começa e termina na pose original**.
- **Alfa:** gerar sobre o fundo escuro do app (#121020) e recortar por chroma com flood fill a partir da borda. O traje branco contrasta e fica opaco, e o brilho colorido vira alfa suave (`e2_matte.py`). Sobre fundo claro, o recorte por chroma falha (furos no branco).
- **Defeitos que restam:** (1) bolsões de fundo presos entre o anel e o capacete ficam escuros sobre fundo claro (resolveria com segmentação, por exemplo BiRefNet, MIT, que não foi usada porque exige executar código remoto); (2) no idle, quando a cabeça gira, os olhos viram pontos pequenos por alguns quadros (deriva de identidade); (3) 640 px nativos (suficiente para 200 px lógicos a 3×, abaixo do master); (4) cada seed é uma loteria: foram 4 gerações e 2 aproveitáveis.

## 6. E3: animação entre poses originais

- Morph, optical flow e malha **não** servem entre o neutro e o comemorando: membros em posições opostas, perna levantada, confete. Correspondência por partes duplicaria membros.
- **Repouso → aceno → repouso:** resolvido pelo E2 ancorado (1º e último quadro = master 17), sem membro duplicado nem fade.
- **Neutro → comemorando** (dois masters diferentes como quadros-chave): ver a seção 9.

## 7. D5

Não executada. O E1 e o E2 preservam a arte original melhor do que qualquer variação da D4, e o prompt pede para não gastar a fase remodelando.

## 8. Comparativo e avaliação

Clipes em `fase5/revisao/` (não versionados; regenerar com os scripts):

| Arquivo | Conteúdo |
|---|---|
| `comparativo-aceno-grande.mp4` | Original × C × D4-B × D4-D × E1 × E2, claro/escuro, mesma altura aparente |
| `comparativo-idle-grande.mp4` | Original × C × E1 × E2 em loop |
| `comparativo-aceno-tamanhos-app.mp4` | Original, C, E1 e E2 a 96, 140 e 200 px |
| `e1-demo-60fps*`, `e1-idle-loop-60fps*` | E1: WebM VP9 com alfa + MP4 claro/escuro |
| `e2-wan-aceno-loop-24fps*`, `e2-wan-idle-loop-24fps*` | E2 ancorado, com alfa |
| `e2-wan-*-bruto-24fps.mp4` | Saídas brutas do modelo (sem e com âncora) |
| `e3-neutro-comemora-24fps*` | E3 (seção 9) |

| Critério | C | D4-B/D | E1 malha | E2 Wan ancorado |
|---|---|---|---|---|
| Identidade (= ilustração) | alta | baixa (outro personagem) | **máxima** (pixels do master) | alta, com deriva pontual |
| Atuação / volume 3D | rígida | 3D real | 2.5D (sem girar o corpo) | **3D real** (cabeça e ombro giram) |
| Fluidez | média | alta | alta (60 fps nativos) | alta, mas 24 fps nativos |
| Continuidade / loop | fade | ok | loop exato | loop sem emenda |
| Gesto claro a 96 px | fraco | ok | bom | bom |
| Alfa | ok | ok | perfeito (camadas) | bom no escuro, bolsões no claro |
| Tamanho | 6 MB/clipe (WebP) | 2,8 MB (VP9) | 1,4 MB de camadas (tempo real) ou 2,6–4,8 MB (VP9) | 1,8–3,9 MB (VP9, 640 px) |
| Controle fino | baixo | alto | **total** (parâmetros) | baixo (prompt + seed) |

Leitura: o **E1** é a base mais segura para o produto (identidade exata, controle total, tempo real possível). O **E2 ancorado** é o único que entrega o volume 3D do Enxovaly com a arte original e serve para clipes "especiais" (entrada, comemoração), desde que cada clipe passe por curadoria. O caminho natural é híbrido: E1 para idle e reações curtas, E2 para momentos de destaque, sempre começando e terminando na pose de repouso comum.

## 9. E3 neutro → comemorando

Teste: Wan 2.2 5B com o 1º quadro no master 17 e o último no master 14, prompt "comemora", seed 5 (`e3-neutro-comemora-24fps*`). **Reprovado.**

- Nos quadros 27–30 há um corte: o erro entre quadros chega a 28,2 (a mediana é 2,9). O corpo gira de repente, o anel vira uma fita e a escala muda.
- Perto do fim, a pose não chega em arco ao punho erguido: aparece nos últimos quadros (a ancoragem latente "puxa" a imagem, não o movimento).
- Conclusão: com poses-chave distantes, a âncora do 5B não basta. O caminho seria um modelo treinado para primeiro e último quadro (Wan 2.1 FLF2V-14B, Apache-2.0), que em 12 GB exige quantização GGUF e ComfyUI. Não foi testado nesta fase. Alternativa sem IA: no E1, criar camadas para o braço da comemoração e fazer a transição por rig.

## 10. Limitações e pendências

- **Nada validado em Android/iOS.** Desempenho só medido offline (E1 ~1 s/quadro em numpy, E2 4–6 min/clipe na 4070 Ti).
- O player de produção e o codec não foram escolhidos. O E1 em tempo real (Flutter `drawVertices`) não foi prototipado.
- A presença na UI do lab (entrada, idle, acerto/erro, retorno) não foi integrada nesta fase: os clipes estão prontos para o player experimental existente.
- Não versionados: pesos (cache do HF), quadros intermediários (pasta temporária) e `fase5/revisao/*.mp4|webm|npy`.

## 11. Como regenerar

```powershell
# E1 (Python 3.12 com numpy e opencv)
python tool/aurudo2/e/e1_rig.py <aprovaura-brand>/aurudo-animation-kit/neutral-wave <saida> demo   # ou idle
bash tool/aurudo2/e/encode.sh <saida> docs/aurudo-2/fase5/revisao/e1-demo-60fps 60
# E2 (venv C:\Users\lucas\tools\i2v)
C:\Users\lucas\tools\i2v\venv\Scripts\python.exe tool/aurudo2/e/e2_wan_i2v.py <master17> <saida.mp4> aceno --seed 11 --size 640 --frames 81 --steps 30 --last <master17> --bg 121020
python tool/aurudo2/e/e2_matte.py <saida.npy> <pasta_rgba>
bash tool/aurudo2/e/encode.sh <pasta_rgba> docs/aurudo-2/fase5/revisao/e2-wan-aceno-loop-24fps 24
# Comparativo
python tool/aurudo2/e/compare.py <saida.mp4> 4 "Rótulo=frames:<pasta>@2.3" "Rótulo=frames24:<pasta>*" ...
```
