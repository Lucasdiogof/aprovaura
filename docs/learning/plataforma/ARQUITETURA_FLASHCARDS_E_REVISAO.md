# Flashcards, revisão espaçada, traduções e integração — arquitetura recomendada

Status: **PROPOSTA para aprovação do dono. Nada implementado, nenhuma migration criada.** Data: 11/12/2026.
Verificado: não existe nada de flashcards no app, no banco local nem em `tool/` (grep em `lib/`, `supabase/`, `tool/`; só o ROADMAP citava como "fora de escopo", agora superado).

## 1. Princípios (herdados da infra de teoria e da performance)
1. **Mesmo catálogo**: todo flashcard aponta para `catalog_nodes.id` real. Nenhum catálogo paralelo.
2. **Mesmo gate**: leitura exige `content_access_ok()` (Premium/trial como as questões). Sem plano, preço ou entitlement novo.
3. **Nada pré-criado por usuário**: linhas por usuário só nascem na primeira interação (primeira revisão ou "suspender").
4. **Escrita idempotente e offline-first**: eventos de revisão carregam um UUID gerado no cliente; reenviar nunca duplica nem corrige duas vezes.
5. **Sem XP novo**: flashcards não concedem XP/pontos nem alteram streak na v1 (ver §8).
6. **Leitura leve**: telas usam RPCs de resumo (contagens) e só baixam o texto das cartas da sessão corrente.

## 2. Algoritmo: recomendação = SM-2 modificado agora, FSRS depois por *replay*
| Critério | SM-2 (modificado) | FSRS |
|---|---|---|
| Estado por cartão | 4 números (`ease`, `interval_days`, `reps`, `lapses`) + `due_at` | stability, difficulty, state + 17–21 pesos globais |
| Implementação | ~40 linhas, igual em SQL e Dart | ~150 linhas, pesos otimizados por usuário ou fixos |
| Offline | previsão do próximo intervalo no cliente = servidor (puro) | idem, porém mais sensível a divergência de ponto flutuante |
| Sincronização | trivial: função pura sobre o log | idem, mas pesos mudam o resultado ao otimizar |
| Qualidade | boa, mais revisões que o FSRS (≈20–30% a mais) | melhor retenção por revisão |
| Manutenção | baixa | média (parâmetros, versão, otimização) |

Decisão proposta: **SM-2 modificado com 4 notas (Errei / Difícil / Bom / Fácil)**, passos de aprendizado curtos (1 min, 10 min, 1 dia) e *fuzz determinístico* (derivado de `flashcard_id+reps`, nunca aleatório, para o servidor e o cliente concordarem). O **log de revisões é a fonte da verdade** e guarda `algo`/`algo_version`; o estado em `user_flashcard_state` é derivado. Migrar para FSRS = replay do log com outra função, sem pedir nada ao aluno. Só vale migrar quando houver volume de dados reais para avaliar.

## 3. Modelo de dados (rascunho, `public`, RLS ligada)
Conteúdo (escrita só `service_role`, como `theory_sheets`):
- `flashcards(id text pk, catalog_node_id uuid fk, subject text, kind text, level text, front_md, back_md, hint_md, source_sheet_id uuid null, review_state, published bool default false, version int, content_hash text, created_at, updated_at)`. `kind` ∈ conceito, pergunta_resposta, formula, vocabulario, data, comparacao, regra, erro_frequente. Mesmo `review_state`/regra de publicação das fichas (só `aprovada` por humano publica).
- `flashcard_categories(flashcard_id, category)` (mesmo desenho de `theory_sheet_categories`; ENEM/Vestibular/Concurso).
- `flashcard_translations(flashcard_id, locale in ('en','es'), front_md, back_md, hint_md, source_version int)`.
- Índices: `(catalog_node_id) where published`, `(subject) where published`.

Usuário (nunca escrita direta; só RPC `security definer`; `revoke` de tudo para `anon`/`authenticated`):
- `user_flashcard_reviews(id uuid pk /*gerado no cliente*/, user_id, flashcard_id, grade smallint 1..4, reviewed_at timestamptz, duration_ms int null, algo text, algo_version int, received_at default now())`. Append-only. Retenção: manter; é pequeno (≈ 1 linha/cartão revisado).
- `user_flashcard_state(user_id, flashcard_id, state in ('learning','review','relearning'), due_at, interval_days, ease numeric, reps, lapses, last_reviewed_at, suspended bool, pk(user_id, flashcard_id))` + índice `(user_id, due_at) where not suspended`.
- Cartas "novas" (nunca vistas) **não têm linha**: são cartas publicadas do nó sem estado do usuário, entregues em ordem estável (`position`/`id`) até o limite diário de novas.

## 4. RPCs (contrato)
| RPC | O que faz | Custo |
|---|---|---|
| `get_flashcard_overview(p_category, p_locale)` | por matéria/nó: `total`, `due`, `new_available`, `learned`; é a única chamada da tela inicial de flashcards e do selo "revisões pendentes" | 1 consulta agregada, sem corpo de carta |
| `get_flashcard_session(p_node_id?, p_subject?, p_category?, p_locale, p_limit default 20, p_new_limit default 10)` | devolve as cartas vencidas primeiro, depois novas, com `front/back/hint` no idioma (fallback pt-BR + `requested_locale_served`) | 1 consulta, limitada |
| `submit_flashcard_reviews(p_reviews jsonb)` | lote `[{id, flashcard_id, grade, reviewed_at, duration_ms}]` (máx. 200); `on conflict (id) do nothing`; recalcula o estado do cartão pelo log em ordem `(reviewed_at,id)`; devolve `{accepted, duplicates, rejected[], next_due[]}` | O(n) no lote |
| `set_flashcard_suspended(p_flashcard_id, p_value)` | suspende/retoma | 1 linha |
| `get_due_summary(p_category)` | `{due_now, due_today, streak_days_with_reviews?}` para a home | 1 consulta |

Regras: `PT402 premium_required`/`PT409 flashcard_unavailable` no mesmo padrão dos contratos de teoria; rejeitar `reviewed_at` > agora+5 min ou < agora−90 dias (relógio quebrado do aparelho), sem derrubar o lote inteiro (item vai em `rejected` com motivo).

## 5. Offline e sincronização
- Fila local `offline.v1.usr.<uid>.fc.queue` (eventos pendentes, cada um com UUID) e cache da última sessão `offline.v1.usr.<uid>.fc.session.<hash>` (protegidos: limpos por `clearProtectedContent()` no logout/troca de conta, como `qpages.*`).
- O aluno revisa offline: o cliente aplica o mesmo SM-2 puro (testes de paridade Dart×SQL com vetores fixos) para decidir a próxima carta; envia a fila **na próxima ação online** (mesmo comportamento já validado das respostas de questões) e também ao abrir a tela.
- Reenvio idempotente: o UUID do evento é a chave; o servidor devolve `duplicates` e o cliente remove da fila. Evento rejeitado definitivamente (cartão despublicado) é descartado com aviso discreto.
- Conflito entre aparelhos: vence a ordem cronológica do log (`reviewed_at`), nunca "último a sincronizar".

## 6. Traduções (pt-BR, en, es) para todo o conteúdo educacional
- **Ids compartilhados entre idiomas**: o registro base é pt-BR; `*_translations(<id>, locale, …, source_version)` guarda en/es. Progresso, estado SM-2 e favoritos usam só o id base → **independem do idioma** (trocar de idioma não perde nada).
- `source_version` na tradução vs `version` do conteúdo base: tradução com `source_version < version` é **desatualizada**; o validador acusa e o app serve o texto pt-BR se a tradução estiver desatualizada **apenas** para fichas/cartas cujo significado mudou (flag `translation_stale` no contrato; sem flag, serve a tradução antiga).
- Fallback: faltou o idioma → serve pt-BR com `requested_locale_served=false` (já existe nas RPCs de teoria; mesmo contrato nos flashcards). A UI mostra uma etiqueta discreta "disponível em português".
- Faltantes: o inventário (`tool/content/learning/pacote/`) lista por id o que falta em en/es; nenhum texto é traduzido por esta frente.
- Cache por idioma: a chave inclui o locale (`...<locale>...`); trocar o idioma não invalida o outro.

## 7. Integração (fluxo Barroco)
Artes → Movimentos brasileiros → **Barroco** (um `catalog_nodes.id`):
1. Aba Teoria do nó lista as fichas (`list_theory_sheets`, sem corpo). Abrir ficha → `get_theory_sheet` sob demanda.
2. "Praticar este tópico" → fluxo atual de questões (`practice_overview` / `get_catalog_questions_page`), sem mudanças.
3. Erros viram sugestão: a revisão de erros existente (`error_review`) já agrega por tópico; a sugestão "revisar teoria/flashcards deste tópico" usa o **mesmo nó** (sem tabela nova).
4. "Memorizar" → `get_flashcard_session(p_node_id)`; cartões novos entram pelo limite diário.
5. Trilha: etapa `mixed` (teoria+prática) já existe; etapas `flashcards` e `error_review` entram como `kind` novo **opcional** (versão 1.1 do contrato) e marcam conclusão pelo mesmo `record_track_step_progress` (`flashcards_done` quando as vencidas do nó da etapa chegam a zero ou o mínimo configurado de cartas é revisado).
6. Retomar a trilha: `get_continue_learning` (existe) passa a considerar a etapa pendente de flashcards.
Nenhum dado é copiado entre recursos; tudo referencia `catalog_node_id`.

## 8. XP e pontuação (decisão pendente do dono)
Hoje XP só vem de questões respondidas e de `register_activity_completion`. **Recomendação: nenhum XP por flashcard/ficha na v1**; contar "dia estudado" para o streak exigiria alterar `register_activity_completion` (função crítica, fora de escopo). Se o dono quiser, a v2 reutiliza essa função com chave idempotente por `(user, dia, 'flashcards')` e teto diário. Ver `AUDITORIA_OUTROS_RECURSOS.md`.

## 9. Interface (sem mudar a identidade visual)
- `CatalogListPage`: abas **Questões | Teoria | Trilhas** já aparecem por disponibilidade real (`get_learning_availability`, com cache). Flashcards **não ganha aba nova de início**: entra como (a) cartão "Revisões pendentes: N" na home/Praticar quando `due_now > 0`, (b) botão "Memorizar" no cabeçalho do tópico quando existem cartas publicadas, (c) etapa de trilha. Assim, quem só quer questões não vê nada novo.
- Tela da sessão: carta com revelação por toque (animação de virada curta, respeita "reduzir movimento"), 4 botões com o intervalo previsto ("10 min", "1 d", "4 d", "9 d"), barra de progresso da sessão, estados vazio ("nada vencido hoje"), carregando (loader médio, nunca overlay bloqueante), falha e indisponibilidade (esconde em silêncio como as abas).
- Acessibilidade: ordem de foco frente→verso, rótulos semânticos dos botões, alvo ≥ 48 dp, contraste dos temas claro/escuro, LaTeX renderizado com a mesma pilha das fichas.

## 10. Segurança e privacidade
RLS ligada; usuário só vê/gera o próprio estado; RPC `security definer` com `search_path` fixo e `auth.uid()`; `anon` sem acesso; `content_access_ok()` no início; limites de lote (200 itens) e de tamanho (texto da carta ≤ 2.000 caracteres, validado no contrato). Nada de dado pessoal no conteúdo. Eventos não são enviados a terceiros.

## 11. Performance
Budget por tela: Overview = 1 chamada (≈ 1–3 KB por 20 matérias); Sessão = 1 chamada (≈ 20 cartas ≈ 10–20 KB); Envio = 1 chamada por lote. Índices acima; nenhuma varredura por usuário×cartão (não há pré-criação). Prefetch: só a próxima sessão do nó aberto, controlado, e nunca em dados móveis fracos (reaproveitar o `ConnectionMonitor`). Sem serviços pagos.

## 12. Pendência técnica conhecida: etapas multi-tópico
Hoje (`lib/features/learning/presentation/learning_navigation.dart`, `openPractice`) uma etapa com vários nós abre **um nó sorteado** por vez (`Random().nextInt`), o que é imprevisível, ignora o progresso e pode repetir um nó já concluído.
Solução recomendada (pequena, sem mexer no fluxo de questões): nova RPC `next_practice_node(p_step_id uuid)` que devolve o `catalog_node_id` do nó da etapa com **mais questões servíveis ainda não respondidas** (desempate por `pk` da etapa) usando `catalog_node_question_stats` × `user_question_progress`, e `null` quando tudo foi respondido (o app então oferece "refazer erros"). Offline cai para o primeiro nó da lista em cache. Evolução (se for preciso misturar nós na mesma sessão): paginar `get_catalog_questions_page` com `p_node_ids uuid[]` e cursor `(order, id)`; mais invasivo, só após a RPC simples.
**Não implementado**: exige adicionar uma função na migration de teoria (ainda não aplicada, então pode entrar nela) e testes SQL/RLS; aguardando aprovação.

## 13. Fases propostas (cada uma entregável e testável isoladamente)
1. **F1 contrato + banco**: tabelas e RPCs acima em migration própria (`2027…_flashcards.sql`) com rollback e testes SQL (RLS, idempotência de lote, ordem cronológica, paridade SM-2).
2. **F2 cliente**: repositório, cubit, fila offline, paridade Dart×SQL, UI da sessão e selo de pendentes (atrás de flag de disponibilidade, escondida sem conteúdo).
3. **F3 trilhas**: `kind` flashcards/error_review nos contratos e na UI de etapa.
4. **F4 conteúdo**: importador de cartas (reaproveita o contrato `schema_flashcard.json`), traduções, lotes do pacote.
Fixtures: só sintéticas e mínimas, em teste/dev; nenhuma carta real é criada por esta frente.

## 14. Decisões que dependem do dono
1. Aprovar SM-2 modificado como algoritmo da v1 (FSRS por replay depois).
2. Confirmar **sem XP/streak** para flashcards na v1.
3. Limite diário padrão de cartas novas (proposto 10) e de sessão (20).
4. Autorizar a migration de `next_practice_node` dentro da migration de teoria ainda não aplicada.
