# Roteiro de screenshots — AprovaAura 1.3.0

> Data-base: 30/11/2026. **Nenhuma imagem foi gerada.** Lista de telas, ordem, tamanhos e regras. Dimensões exigidas mudam: [VERIFICAR] nos consoles na hora. Sem senhas/e-mails reais nas capturas; usar conta demo com dados fictícios.

## 1. Regras gerais
- Capturar a **nova identidade visual** (logo/ícone aprovados; nunca trocar logo aprovada).
- **Não mostrar correção de redação por IA, nota estimada, "IA" nem Premium cobrando.** O acervo antigo `docs/screenshots/{pt-BR,en,es}` (18 `.webp` por idioma, 54 no total, 08/10/2026) contém `essay-correcting`, `essay-score` e outras telas da identidade anterior: **não reutilizar**; serve só de referência de enquadramento.
- Sem alegações de aprovação/resultados garantidos; sem marcas do Inep/MEC; sem dados pessoais reais; relógio 9:41 (iOS) e bateria cheia; sem barras de depuração ("debug").
- Mostrar o app com a **flag Premium desligada** (sem faixa de teste/assinatura). Se o dono quiser capturas do paywall, só na ativação comercial, e a Apple exige uma captura de revisão do paywall por produto.
- Um conjunto por idioma: pt-BR (principal), en-US, es. Conteúdo das questões está em português nos três; para EN/ES, capturar a interface traduzida (tela da Home, objetivo, progresso) e legendas no idioma. [VERIFICAR] se aparece texto em PT nas telas EN/ES; se aparecer, preferir telas sem questão ou aceitar com legenda explicando.
- Tema claro nas capturas principais; 1–2 em tema escuro (segunda sequência opcional).
- Legenda (texto sobre a captura) curta, factual: ver §4.

## 2. Telas e ordem (8 por idioma; mínimo 2 no Google, 1 na Apple)
| # | Tela | Estado a mostrar | Rota/caminho | Legenda sugerida (pt-BR) |
|---|---|---|---|---|
| 1 | Escolha do objetivo / onboarding | ENEM, Vestibulares, Concursos visíveis | Onboarding | "Escolha seu objetivo" |
| 2 | Home | Atalhos, progresso, sequência de dias, saudação | `/home` | "Seu estudo em um só lugar" |
| 3 | Matérias do objetivo | Grade com as matérias do objetivo e contagem de questões (82 matérias no total) | Praticar | "Matérias do seu objetivo" |
| 4 | Questão com alternativas | Questão, alternativas, seleção | Prática | "Questões de múltipla escolha" |
| 5 | Resposta com gabarito e explicação | Após responder, gabarito + explicação | Prática | "Gabarito e explicação" |
| 6 | Simulado personalizado | Escolher matérias, nível, número de questões | Simulados | "Monte seu simulado" |
| 7 | Revisão de erros / favoritos | Lista de erros com filtro por matéria | Revisão de erros / Favoritos | "Volte ao que você mais erra" |
| 8 | Progresso por objetivo | Gráficos/XP/Aura, sequência | Perfil / Progresso | "Acompanhe sua evolução" |
Opcionais: login com Google/Apple (tela de entrada), tema escuro, mapa (quiz de mapas), Perfil com idioma/tema, Minha conta com "Criar senha" e professor (útil para a revisão, mas não para a ficha).
**Para o revisor/ficha de privacidade (não publicar na loja):** Perfil → "Excluir minha conta" e tela de login com Google e Apple.

## 3. Tamanhos
### Apple App Store [VERIFICAR no console]
| Dispositivo | Pixels (retrato) | Quantidade | Obrigatório? |
|---|---|---|---|
| iPhone 6,9" (16/15 Pro Max) | 1320×2868 (aceitos também 1290×2796, 1260×2736) | 1–10 | **Sim** |
| iPhone 6,5" | 1284×2778 ou 1242×2688 | 1–10 | Só se não houver 6,9" |
| iPad 13" (M4/Air/Pro) | 2064×2752 (ou 2048×2732) | 1–10 | **Sim** (app roda em iPad) |
JPEG ou PNG, RGB, **sem canal alfa**, sem cantos arredondados. Ícone 1024×1024 sem alfa. Prévia em vídeo (opcional): 15–30 s por tamanho.
### Google Play [VERIFICAR no console]
| Item | Especificação | Quantidade |
|---|---|---|
| Capturas de telefone | JPEG/PNG 24 bits sem alfa; lado menor ≥ 320 px, maior ≤ 3840 px; proporção até 2:1 (ex.: 1080×1920 ou 1080×2400) | 2–8 por idioma |
| Tablet 7" e 10" | ≥ 320 px; recomendado 1200×1920 (7") e 1600×2560 (10") | até 8 cada (opcional) |
| Ícone | 512×512 PNG 32 bits, ≤1 MB | 1 |
| Gráfico de destaque (feature graphic) | 1024×500 JPEG/PNG 24 bits sem alfa | 1 (**inexistente no repo; pendente**) |
| Vídeo promocional | URL do YouTube (opcional) | 0–1 |

## 4. Legendas (3 idiomas)
| # | pt-BR | en-US | es |
|---|---|---|---|
| 1 | Escolha seu objetivo | Pick your goal | Elige tu objetivo |
| 2 | Seu estudo em um só lugar | Your study in one place | Tu estudio en un solo lugar |
| 3 | Matérias do seu objetivo | Subjects for your goal | Materias de tu objetivo |
| 4 | Questões de múltipla escolha | Multiple-choice questions | Preguntas de opción múltiple |
| 5 | Gabarito e explicação | Answer key and explanation | Clave y explicación |
| 6 | Monte seu simulado | Build your mock exam | Arma tu simulacro |
| 7 | Volte ao que você mais erra | Review what you miss most | Repasa lo que más fallas |
| 8 | Acompanhe sua evolução | Track your progress | Sigue tu progreso |

## 5. Como capturar (instruções ao dono/equipe; nada executado)
1. Build de release/profile com a conta demo; flag Premium desligada; sem banner de debug.
2. iOS: simulador iPhone 17 Pro Max (6,9") e iPad Pro 13" em 9:41; salvar PNG sem alfa. Android: emulador Pixel com 1080×2400 (ou 1080×1920) e, para tablet, perfil 10". Converter webp→png se necessário.
3. Repetir em pt-BR, en-US e es com o idioma do app (Configurações → Idioma).
4. Revisar cada imagem contra as regras do §1 e anotar em `docs/screenshots/` o conjunto novo (pasta separada por versão, ex.: `docs/screenshots/v1.3.0/`), em tarefa à parte.

## 6. Pendências
### Conferência do acervo `docs/screenshots/` (30/11/2026)
Existe só o acervo de 08/10/2026: 18 arquivos por idioma (pt-BR, en, es), todos `.webp` de **590×1280**. Nenhum serve para a 1.3.0:
- **Formato/tamanho:** `.webp` não é aceito (lojas pedem JPEG/PNG); 590×1280 não atinge nenhum tamanho exigido pela Apple (6,9" ou iPad 13") e tem proporção 2,17:1, acima do limite de 2:1 do Google Play.
- **Conteúdo desatualizado:** identidade visual anterior; `essay-correcting`, `essay-score` (correção por IA, desligada) e `trail`, `trail-topics`, `trail-question` (trilhas, fora do foco atual do app) não podem ser usados; `home`, `practice`, `practice-more`, `topics`, `mock-build`, `mock-build-more`, `mock-question`, `profile`, `level-up`, `map`, `map-done`, `essay-list`, `essay-proposal` são da interface antiga (sem cards de objetivo, sem as 82 matérias).

Faltam, por idioma (pt-BR, en-US, es), as 8 telas do §2:
| # | Tela | Equivalente antigo (só referência de enquadramento) | Situação |
|---|---|---|---|
| 1 | Escolha do objetivo | nenhum | falta |
| 2 | Home | `home` | desatualizado |
| 3 | Matérias do objetivo | `practice`, `practice-more` | desatualizado |
| 4 | Questão com alternativas | `mock-question` | desatualizado |
| 5 | Gabarito e explicação | nenhum | falta |
| 6 | Simulado personalizado | `mock-build`, `mock-build-more` | desatualizado |
| 7 | Revisão de erros / favoritos | nenhum | falta |
| 8 | Progresso por objetivo | `profile`, `level-up` | desatualizado |
Em cada tamanho: iPhone 6,9" e iPad 13" (Apple) e telefone Android (Play); tablet Android opcional. Total mínimo recomendado: 8 telas × 3 idiomas × 3 tamanhos = 72 imagens, mais o feature graphic 1024×500 do Play.

- Capturas na nova identidade e feature graphic: não existem.
- Capturas do paywall/Minha assinatura (Apple 3.1.2): não existem e **não são necessárias na 1.3.0** (gratuita, sem assinaturas anexadas). Serão exigidas na versão iOS que anexar as assinaturas (ex.: 1.3.1).
- Conferir se as telas EN/ES mostram conteúdo (questões) em português; decidir enquadramento.
