# Aurudo 2.0 · Fase 9: integração experimental

Branch `feat/aurudo-2-fase5`, sobre a fase 8 (`44dd334a`) e já em dia com a main `4112c3bf`. Nada foi enviado ao remoto nem mesclado. Sem migrations, sem Supabase, sem mudanças em autenticação, pagamento, banco de questões, regras educacionais, ícones ou branding. Nenhum clipe foi regerado e nenhum modelo foi criado.

## 1. Decisões do dono nesta fase

Decisões tomadas durante a revisão das gravações:

| Pedido | Como ficou |
|---|---|
| "Não quero o mascote nas questões, só após terminar o bloco" | Nada do Aurudo durante a resolução. O `multiple_choice_view.dart` voltou a ser idêntico ao da main. O 2.0 aparece só no palco do resultado (`AurudoMascotView` → `Aurudo2Reaction`). |
| "Não gostei do mascote ali no onboarding" | O onboarding voltou a ser idêntico ao da main, com o mascote atual. O `Aurudo2Greeter` foi removido. |
| "Farmar aura: não gostei de um olho fechado" | O farm (`farm_in`/`loop`/`out`) saiu das telas: o 100% agora comemora (`celebrate`). Os clipes de farm continuam no bundle do piloto, mas nenhuma tela os toca, até o clipe ser refeito com os dois olhos iguais. |

## 2. Player (§11): auditoria e correções

Arquivo: `lib/features/aurudo_character/presentation/aurudo_video_player.dart`.

| Problema na fase 8 | Correção |
|---|---|
| A pausa nunca retomava (`_applyPlayState` só pausava). | Um único ponto decide: pausado, inativo (`TickerMode`) ou em repouso com `holdRest` → pausa; senão aplica a velocidade e dá play. |
| Velocidade e pausa enviadas antes da carga se perdiam. | São reaplicadas no `_start`, depois do `ready`. |
| Troca rápida empilhava decoders. | A carga diferente pendente é cancelada na hora (`_Cancelled`, `stats.cancelled`); só a mais recente vence. |
| `dispose` durante a carga deixava o `initialize` pendurado. | Cada slot tem timeout, conclui o `ready` com erro e se descarta sozinho. |
| Falha do repouso entrava em laço. | Uma reação que falha volta ao repouso; um repouso que falha chama `onFailure` uma vez e o `AurudoCharacter` desce de formato (vídeo → WebP → imagem estática). |
| `_firstFrame` confiava no `position` do timer de 100 ms. | Consulta `await position` a cada 8 ms até sair de zero, com timeout. |
| Cues perdidos quando o clipe terminava entre dois ticks. | No fim, dispara os cues não disparados antes de seguir. |
| Comandos antes do mount se perdiam. | O controller guarda a fila; o primeiro `take()` no mount pega a fila ou o repouso. |

**Testes.** `test/features/aurudo_character/aurudo_video_player_test.dart` tem 16 testes com uma plataforma de vídeo falsa. Cobrem:
- pausa e retomada; velocidade e pausa antes da carga; comando antes do mount;
- falha do repouso (uma vez) e erro de decoder em tempo de execução (sem laço);
- reação que falha volta ao repouso;
- troca rápida (2 vivos, 3 cancelados); dispose durante a carga;
- acerto de preload; orçamento de decoders ≤ 4;
- `TickerMode` desligado libera decoders; `holdRest`; cues no fim;
- ponto seguro, interrupção e saída do farm; política de transição.

Mais `aurudo2_integration_test.dart`: a flag indisponível; o Switch mostrando o legado; a escada de formatos; o mapa de reações; e um teste de regressão novo, o halo não empurra o texto.

**Validação.**
- `dart analyze` nas áreas tocadas: sem achados. Os 47 infos pré-existentes em outras áreas não foram mexidos.
- `flutter test` em aurudo_character, aurudo_reaction, questions e onboarding: **253 passaram, 1 pulado**.

## 3. Preload limitado (§9)

- `maxReady` vale 2 por padrão. O player mantém carregados, nesta ordem: o próximo da fila, a dica (`prepare`) e o repouso. Nunca o clipe já na tela.
- Teto de decoders vivos: frente + crossfade + 2 prontos = 4 (há teste).
- Ao sair da tela (`TickerMode` desligado) os prontos são liberados.

Medição real no emulador: tela "Medição" do laboratório, 50 pedidos aleatórios por modo, 140 dp. Arquivo `fase9/revisao/medicao/medicao_bench.jsonl`.

| | frio (`maxReady 0`) | preload (`maxReady 2`) |
|---|---|---|
| repouso inicial | 470 ms | 123 ms |
| 1º quadro sem preload, p50/p90/máx | 137 / 209 / 364 ms (n = 37) | 130 / 194 / 194 ms (n = 4) |
| 1º quadro com preload, p50/p90/máx | — | **10 / 24 / 61 ms (n = 34)** |
| cancelados | 11 | 10 |
| falhas | 0 | 0 |
| decoders vivos após sair | 0 | 0 |
| quadros da UI (Flutter) | 3307, média 42 fps | 3412, média 43 fps |
| quadros > 16,7 ms | 1111 | 1490 |
| raster p50/p90/máx | 4,0 / 17,1 / 46 ms | 6,6 / 17,8 / 73 ms |

**Leitura dos números.**
- O preload leva o primeiro quadro da faixa de 130–200 ms para 10–60 ms.
- O alvo de 150 ms **não é afirmado para aparelhos reais**: é um emulador x86 com decodificação por software.
- O fps acima é da **interface** (`FrameTiming` do Flutter), não do arquivo: os clipes são de 24 e 60 fps.
- Os quadros acima de 16,7 ms no emulador vêm do raster por software. Não serve como prova de jank (nem de ausência de jank) em aparelho. Por isso nada aqui diz "zero quadros perdidos".
- Os `dumpsys gfxinfo` gravados nos JSON das cenas contam só a superfície nativa e não os quadros do Flutter. Ficam como registro, não como métrica.

Memória (PSS do processo inteiro, emulador):
- questões, cerca de 144 MB;
- conquistas, cerca de 141 MB;
- resultado 100%, cerca de 138 MB.

## 4. Transições (§10)

Causa do fantasma E1↔E2: o repouso do rig (E1: idle, correct) e o dos clipes Wan (E2: greet, celebrate, comfort, entradas) diferem em cerca de 7% dos pixels. O crossfade de 120 ms da fase 8 mostrava dois anéis ao mesmo tempo.

Política (`AurudoCatalog.transition`):

| Caso | Transição |
|---|---|
| clipe marcado `cut` | corte seco |
| qualquer farm | corte seco (a pose difere em 17–18%) |
| mesma família | crossfade de 100 ms |
| E1↔E2 | 40 ms: um quadro e meio, sem fantasma visível |
| reação interrompida no meio | corte seco |

O clipe antigo é descartado (ou reciclado para os prontos) assim que a troca termina.

Comparativos em `fase9/revisao/transicoes/`, em tempo real e 4x mais lento: fade de 120 ms da fase 8 | política da fase 9 | corte seco.

## 5. Distribuição dos assets (§12)

- O conjunto versionado de produção é `lib/assets/mascot/aurudo2_pilot/`:
  - `360/*.mp4` = 2.698.966 B;
  - `480/*.mp4` = 4.150.501 B;
  - `still.webp` = 30.178 B;
  - `manifest.json` com sha256, bytes e ffprobe de cada arquivo (`python tool/aurudo2/e/manifest.py check` deu ok em 23 arquivos).
- O WebP animado **não vai para o celular**: foi movido para `aurudo2_pilot/webp/`, ignorado no git e fora do pubspec. Continua sendo o fallback na web e nos labs antigos.
- Os sets experimentais (`aurudo2`, `_d`, `_d2`, `_d3`, `_e`) **saíram do bundle**. Os labs das fases 5–8 que dependem deles precisam das linhas reativadas no pubspec para rodar.

**Impacto no APK.** Build de profile arm64 de `lib/main.dart`, 56,1 MB no total:

| Parte | Tamanho |
|---|---|
| assets `aurudo2_pilot` | 6,88 MB (MP4 já comprimido, não diminui no zip) |
| `androidx.media3` (ExoPlayer do `video_player`) | 2,50 MB de dex em profile, sem R8 |
| `io.flutter.plugins.videoplayer` | 70 KB |
| `flutter_shaders` | só Dart, desprezível |

O build "sem as dependências" não compila, porque a flag importa o player. Por isso o número vem da composição do APK, e não da diferença entre dois builds.

**Recomendação para produção.** Entregar só uma resolução, 360 (2,7 MB), ou separar por densidade via Play Asset Delivery. O release com R8 deve encolher o media3. As duas coisas ficam para quando houver decisão de lançar.

**Web.**
- Agora: imagem estática ou WebP; o `AurudoCharacter` escolhe pela escada.
- Futuro: um player HTML com o mesmo alfa empilhado em canvas, ou WebM VP9 com alfa (o Safari não tem alfa em WebM, então o empilhado é o caminho comum).
- Nada disso foi feito nesta fase.

## 6. Flag interna (§13)

- `lib/features/aurudo_character/aurudo2_flag.dart`:
  - `Aurudo2Flag.available` = `--dart-define=AURUDO2_LAB=true`;
  - `enabled` é um ValueNotifier que começa em `false`.
- Sem o define, o `Aurudo2Switch` devolve o legado sem nem escutar: **produção não muda**.

Mapa de usos do Aurudo no app:

| Onde | Fase 9 |
|---|---|
| `aurudo_reaction/.../aurudo_mascot_view.dart`: palco de reações (resultado do bloco, conquistas: nível, ofensiva, meta, resultado) | **Integrado atrás da flag.** Efeitos (LevelUp/Streak/DailyGoal) atrás do personagem; halo de aura no pico do salto (1,54 s) e dos braços (0,38 s). |
| `questions/.../multiple_choice_view.dart`: stage do resultado | Usa o `AurudoMascotView` acima: o 2.0 aparece **só no fim do bloco**. Durante as questões, nada. |
| `onboarding_page.dart` | **Não integrado** (decisão do dono). |
| simulado (sessão e resultado), map_quiz, envio de redação, revisão de erros, favoritos, prática rápida | Usam `AurudoIllustration`/`AurudoMascotView`. Onde passa pelo `AurudoMascotView`, a flag vale; o resto segue igual. |
| paywall | Não mexido (fora do escopo: pagamentos). |
| `intro_visuals` (mãos do farm) e `shared/widgets` de aura | Não substituídos. |

Mapa de reações (`aurudo2MoveFor`):
- levelUp, streak, dailyGoal, great e **perfectFarmAura** → `celebrate`;
- normal → `correct`;
- encourage → `comfort`.

## 7. Telas reais gravadas (§14–17)

Laboratório `lib/main_aurudo_fase9.dart`:
- usa as telas reais sobre repositórios falsos: sem Supabase, conta, pagamento ou dado de usuário;
- em português;
- com um interruptor de rollback no topo.

Gravações em `fase9/revisao/gravacoes/`:
- `questoes.mp4`:
  - 7 questões sem mascote, com acertos, 2 erros e uma questão de enunciado longo;
  - no fim, o resultado com o 2.0 comemorando e o halo;
  - rollback ao vivo para o Aurudo atual e de volta ao 2.0.
- `conquistas.mp4`: nível, ofensiva, meta do dia, "mandou bem" e acolhimento. Os efeitos ficam atrás e os textos e botões não esperam a animação.
- `resultado100.mp4`: o 100% comemorando (o farm está fora), e a saída no meio da animação descartando na hora.

Correção feita a partir das gravações: o halo de aura entrava no layout e, ao crescer até 1,3×, empurrava o título ao lado. Agora fica fora do layout (`Positioned.fill` + `OverflowBox`). Há teste de regressão.

## 8. Android isolado e iOS (§18–19)

- APK do laboratório: `build\app\outputs\flutter-apk\app-profile.apk` (x86_64, para emulador).
  - Instala como `com.lucasdiogof.aprovaura.aurudolab`, ao lado do AprovAura.
  - Comandos em `fase9/revisao/INSTRUCOES_ANDROID_IOS.md`.
- iOS: só instruções no mesmo arquivo. **A compatibilidade com iOS não está afirmada** (não houve Mac).

## 9. Limitações e pendências

- **Farm fora** até o clipe ser refeito com os dois olhos iguais. Exige uma nova geração ou retoque, o que não foi feito porque a fase proíbe novos experimentos generativos.
- Medidas apenas em emulador x86 com decodificação por software. Faltam um Android ARM real (primeiro quadro, jank, memória) e o iOS.
- `entrance_side`/`entrance_bottom` (3,5 s) ficaram sem uso nas telas, depois da saída do onboarding.
- O APK com 360 + 480 soma 6,9 MB de assets. Falta decidir a resolução, a entrega por densidade e o R8.
- Os labs das fases 5–8 dependem dos sets experimentais, que agora estão fora do pubspec.
- O roteiro de gravação (`tool/aurudo2/e/fase9_record.py`) dirige a interface pelo texto da acessibilidade. Se os textos mudarem, ele precisa de ajuste.
