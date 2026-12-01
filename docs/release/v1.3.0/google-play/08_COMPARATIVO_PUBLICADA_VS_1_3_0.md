# 08 — Comparativo: publicada (1.2.0, versionCode 11) × 1.3.0 (versionCode 12)

> Leitura da Google Play Developer API em 01/12/2026 (service account do cofre via `vault.ps1 get`, só leitura, edição criada e descartada; nenhum segredo impresso) + docs/código. O que não pôde ser lido pela API está marcado [CONFIRMAR].

## 1. O que está publicado hoje (API)
| Item | Publicado |
|---|---|
| Produção | Release "10 (1.2.0)", versionCode **11**, status `completed`; notas: "Melhorias nas questões" (pt-BR). Trilhas beta, alpha e internal vazias |
| Bundles já enviados | 4, 7, 8, 10, 11 (12 livre; `RELEASE_CANDIDATO`) |
| Ficha | **Só pt-BR**: título "Aprovaura"; curta "Questões, simulados e redações para ENEM, vestibulares e concursos."; completa de 2.055 caracteres (IA de redação, mapas interativos, Aura, "matérias de interesse") |
| Detalhes | idioma padrão pt-BR; site https://lucksrei.com/projects/aura/; e-mail marketing@lucksrei.com |
| Assinatura | `aprovaura_premium` já existe (criada/atualizada em 25/11/2026 segundo o coordenador): base plans `monthly` (R$ 19,90, carência 7 dias) e `annual` (R$ 190,00, carência 14 dias), ambos ACTIVE, só região BR, sem ofertas; listagens pt-BR/en-US/es-419 com 1 benefício cada |
| Data safety, IARC, público-alvo, acesso, declarações | Não legíveis pela API pública: [CONFIRMAR no console] o estado atual |

## 2. O que a 1.3.0 muda
| Área | 1.2.0 publicada | 1.3.0 comercial | Ação no console |
|---|---|---|---|
| Versão | 1.2.0 (11) | 1.3.0 (12), AAB assinado (RELEASE_CANDIDATO: pasta `…1.3.0+12-final-98079ca`; confirmar a versão final, ver 10) | Enviar AAB |
| Modelo | Sem Premium no servidor | Premium mensal/anual + teste 72 h + paywall + "Minha assinatura" (flags do servidor) | Ficha (01), assinatura (03), declarações (05), ativação coordenada (09) |
| Permissão BILLING | `in_app_purchase` já estava no pubspec da 1.2.0 (commit 508dfbb), logo `com.android.vending.BILLING` provavelmente já constava | Presente (Play Billing Library 9.1.0 via `in_app_purchase_android 0.5.5`) | [CONFIRMAR] comparando `aapt2 dump permissions` dos AABs 11 e 12 |
| Demais permissões | INTERNET [CONFIRMAR] | INTERNET, BILLING, ACCESS_NETWORK_STATE, USE_BIOMETRIC/USE_FINGERPRINT (plugin) | Nada a declarar |
| Login | e-mail/senha | + Google (nativo) e Apple (via navegador no Android), "Complete seu cadastro", senha opcional | Data safety: IDs de usuário/nome; política; instruções de acesso (06) |
| Confirmação de e-mail | opcional/desligada | Obrigatória quando ativada (código de 6 dígitos, Resend) | Data safety (e-mail: comunicações); política; ativação 09 |
| IA de redação | Estado anterior: [CONFIRMAR] (a ficha atual anuncia IA) | Correção por IA, 3/dia, só Premium/teste, Groq + Cloudflare, sem identificadores | Declaração de IA (05), Data safety (04), política §5 |
| Programa de parceiros | — | Campo de código no cadastro/Minha conta; portal de professores (web) e portal admin (web) | Texto na ficha; política §9 |
| Idiomas do app | PT/EN/ES | PT/EN/ES | Ficha en-US e es-419 NOVAS |
| Público-alvo | [CONFIRMAR] (checklist antigo propunha 13+) | **Todas as idades** (decisão do dono 01/12) | Declarar público-alvo conforme `docs/release/GOOGLE_PLAY_DECLARACOES.md` |
| Política de Privacidade | URL publicada versão 2026-09-28 (sem login social, ainda descreve Gemini) | Nova versão 2026-12-01 (07), ainda não publicada | Publicar (09) |
| Termos | 404 | Novos Termos 2026-12-01 | Publicar (09) |
| Data safety | [CONFIRMAR] | Ver 04: nome, e-mail, IDs, outras infos, histórico de compras, interações, conteúdo do usuário | Reenviar formulário |
| Classificação IARC | [CONFIRMAR] | Compras digitais = sim | Refazer questionário (05) |
| Anúncios | Não | Não | Manter |
| Exclusão de conta | [CONFIRMAR] | App + URL | Declarar (04/05) |
| Assinatura no Play | Existe sem uso | Em uso | Conferir/ajustar (03), RTDN, license testers |
| Notas da versão | "Melhorias nas questões" | 02 (3 idiomas) | Colar |
| Ficha | pt-BR "Aprovaura" | 01 (pt-BR, en-US, es-419) | Colar; título muda para "AprovaAura: ENEM e Vestibular" |
| Cabeçalho `x-aura-client` | Ausente | Presente (política de apps antigos; `legacy_client_policy='allow'`) | Usar o AAB final 98079ca ou posterior |
| Target/min SDK | [CONFIRMAR] | min 24, target/compile 36, páginas de 16 KB | Nada |
| Acervo | menor | 10.630 questões servidas (10.660 no banco), 82 matérias (30/11) | Texto da ficha |

## 3. Riscos de transição
- Apps antigos (≤1.2.0) continuam com acesso enquanto `legacy_client_policy='allow'`; só passam a 402 com `'block'` (09, passo de endurecimento).
- A ficha publicada já anuncia IA e a política publicada ainda cita Gemini: divergência existente; a publicação da nova política corrige.
- Assinatura criada antes do envio do AAB: não há conflito (o Play só exige o produto ativo e a Billing no APK).
