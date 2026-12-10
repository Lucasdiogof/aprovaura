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
