# Aurudo 2.0 · Fase 10: fechamento e preparação para release

Branch `feat/aurudo-2-fase5`, sobre a fase 9 (`be115d57`). O commit desta fase é o topo da branch. Não houve push, merge, deploy nem publicação.

Esta fase não teve:
- pesquisa, modelo de IA, proposta 3D ou clipe novo;
- mudança em autenticação, pagamentos, backend, questões, onboarding ou regras educacionais.

## 1. Decisões de interface (mantidas, não mexidas)

| Decisão | Onde fica garantido |
|---|---|
| Nenhum mascote durante as questões | `multiple_choice_view.dart` idêntico à main. O palco só existe no resultado. |
| Aurudo só no resultado do bloco | `AurudoMascotView` → `Aurudo2Reaction`, atrás da flag |
| Onboarding com o Aurudo atual | `onboarding_page.dart` idêntico à main |
| 100% comemora | `aurudo2MoveFor(perfectFarmAura)` → `celebrate` (há teste) |
| Aurudo animado nas conquistas | palco de nível, ofensiva e meta do dia, com os efeitos atrás |
| Farm desligado nas telas do 2.0 | nenhuma reação mapeia para o farm. Os clipes e rigs continuam guardados em `aurudo2_lab/` e nos masters fora do git. |

## 2. Inventário: auditoria dos pontos de integração

O único ponto de entrada do Aurudo 2.0 no app é o `Aurudo2Switch` dentro de `AurudoMascotView` (`lib/features/aurudo_reaction/presentation/aurudo_mascot_view.dart`). `grep Aurudo2Switch|Aurudo2Reaction|AurudoCharacter(` em `lib/` acha só esse uso, mais os labs.

Os gestos possíveis vêm de `aurudo2MoveFor`:
- celebrate (100%, ótimo, nível, ofensiva, meta do dia, redação excelente ou ótima);
- correct (normal, redação em desenvolvimento);
- comfort (acolhimento, redação "encorajar");
- rest = idle (escrevendo, redação sem nota).

**Confirmado: são só idle, correct, comfort e celebrate.** Há teste que percorre todos os `AurudoReactionType` × `EssayReactionTier` e exige que cada um caia num clipe de produção (`aurudo2_integration_test.dart`, "toda reação das telas cai num clipe de produção").

## 3. Redução dos assets

O app agora distribui 4 clipes × 2 resoluções + still: **2.222.953 B, antes 6.879.645 B (−67,7%)**.
- 360 px: 872.174 B;
- 480 px: 1.320.601 B.

Detalhes em `fase10/revisao/TAMANHO_ANTES_DEPOIS.md`.

| O quê | Mudança |
|---|---|
| `lib/assets/mascot/aurudo2_pilot/` | Produção: idle, correct, comfort, celebrate (360/480), `still.webp`, `manifest.json`. É o único set no pubspec. |
| `lib/assets/mascot/aurudo2_lab/` (novo) | idle_e2, greet, farm_in/loop/out, entrance_side/bottom (360/480) e o seu próprio `manifest.json`. Versionado, **fora do pubspec**. Movido com `git mv`, mesmo sha256. |
| Catálogo (`aurudo_catalog.dart`) | `AurudoCatalog.production` lista os 4. Os clipes de lab apontam para `labSet`. |
| WebP (`webp/`) | Cada set tem o seu `webp/` (fora do git e do bundle). `AurudoClip.asset` aponta para lá. |
| Disponibilidade dos formatos | Sem mudança na regra: `AurudoFormats` sonda o idle de produção. Vídeo se houver MP4 360 e 480; WebP só se empacotado (nunca no app); still sempre. Um clipe de lab pedido sem estar no bundle falha em silêncio e volta ao repouso. |
| Empacotamento (`tool/aurudo2/e/pack_pilot.sh`) | Escreve cada clipe no set certo e o still em produção. Chama `manifest.py write`. |
| Manifesto (`tool/aurudo2/e/manifest.py`) | Um manifesto por set. `check` confere tamanho e sha256 dos dois e acusa arquivo a mais (ok: 23 arquivos). |
| Testes de integridade | Em `aurudo2_integration_test.dart`: o manifesto de produção tem só os 4 × 2 + still; cada arquivo bate em bytes e sha256; nada sobrando nas pastas; o pubspec empacota só `aurudo2_pilot`. |

**Checkout limpo.** Nada no build depende de arquivo temporário, peso de IA, venv ou dos quadros RGBA. Os MP4, o still e os manifestos estão versionados. O `pack_pilot.sh` só serve para refazer clipes a partir dos masters. Verificado com `git archive` do commit numa pasta nova (seção 10).

**Labs antigos.** Os labs das fases 5–8 usam clipes e sets fora do bundle. Para rodá-los, recoloque no `pubspec.yaml`, **sem commitar**:
- `aurudo_pilot_page` (fase 8): `- lib/assets/mascot/aurudo2_lab/360/` e `- lib/assets/mascot/aurudo2_lab/480/`;
- `main_aurudo_lab` e `main_aurudo_e_lab` (fases 5–7): as linhas dos sets experimentais (`aurudo2/`, `aurudo2_d/`, `_d2/`, `_d3/`, `_e/`), que continuam no disco.

O lab da fase 9/10 (`main_aurudo_fase9.dart`) usa só produção, e a medição dele também (o aceno e o farm saíram da sequência).

## 4. Pré-carregamento nos fluxos finais

- **Questões: zero decoders durante o bloco.** Nada do Aurudo 2.0 é montado na tela de questões. O palco nasce com o resultado e morre com ele.
- **Preparar a reação perto do fim do bloco: decidido não fazer.**
  - Exigiria um decoder vivo na última questão, justamente o que o pedido quer evitar.
  - O ganho (cerca de 120 ms no emulador) já fica coberto: até o primeiro quadro, o palco mostra o still do Aurudo, e os textos e botões do resultado não esperam a animação.
- **Palco de resultado e conquistas: orçamento fixo** (`maxReady: 1` no `Aurudo2Reaction`).
  - O gesto entra direto, sem passar pelo idle.
  - O idle carrega atrás enquanto o gesto toca.
  - No fim, a troca é quente e o decoder do gesto é descartado.
  - Máximo de 2 decoders durante o gesto e **1 em repouso**. Há teste: `alive == 2` durante e `alive == 1` em repouso, com o idle criado uma vez só.
- Ao sair da tela, ou com `TickerMode` desligado, tudo é liberado (há teste).
- O raster mediano maior da fase 9 (6,6 ms com preload de 2) vinha de manter 2 clipes extras. Com 1 no palco e 0 nas questões, esse custo some da resolução. A medição definitiva fica para o aparelho físico.

## 5. Auditoria final de estabilidade

| Ponto | Resultado | Evidência |
|---|---|---|
| Fallback estático | ok | Escada vídeo → WebP → still. Um repouso que falha avisa uma vez e desce (testes da fase 9). |
| Movimento reduzido | **corrigido** | Antes, ligar a redução de movimento no meio do gesto não parava o clipe (o player só olhava a flag nos pedidos novos). Agora o player corta para o repouso parado no quadro 0 e libera os pré-carregados. Há teste. |
| Reação uma vez | ok | Reconstruir o palco com o mesmo tipo não reencena (há teste). |
| Reabrir resultado já visto | ok | `instant` na montagem: nenhum gesto, repouso (há teste). |
| `instant` mudando sem mudar o tipo | **reproduzido e corrigido** | Ligar o `instant` no meio do gesto não fazia nada: o gesto seguia. Agora corta para o repouso. Desligar depois não reencena. Há 2 testes. |
| Sair da tela no meio | ok | Todos os decoders descartados e o contador global volta a 0 (há teste). |
| Descarte de controllers | ok | O `Aurudo2Reaction` descarta o seu controller; o player, todos os slots. |
| Flashes | ok | Até o primeiro quadro aparece o still. Textura vazia vira transparente (máscara preta), nunca um quadro preto. |
| Sobreposição de personagens | ok | Uma interrupção é corte seco; a troca entre famílias tem 40 ms; o farm está fora. |
| Textos e botões | ok | O halo fica fora do layout e com `IgnorePointer` (há teste); o personagem não captura toques. |
| A animação nunca bloqueia ações | ok | Nada no palco espera o vídeo; navegar e tocar funcionam durante o gesto. |
| Rollback | ok | Testes do `Aurudo2Switch`: sem a flag, só o legado. No lab, o interruptor alterna na hora. |

Testes: **263 passaram, 1 pulado** (pré-existente), 0 falhas. 6 testes novos do palco e 4 de integridade dos assets. `dart analyze` sem achados nas áreas tocadas. Veja `fase10/revisao/RESULTADO_TESTES.txt`.

## 6. Estratégia de ativação

**Atualização (integração definitiva, 12/12):** o 2.0 está **ligado por padrão** no build normal do app, sem define. Este é o estado atual e substitui o plano de ativação futura que estava aqui.
- `Aurudo2Flag.available = !kIsWeb && bool.fromEnvironment('AURUDO2', defaultValue: true)`:
  - Android e iOS: Aurudo 2.0 nos palcos de resultado e conquistas;
  - web: o Aurudo anterior, sempre.
- Fallback: se o vídeo não servir no aparelho, o palco volta sozinho ao Aurudo anterior. Isso vale para clipe ausente ou falha do decoder; o `AurudoMascotView` usa o `legacy`.
- Rollback de versão: `--dart-define=AURUDO2=false` no build volta ao Aurudo anterior no app inteiro.
- Correções desta integração:
  - **cores do vídeo:** o `pack_pilot.sh` convertia para YUV depois de o `maskedmerge` negociar YUV, e o vídeo saía escuro e dessaturado (azul médio 193 → 154). Os clipes foram refeitos com `format=rgb24` antes do `yuv420p`;
  - **repouso vivo:** flutuação contínua e suave no palco (±2,5% da altura, leve inclinação), desligada com movimento reduzido;
  - **segundo plano:** o player tira o vídeo da tela ao sair do primeiro plano, libera os decoders depois de um quadro sem ele e, na volta, mostra só o repouso.
- **Crash em segundo plano resolvido trocando o formato (12/12):** com o H.264, ir para o segundo plano no meio do gesto derrubava o app (SIGSEGV no raster do Impeller GLES, ~1 em 4). A causa era o `Scene.toImageSync` do `AnimatedSampler` sobre a textura de vídeo.
  - O app passou a tocar **WebP animado 480 px** (`aurudo2_pilot/webp/`, ~12 MB, versionado) pelo `AurudoClipPlayer`: imagens comuns, sem textura nem snapshot. Vale para Android e iOS.
  - O H.264 saiu da escada automática (WebP → imagem estática → mascote anterior) e só roda se o laboratório o forçar.
  - Validação no app real (emulador): 20 interrupções (10 durante o gesto, 2 delas bloqueando a tela, e 10 durante a flutuação), 0 crash do app, nenhum ExoPlayer aberto e memória estável (184–190 MB PSS); temas claro/escuro e movimento reduzido conferidos.
  - Corrigido junto: o player WebP só atendia o primeiro pedido depois de um ciclo do repouso (5,2 s); agora a comemoração entra na hora.

## 7. Android físico

- APK: `C:\Users\lucas\OneDrive\Desktop\Aurudo_Lab_Fase10_ARM64.apk`.
  - Verificado pelo manifesto e pelo conteúdo, não pelo comando: `com.lucasdiogof.aprovaura.aurudolab`, "Aurudo Lab", `1.5.1-aurudolab-f10`, arm64, 42,3 MB (compilado de um checkout limpo do commit `2778c7f2`), `AURUDO2_LAB=true` no binário, só os assets de produção, sem acesso a dados reais.
  - Detalhes em `APK_IDENTIFICACAO.md`, que também explica o APK errado da fase 9.
- Não havia celular conectado: o APK e o roteiro de avaliação (`INSTRUCOES_ANDROID.md`) ficaram prontos. Nenhuma hora extra de emulador foi gasta.

## 8. iOS

Ficou pronto o `PROMPT_AURUDO_VALIDACAO_IOS.md`, para uma sessão futura no Mac. Ele cobre:
- branch e commit, como recuperar o trabalho, dependências e arquivos;
- build isolado: o projeto não tem flavors (só o scheme `Runner`, bundle id fixo no `project.pbxproj`), então a troca do bundle id para `.aurudolab` é local e sem commit;
- player H.264 e AVPlayer, AnimatedSampler no Metal, transparência, desempenho (Instruments), fallback e testes.

**O iOS não foi testado: não se afirma que funciona.**

## 9. Web

Sem mudança e sem nova frente. Na web o vídeo com alfa empilhado não é usado e o WebP não é empacotado, então o `AurudoCharacter` cai na imagem estática.

Como a flag é falsa em produção, a web continua com o Aurudo atual. O comportamento anterior é a alternativa segura.

Futuro (não feito): um player HTML com o mesmo alfa empilhado em canvas, ou WebM VP9 com alfa só para o Chrome (o Safari não tem alfa em WebM).

## 10. Commit e verificação de checkout limpo

- Commits desta fase na branch, sem push e sem atribuição de IA:
  - `2778c7f2`: código, assets e documentos;
  - um commit seguinte, só de documentação, com os números do APK final.
- **Checkout limpo verificado.** `git archive 2778c7f2` numa pasta nova, sem `build/`, sem `.dart_tool` e sem arquivos ignorados. Depois:
  - `flutter pub get`: ok;
  - `flutter test test/features/aurudo_character`: 47 passaram, 1 pulado;
  - `flutter build apk --profile` do lab ARM64: ok, com só os 10 arquivos de produção no bundle.

  Nenhum arquivo temporário, peso de IA ou quadro foi necessário. O APK entregue é esse build.

## 11. Pendências

Veja `fase10/revisao/PENDENCIAS.md`.
