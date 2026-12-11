# 10. Fase 6: animação híbrida, image-to-video e atuação

Data: 11/12/2026. Worktree `aura-fase5`, branch `feat/aurudo-2-fase5` (a partir do commit da fase 5, `74653c4a`). Nada foi integrado ao app nem publicado, e nenhuma direção foi escolhida como definitiva.

## 0. Resumo

- **Bug de FPS corrigido.** Os MP4 de revisão da fase 5 estavam a 25 fps e também **perdiam quadros**: a demo E1 tinha 480 quadros e virou 200. Todo arquivo de revisão agora é validado por ffprobe (FPS e número de quadros).
- **Pose neutra oficial:** 4 alternativas geradas a partir do master 17, abaixando o braço por image-to-video. A **A (frontal)** é a pose provisória: todas as animações novas começam e terminam nela.
- **E2.1:** processo reproduzível (lote JSON com seed e parâmetros, triagem automática, revisão visual) e âncora dupla na pose neutra. Gerou aceno, comemoração, idle e acolhimento aprovados para revisão, e farm parcial.
- **Proteção facial:** o rosto gerado pela IA é trocado pelo rosto do original, reprojetado no visor rastreado (posição, inclinação e giro), com piscada procedural. Resolve olhos que somem ou viram pontos.
- **Alfa profissional:** BiRefNet (MIT, ONNX, sem código remoto) combinado com fundo escuro conhecido. Acaba com os bolsões entre anel e capacete e com as bordas escuras e brancas. Há um vídeo com o fundo mudando.
- **E1 refinado** sobre a pose neutra: idle, acerto e erro a 60 fps nativos, no mesmo enquadramento do E2, para trocar de tecnologia sem salto.
- **Laboratório de interação:** HTML (máquina de estados com interrupção) e vídeo gravado a 96, 140 e 200 px.

## 1. Correção do FPS dos vídeos de revisão

- **Causa:** em `encode.sh`, a fonte `color` do ffmpeg roda a 25 fps por padrão. O overlay com `shortest=1` usava o relógio dela, então o MP4 saía a 25 fps e o clipe a 60 fps perdia quadros (480 → 200).
- **Correção:** `color=...:r=$fps` mais `-r $fps` na saída. O script agora confere cada arquivo com `ffprobe -count_frames` e falha se o FPS ou o número de quadros não bater com a entrada.
- **Arquivos refeitos:** os MP4 da fase 5 foram recodificados com o script corrigido (E1 a 60 fps com 480 e 312 quadros; E2 a 24 fps com 77 quadros). Os WebM com alfa já estavam certos.
- **Definições usadas daqui em diante:**
  - FPS de geração é o nativo do modelo ou rig: E1 = 60, Wan 2.2 = 24, Wan 2.1 = 16.
  - FPS de interpolação é o produzido pelo RIFE, quando houver.
  - FPS de reprodução é o do contêiner, que agora é sempre igual a um dos dois anteriores.
- **Metadados:** `metadados/ffprobe.tsv` lista todos os vídeos entregues.

## 2. Pose neutra oficial

O master 17 ("neutro") já acena. Gerei a pose neutra pedindo ao Wan 2.2 que abaixe o braço (image-to-video, 768 px, 49 quadros) e usei o último quadro, recortado com o alfa novo. Foram 3 prompts × 2 seeds; 4 alternativas foram aceitas e 2 descartadas (`poses-neutras/`):

| Alternativa | Origem | Características |
|---|---|---|
| **A — frontal (PROVISÓRIA)** | `neutro_a`, seed 21 | Ereta, braços soltos ao lado, mãos relaxadas, sorriso em arco. É a mais fiel ao master |
| B — cabeça inclinada | `neutro_b`, seed 21 | Leve inclinação da cabeça, postura descontraída |
| C — sorriso aberto 3/4 | `neutro_c`, seed 42 | Corpo levemente em 3/4, boca aberta; mais expressiva |
| D — 3/4 suave | `neutro_a`, seed 42 | Mão um pouco à frente, giro leve do corpo |

- **Descartadas:** `neutro_b` seed 42 (aponta o dedo, `descartados/neutro-descartada-apontando-24fps.mp4`) e `neutro_c` seed 21 (quase idêntica à A).
- **Como foi gerada:** `poses-neutras/como-a-pose-A-foi-gerada-24fps.mp4`.
- **Limitação:** a pose é uma imagem de ~680 px de altura (saída do vídeo a 768), abaixo do master de 1254. Antes de virar master oficial, precisa de retoque e ampliação pela ilustração/branding. Ela não substitui nenhum asset aprovado.

## 3. Transparência profissional (`matte_pro.py`)

Cadeia por quadro:

1. **Máscara do corpo pelo BiRefNet-general** (MIT, `BiRefNet-general-epoch_244.onnx` da release do rembg, sha256 `58f621f0…ebd3c`). É ONNX puro, sem código Python do autor e sem `trust_remote_code`. Roda em `onnxruntime-gpu` (MIT) ou na CPU.
2. **Ar ligado à borda:** áreas da cor do fundo ligadas à borda viram ar. Isso remove as "sombras" que a rede inclui.
3. **Bolsões fechados entre anel e capacete:** se a cor é a do fundo e a rede está em dúvida, viram ar. O visor fica, porque a rede tem certeza nele.
4. **Brilho:** perto do corpo, o que é *mais claro* que o fundo escuro conhecido vira alfa emissivo (anel, halo, estrela, dedos borrados). O que é mais escuro que o fundo não ganha alfa, senão vira cinza no fundo claro.
5. **Tremor:** mediana temporal de 3 quadros na máscara.
6. **Cor:** despremultiplicação contra o fundo conhecido, que evita contornos escuros e brancos.

- **Resultado:** sem bolsões escuros e sem contorno nos fundos branco, escuro, roxo, verde, gradiente e cards (`comparativos/fundo-variavel-*.mp4`).
- **Custo:** ~6 s/quadro na CPU, o que é um gargalo. Duas instâncias ao mesmo tempo ocupam ~26 GB de RAM e derrubam o Wan. Na GPU fica bem mais rápido, mas a GPU estava ocupada pela geração.
- **Outras ferramentas:**
  - RVM / Robust Video Matting é GPL-3.0, por isso não foi usada.
  - MatAnyone tem licença NTU S-Lab, não comercial, por isso foi descartada.
  - SAM 2 é Apache-2.0 e serve como alternativa de tracking, mas não foi necessária.

## 4. Proteção da identidade facial (`face_lock.py`)

O vídeo gerado cuida do corpo e o rosto vem do original. Por quadro:

1. **Rastreio do visor:** a maior região escura fechada da metade de cima, com casco convexo e elipse ajustada (centro, eixos, ângulo), suavizada no tempo.
2. **Remoção dos traços gerados:** olhos e boca gerados (pixels roxo/brancos no miolo do visor) são apagados por inpainting. O reflexo azul da borda é preservado.
3. **Reprojeção do rosto de referência:** o rosto vem do quadro 0, que é a âncora, ou seja, a arte original. É mapeado da elipse de referência para a atual, com o giro da cabeça modelado como esfera achatada:
   - a intensidade do giro vem da compressão do visor;
   - o sentido vem do deslocamento dos traços gerados;
   - a inclinação de contorno do visor é amortecida.

   Os traços na lateral do visor esmaecem, como numa superfície curva.
4. **Composição:** alfa suave sobre o visor, que pode passar um pouco por cima do reflexo da borda.
5. **Piscada procedural:** os olhos achatam verticalmente em torno do próprio centro, sem mexer na boca.

- **Antes/depois:** o idle da fase 5 (seed 3), em que os olhos viravam pontos na vista 3/4, mantém os olhos em arco acompanhando o giro (`comparativos/protecao-facial-*`).
- **Limitações:**
  - O giro estimado é pequeno (até ~15°). Em giros grandes o olho do lado de lá fica estreito e perto da borda, o que é fisicamente plausível, mas difere do desenho frontal.
  - A expressão é fixa: o rosto do original é sempre o "feliz em arco". Outras expressões, como a compreensiva, exigiriam um rosto de referência por expressão (fácil de adicionar, uma imagem por expressão).
  - Quando o corpo some atrás de um borrão de movimento (salto), o rosto continua nítido.
- **Anel e estrela:** podem virar elementos independentes no futuro. Aqui ficaram no vídeo, porque o alfa novo já os preserva e a âncora segura a forma. O E3 da fase 5, com o anel virando fita, aconteceu sem âncora no destino e não se repetiu nesta rodada.

## 5. E2.1: processo reproduzível de geração

Script: `e2_wan_i2v.py --jobs lote.json`. O modelo carrega uma vez, gera em série, é retomável (pula o que já existe) e grava um `.json` por geração com o modelo, o prompt e o negativo completos, a seed, os passos, o tamanho, o número de quadros, a guidance, o fundo, as âncoras, o tempo e o pico de VRAM.

**Receita:**

1. **Âncora dupla:** primeiro e último quadro na pose neutra. O último latente é fixado no original (técnica da fase 5). Todo clipe começa e termina na mesma pose: é o ponto de entrada e saída.
2. **Fundo escuro #121020** (contraste para o alfa), 640 px, 81 quadros, 30 passos, guidance 5.0. Descarte dos 4 últimos quadros (bloco latente lavado), restando 77 quadros, 3,2 s a 24 fps.
3. **Prompt fixo** de identidade, câmera travada e enquadramento, mais uma frase de ação literal com tempos ("três balanços", "abaixa e volta"). Negativo contra câmera, zoom, membros extras, troca de cor ou logo, cintilação.
4. **3 seeds por ação**, triagem automática (`score_clips.py`) e revisão visual dos aprovados na triagem.
5. **Pós-processamento** (`post.sh`): `face_lock` → `matte_pro` → `encode.sh` (WebM com alfa + MP4 claro e escuro, validados).

**Triagem automática:** descarta defeitos objetivos e ordena, mas **não aprova nada sozinha**. Métricas:

| Métrica | O que mede |
|---|---|
| salto | Pico isolado de mudança entre quadros (corte) |
| visor | Capacete íntegro |
| olhos | Olhos presentes |
| escala | Zoom ou enquadramento |
| cor | Deriva de cor |
| emenda | Loop |

Na calibração com a fase 5, ela reprova o E3 e o aceno sem âncora. Falso positivo conhecido: no salto da comemoração, o borrão de movimento eleva "cor" e "salto". Por isso a decisão final é visual.

**Controle de intensidade, cabeça e enquadramento:**

- O que funciona é a âncora dupla (enquadramento e pose), o texto de ação literal e a escolha de seed.
- O Wan 2.2 5B não tem condicionamento por pose (OpenPose/ControlNet) nem máscara de movimento nativos. Os caminhos para isso são o VACE (Wan 2.1, Apache-2.0, 14B: pesado para 12 GB) ou o Fun-Control. Não foram instalados nesta fase.
- A intensidade é controlada pelo texto ("very subtle", "three swings") e pela guidance.
- A cabeça fica protegida pelo `face_lock` em vez de ser controlada na geração.

**Resultados da rodada 1** (pose A, 3 seeds × 6 ações, ~3,5–7 min por clipe, pico de 9,0 GB):

| Ação | Escolhido | Leitura |
|---|---|---|
| Aceno | seed 202 | Parte do repouso, ergue a mão, acena com cabeça e tronco participando, abaixa e volta. **Aprovado para revisão** |
| Comemoração | seed 202 | Agacha, salta com os dois braços erguidos, aterrissa, recupera e volta. Bom corpo, mas **sem o punho erguido** da ilustração, com borrão no salto. Rodada 2 com prompt de punho (seção 9) |
| Idle | seed 101 | Respiração, leve troca de peso, piscada, sem movimento incessante. Loop pela âncora dupla. **Aprovado para revisão** |
| Acolhimento | seed 202 | Inclina a cabeça, faz um polegar para cima de incentivo e volta confiante. **Aprovado para revisão** |
| Farmando aura | (seed 202, parcial) | Nenhuma seed fez o gesto correto. A 202 leva os antebraços à frente com a palma para cima, mas não alterna de forma rítmica. A 101 e a 303 viraram o gesto de "apresentar". Rodada 2 com descrição literal |
| Entrada | reprovada | Partindo de quadro vazio, o personagem entra andando de lado, mas **sem anel nem estrela e com o rosto diferente**, e "materializa" a âncora no fim (o mesmo defeito do E3). Rodada 2 com âncora fora da tela |

## 6. E1 refinado (`e1n_rig.py`)

- É o rig de malha do E1 (LBS, pesos suaves, ponto fixo) sobre a pose neutra A, ampliada para 1254 px.
- Os pontos do rosto (olhos, boca, visor) são achados automaticamente com as funções do `face_lock`. Tronco, cabeça, pernas e os dois braços ficam em polígonos suaves.
- **Mesmo enquadramento do E2** (86 % do quadro, ancorado embaixo): troca E1 ↔ E2 na pose neutra sem salto.
- **Clipes, todos a 60 fps nativos:**
  - **idle**, loop exato de 5,2 s: respiração, balanço com defasagem, cabeça com paralaxe do rosto, piscadas, braços acompanhando a respiração, estrela flutuando;
  - **acerto**, 1,6 s: antecipação, pulinho com esticada, aterrissagem amassando, braços abrindo, volta;
  - **erro/acolhe leve**, 2,0 s: inclina a cabeça, os ombros cedem e se recompõe.
- **Limite:** o E1 não cria membros novos nem gira o corpo. Gestos como farm, aceno e polegar ficam com o E2, ou exigiriam camadas desenhadas.

## 7. Arquitetura híbrida e interrupção

- **Contrato de cada clipe:** começa e termina na pose neutra A, no mesmo enquadramento (640 px, personagem em 86 %, ancorado embaixo), com WebM VP9 de alfa.
- **E1 (tempo real possível)** para o idle e as reações curtas; **E2** para gestos corporais. Efeitos como confete e aura ficam **fora do vídeo**, desenhados pela interface (Flutter, no futuro): o alfa fica limpo, o arquivo menor e o efeito reaproveitável.
- **Interrupção:** um evento novo corta o clipe atual com crossfade de 120 ms entre dois players sobrepostos. O estudo nunca espera a animação.
  - Na fronteira entre clipes, o crossfade é imperceptível, porque a pose é a mesma.
  - No meio do clipe, o crossfade de 120 ms esconde o salto de pose.
  - Eventos de baixa prioridade poderiam esperar o fim do clipe, mas isso não foi necessário no lab.
- Fim de clipe não-loop volta automaticamente ao idle (E1 ou E2, selecionável).

## 8. Laboratório de interação

- **`lab/index.html`** (em `revisao/lab/` no pacote): cartão de questão, Aurudo no canto em 96, 140 ou 200 px, tema claro ou escuro, idle E1 ou E2, crossfade de 0, 120 ou 250 ms.
  - Eventos: entrada, acerto, erro, sequência de 3 acertos com comemoração, farm e aceno, com log de interrupções.
  - É só HTML/JS local. Não toca no app.
- Verificado no navegador: entrada, idle e comemoração tocam com alfa sobre o cartão, sem erros no console. Na demo gravada, o confete nasce na altura da cabeça e passa por cima do visor; no app, deve nascer atrás ou ao lado do personagem.
- **`demo_interacao.py`** grava o mesmo roteiro em vídeo (`comparativos/demo-interacao-*.mp4`, 60 fps, 1920×1080), com os três tamanhos lado a lado e legendas por evento.

## 9. Rodada 2 (ações que não passaram na rodada 1)

Âncoras e parâmetros iguais aos da rodada 1. Para economizar tempo de GPU, rodou uma seed por ação nova. Isso coincidiu com outra sessão usando a GPU (emulador Android) e o Wan ficou até ~8× mais lento.

| Ação | Resultado |
|---|---|
| Comemoração com punho (`comemora_n2`, seed 404) | Salto limpo, braços abertos, aterrissagem e volta ao neutro. Sem borrão e com cor estável. **Ainda sem o punho erguido**: o 5B não obedece "punho fechado para cima". Vira o `e2-comemora` principal; o da rodada 1 fica como `e2-comemora-alt-r1s202` (mais energia, com borrão) |
| Farm literal (`farm_n2`, seed 404) | Abriu os braços com as palmas para cima e **parou**: virou o gesto de "apresentar", sem alternância. Reprovado (`descartados/`). O candidato exibido segue sendo a rodada 1, seed 202 (`e2-farm-NAO-APROVADO`), com antebraços à frente e alternância irregular |
| Entrada lateral ancorada (seed 11) | O primeiro quadro é o próprio Aurudo, 62 % fora do quadro à direita. Ele entra andando e para no centro. **Anel, estrela e rosto preservados**: a âncora fora da tela resolve o problema da entrada a partir do quadro vazio |
| Entrada por baixo ancorada (seed 11) | Surge da borda inferior com salto, braços para cima, aterrissa e assenta. Mais expressiva; no topo do salto a cabeça sai do quadro e ali o rosto gerado (olhos redondos) não é trocado |

**Ajustes de pós-processamento para entradas:**

- **Rosto:** a referência passa a ser um quadro decodificado pelo VAE na pose final (`face_lock --ref`), já que o 1º quadro mostra só metade da cabeça. Visores cortados pela borda são ignorados, para não colar um rosto inteiro num visor pela metade.
- **Alfa:** o visor escuro cortado pela borda tocava a borda do quadro e virava "ar". Agora só vira ar onde a rede não tem certeza.

**Conclusão sobre o farm:** com texto e seed, o 5B não produz o gesto de "farmar aura" (palmas para cima alternando). Caminhos para a fase 7:

- (a) uma pose-chave desenhada (ilustração) do gesto como âncora final de um clipe e inicial do outro, entrada → pose de farm → saída, com o loop feito pelo E1 sobre essa pose;
- (b) condicionamento por pose (VACE / Fun-Control, 14B; pesado);
- (c) animar no E1 a partir de uma ilustração do gesto, com braços em camadas.

A (a) é a mais barata e a mais fiel.

## 10. Interpolação (RIFE v4.6)

- **Ferramenta:** `rife-ncnn-vulkan` (MIT, binário oficial 20221029, Vulkan, sem Python nem pesos de terceiros) com o modelo `rife-v4.6`.
- **Ordem:** interpola o vídeo **bruto com a proteção facial, sobre o fundo escuro**, e só depois recorta o alfa. Interpolar o RGBA já recortado desalinha cor e máscara nas bordas e no brilho.
- **Loop:** preservado com N = (n−1)·fps/24 + 1 quadros: 77 → 96 a 30 fps, 77 → 191 a 60 fps.
- **Leitura no trecho de mão mais rápida do aceno:**
  - os quadros intermediários não mostram fantasma duplo nos dedos; a mão se forma inteira em posições intermediárias;
  - o rosto (já trocado pelo original) e o anel ficam estáveis;
  - a estrela e o brilho do anel interpolam sem cintilar.
- **Comparativo:** `comparativos/fps-24-30-60-aceno.mp4`, três colunas lado a lado sobre o fundo escuro de geração, antes do recorte. O recorte com alfa das versões 30/60 fps não foi entregue: em CPU custaria ~1 h, e o alfa não muda a leitura de fluidez. Se 30 ou 60 fps for aprovado, basta rodar `matte_pro.py` sobre `interp.py`.
- **Recomendação:** 30 fps dá o maior ganho de fluidez por custo. 60 fps dobra o tamanho do arquivo e o tempo de recorte para um ganho que só aparece nos gestos rápidos (aceno, salto). O idle a 24 fps nativos já é suave, porque o movimento é lento. **Decisão visual do revisor**: se houver qualquer artefato perceptível no comparativo, mantém-se 24 fps.

## 11. FLF2V-14B e outras ferramentas

**Wan 2.1 FLF2V-14B, GGUF Q4_K_M** (city96, Apache-2.0) com os componentes oficiais do repositório diffusers (Apache-2.0):

- **Configuração:** transformer com *group offload* por bloco (um bloco na GPU por vez, com stream); UMT5 reaproveitado do 5B; embeddings de texto e imagem calculados uma vez na CPU.
- **Duas correções locais no carregamento** (diffusers 0.39), sem alterar a biblioteca:
  1. o conversor não mapeia `img_emb.emb_pos`, que só existe no FLF2V, e o parâmetro ficava vazio ("meta tensor");
  2. o pipeline recusa `image` junto com `image_embeds`, mas precisa da imagem para os latentes. O embedding pronto foi devolvido por `encode_image`.
- **Medidas:**

  | Item | Valor |
  |---|---|
  | Tamanho | 512 px |
  | Quadros | 49 a 16 fps (3 s) |
  | Passos | 30 |
  | Pico de VRAM | **3,0 GB** |
  | Geração | 886 s, ~28 s/passo |
  | Carregamento | 176 s |

  O RAM de sistema fica alto (~11 GB de pesos GGUF mais o UMT5 temporário).
- **Resultado** (prompt de aceno, âncoras = pose neutra A nos dois extremos):
  - fez um "polegar/mão aberta" em vez de acenar;
  - trocou os olhos por olhos abertos no meio;
  - num trecho o visor ficou sem olhos, voltando aos olhos em arco no fim.

  A identidade do corpo, o anel e a estrela se mantêm. Pela imagem, **não é melhor que o Wan 2.2 5B ancorado** para este personagem e custa ~3–4× mais tempo por segundo de vídeo. O ganho esperado do FLF2V (transição entre duas poses *diferentes*) não foi testado nesta rodada; é o próximo teste se a ideia (a) do farm for adotada.
- **Comparativo:** `comparativos/flf2v-14b-vs-wan22-5b-aceno.mp4`.

**Outras ferramentas avaliadas (sem instalar):**

| Ferramenta | Situação |
|---|---|
| Wan 2.1 VACE (Apache-2.0) | Pose e máscara de movimento; 14B, mesmo caminho GGUF do FLF2V. Candidato para a fase 7 se o farm exigir pose |
| Wan 2.2 Fun-Control | Licença a confirmar caso a caso; não instalado |
| HunyuanVideo-I2V | Licença exclui UE, Reino Unido e Coreia do Sul, incompatível com distribuição internacional |
| LTX-Video | Licença própria (OpenRAIL-M com restrições de uso); não usado |
| CogVideoX-5B-I2V | Licença própria com limites comerciais; não usado |
| AnimateDiff / SVD | SVD com licença Stability (comunidade, limite de receita); AnimateDiff depende de um checkpoint SD com licença própria; não usados |

**Anel e estrela como elementos independentes:** viável no E1 (são camadas da arte) e no E2 via recorte por cor (ciano/violeta saturado) com reposição. Não foi feito porque, com âncora dupla, o vídeo não deforma o anel. O risco que justificaria separar (o anel virando fita, do E3 da fase 5) não reapareceu.

## 12. Licenças (componentes executados nesta fase)

| Componente | Licença | Observação |
|---|---|---|
| Wan 2.2 TI2V-5B | Apache-2.0 | Sem gate, sem restrição regional |
| Wan 2.1 FLF2V-14B (pesos oficiais e GGUF city96) | Apache-2.0 | |
| BiRefNet (modelo) / ONNX do rembg | MIT / MIT | Só pesos ONNX, sem código remoto |
| onnxruntime-gpu, gguf | MIT | |
| RIFE / rife-ncnn-vulkan | MIT / MIT | Binário oficial da release do autor (nihui) |
| Descartados por licença | | RVM (GPL-3.0), MatAnyone (não comercial), HunyuanVideo (exclui UE, Reino Unido e Coreia do Sul), CogVideoX e LTX (licenças próprias) |

## 13. Pendências e riscos

- **Nada validado em Android/iOS.** Nenhum desempenho mobile foi medido.
- **Pose neutra:** precisa de aprovação e retoque para um master de 1254 px.
- **Farm:** continua sem um clipe aprovado (ver seção 11).
- **Expressões:** a proteção facial usa só o rosto "feliz em arco". O acolhimento poderia ter um rosto "compreensivo" de referência.
- **Variabilidade:** cada ação precisou de 3 seeds e nem todas tiveram uma aprovada. O custo é de ~4–7 min por geração na 4070 Ti, e mais quando outra sessão usa a GPU (o emulador Android de outra sessão deixou o Wan ~8× mais lento nesta rodada).
- **Não versionados:** pesos (~45 GB em `~/.cache/huggingface` e `C:\Users\lucas\tools\i2v\models`), quadros intermediários e vídeos de revisão (vão no ZIP).
