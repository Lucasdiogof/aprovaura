# Capturas de validação visual

Geradas em 10/12/2026 a partir do harness `tool/learning_preview` (Flutter Web em Chromium, DevTools). Dados: fichas do seed final (`out/theory_seed_final.json`) e trilhas do `tracks_seed.json`, servidos por um repositório **fake em memória** — não há Supabase real por trás. Tamanhos emulados (celular 390×844 @2x, tablet 820×1180 @2x, desktop 1440×900); não são aparelhos físicos.

Reproduzir: `flutter run -d chrome -t tool/learning_preview/main_preview.dart` e abrir `/?lang=pt|en|es&theme=light|dark&screen=home|subject|reader|trails|trail|step[&slug=..&subject=..&tab=theory|trails&pos=N][&offline|&error|&empty|&slow|&homeempty|&opened=<slug>]`.

| Arquivo (screenshots/) | Tela | Idioma | Tema | Tamanho |
|---|---|---|---|---|
| 01_mobile_home_trilha_pt_escuro | Home com trilha em andamento | pt | escuro | celular |
| 02_mobile_home_ficha_sem_trilha_en_claro | Home "Keep reading" (ficha aberta, sem trilha) | en | claro | celular |
| 03_mobile_home_sem_estudo_es_escuro | Home sem estudo iniciado (linha discreta) | es | escuro | celular |
| 04_mobile_materia_teoria_es_escuro | Matéria, aba Teoria | es | escuro | celular |
| 05_mobile_materia_trilhas_pt_claro | Matéria, aba Trilhas | pt | claro | celular |
| 06_mobile_leitor_formulas_pt_escuro | Leitor com fórmulas | pt | escuro | celular |
| 07_mobile_leitor_en_claro | Leitor (tradução en) | en | claro | celular |
| 08_mobile_lista_trilhas_es_escuro | Lista de trilhas | es | escuro | celular |
| 09_mobile_trilha_detalhe_en_claro | Detalhe da trilha | en | claro | celular |
| 10_mobile_etapa_pt_escuro | Folha da etapa | pt | escuro | celular |
| 11_estado_vazio_teoria_pt_escuro | Estado vazio | pt | escuro | celular |
| 12_estado_erro_trilhas_pt_escuro | Estado de erro | pt | escuro | celular |
| 13_estado_offline_leitor_pt_escuro | Offline sem cópia | pt | escuro | celular |
| 14_estado_carregando_pt_escuro | Carregando | pt | escuro | celular |
| 15_tablet_materia_trilhas_en_escuro | Matéria/Trilhas | en | escuro | tablet |
| 16_tablet_leitor_pt_claro | Leitor | pt | claro | tablet |
| 17_desktop_trilha_es_claro | Detalhe da trilha | es | claro | desktop |
| 18_desktop_abas_largura_corrigida_pt_escuro | Abas após a correção de largura | pt | escuro | desktop |

## Defeitos encontrados e corrigidos nesta validação
- Fórmula em linha (`$f(x)$`) quebrava o parágrafo em vários blocos; agora flui como texto (teste de regressão em `theory_ui_test.dart`).
- Abas da matéria esticavam além da coluna de leitura no desktop; limitadas a 640 px.

## Observações editoriais vistas nas capturas
- Várias fichas ainda têm fórmulas em texto simples (ex.: `1,02^12`, `(1 + i_maior)^k`) fora de LaTeX: legível, mas a conversão para LaTeX é pendência editorial.
- Dados do harness: algumas traduções en/es das fichas são só de duas fichas escritas à mão; títulos de trilha em es às vezes vêm do pt (fixture), não do app.
- Não validado: aparelhos reais Android/iOS, Safari/Firefox, leitor de tela, escala de fonte do sistema (coberta apenas por widget tests até 1,5×).

## Rodada 2 (11/12/2026): abas sem salto, Home, erros de regra, foco, fonte 2.0

Mesmo harness, servido por `python -m http.server` sobre `flutter build web -t tool/learning_preview/main_preview.dart`. Parâmetros novos: `saved` (há cópia salva da disponibilidade: abas no 1º frame), `newsteps=N` (trilha concluída com N etapas novas), `rule=step_locked|theory_not_read|practice_not_reached` (recusa ao marcar etapa; tocar em "Marcar teoria como estudada" na etapa `pos=6`), `scale=2` (fonte do sistema). Celular 390×844 @2x, tablet 820×1180 @2x, desktop 1440×900 (emulados). As 19–24 foram feitas antes das correções de fonte grande (sem diferença visual em fonte 1.0).

| Arquivo (screenshots/) | O que prova | Idioma | Tema | Tamanho |
|---|---|---|---|---|
| 19_mobile_materia_abas_reservadas_carregando_pt_escuro | 1º acesso sem cópia: barra-esqueleto (mesma altura, sem rótulos) + carregando; conteúdo ainda não desenhado | pt | escuro | celular |
| 20_mobile_materia_tres_abas_pt_escuro | Resposta chegou: barra real exatamente onde estava o esqueleto (comparar com 19) | pt | escuro | celular |
| 21_mobile_materia_copia_salva_abas_no_1o_frame_en_claro | Com cópia salva (`saved&slow`): abas corretas já no 1º frame, rede ainda pendente | en | claro | celular |
| 22_mobile_materia_so_teoria_es_escuro | `notrails`: só Preguntas + Teoría | es | escuro | celular |
| 23_mobile_materia_so_trilhas_pt_claro | `notheory`: só Questões + Trilhas | pt | claro | celular |
| 24_mobile_materia_so_questoes_sem_barra_pt_escuro | `notheory&notrails`: nenhuma barra, nenhuma aba vazia | pt | escuro | celular |
| 25_mobile_home_com_conteudo_pt_claro | Home "Continue estudando" + "Ver trilhas" (após correção do alinhamento) | pt | claro | celular |
| 26_mobile_home_continuar_sem_ver_trilhas_en_escuro | Continuar sem trilhas publicadas: sem "See trails" | en | escuro | celular |
| 27_mobile_home_trilha_concluida_etapas_novas_pt_escuro | Trilha concluída que ganhou etapas: "10 de 12 etapas · 2 etapas novas" | pt | escuro | celular |
| 28_mobile_etapa_erro_etapa_bloqueada_pt_escuro | Recusa `step_locked`: "Conclua antes as etapas 1, 2." | pt | escuro | celular |
| 29_mobile_etapa_erro_teoria_nao_lida_en_claro | Recusa `theory_not_read` | en | claro | celular |
| 30_mobile_etapa_erro_pratica_nao_atingida_es_escuro | Recusa `practice_not_reached`: "Faltan 7 preguntas…" | es | escuro | celular |
| 31_mobile_fonte2x_abas_reservadas_pt_escuro | Fonte 2.0: esqueleto com a mesma altura da barra real (comparar com 33) | pt | escuro | celular |
| 32_mobile_fonte2x_abas_ANTES_palavra_partida_pt_escuro | **Defeito (antes)**: "Questõ/es" partido no meio com fonte 2.0 | pt | escuro | celular |
| 33_mobile_fonte2x_abas_corrigidas_pt_escuro | Depois: rótulo inteiro numa linha, encolhido só o necessário | pt | escuro | celular |
| 34_mobile_home_sem_conteudo_nada_es_claro | Home sem conteúdo nem estudo (`empty&homeempty`): seção some | es | claro | celular |
| 35_mobile_fonte2x_home_etapa_nova_es_claro | Fonte 2.0: título da trilha inteiro (4 linhas) e "1 etapa nueva" | es | claro | celular |
| 36_desktop_foco_teclado_aba_pt_escuro | Foco de teclado (Tab) visível na aba Questões, distinto da selecionada | pt | escuro | desktop |
| 37_desktop_foco_teclado_ficha_pt_escuro | Foco de teclado no cartão de ficha | pt | escuro | desktop |
| 38_desktop_home_etapas_novas_foco_es_claro | Home desktop com foco no cartão "continuar" e "3 etapas nuevas" | es | claro | desktop |
| 39_tablet_materia_tres_abas_trilhas_en_escuro | Tablet: 3 abas limitadas a 640 px, aba Trails | en | escuro | tablet |
| 40_tablet_etapa_erro_pratica_nao_atingida_pt_claro | Tablet: folha da etapa com recusa de prática | pt | claro | tablet |
| 41_desktop_materia_copia_salva_so_teoria_es_claro | Desktop com cópia salva: 2 abas no 1º frame | es | claro | desktop |

### Defeitos encontrados e corrigidos nesta rodada
- **Barra de abas surgia depois e empurrava o conteúdo**: agora cópia salva no 1º frame ou esqueleto da mesma altura; conteúdo só nasce na posição final (19/20/21/31; testes de `getTopLeft`).
- **Fonte 2.0 partia "Questões" no meio da palavra** (32): rótulo numa linha com `FittedBox.scaleDown` (33).
- **Altura da barra variava com a aba selecionada em fonte grande** (borda de 1,5 px só na selecionada ocupava espaço; esqueleto ficava ~2,5 px mais baixo): borda sempre presente, transparente fora da selecionada.
- **"Ver trilhas" da Home centralizado no meio da linha** em vez de alinhado à direita: `Align(centerEnd)` (25).
- **Título da trilha na Home cortado com reticências em fonte 2.0**: até 4 linhas com fonte > 1,3 (35).

### Observações (não corrigidas)
- A mensagem de recusa aparece no pé da folha, abaixo de "Praticar", longe do botão que falhou (28–30, 40): legível e anunciada, mas poderia ficar junto da ação.
- Números da recusa de prática vêm do fake (detalhes fixos), não da etapa exibida ("Faltam 7" com "0 de 8").
- Títulos de fichas em es/en continuam do pt no fixture (22); Home do harness ocupa a largura toda no desktop (a Home real tem a própria coluna).
- Não validado: aparelhos reais, Safari/Firefox, leitor de tela real; esqueleto em rede real lenta (só simulado por `slow`).
