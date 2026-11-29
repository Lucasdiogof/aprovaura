# Embaralhamento das alternativas e distribuição dos gabaritos

Regra permanente da expansão (definida em 29/11/2026). Nada disso toca produção.

## 1. No acervo (implementado)
- `tool/content/pipeline/embaralhar.py`: permutação **determinística por código** (SHA-256 do id-raiz + nº de alternativas). Zero tokens; agentes nunca reordenam alternativas.
- Cobre legado (`options/correct_index`), autorais, geradas por Python, recuperadas e traduzidas (PT/EN/ES de uma mesma questão compartilham o id-raiz, logo a mesma ordem), 3 a 5 alternativas.
- Gabarito, explicação (letras citadas como "alternativa B", "letras A e C", "(D)" são remapeadas) e `ordem_original` (id estável da alternativa = índice original) acompanham a nova ordem; nada é perdido nem duplicado.
- **Dependentes de posição** ("todas/nenhuma das anteriores", "A e B", "alternativa C"…) não são embaralhadas e saem sinalizadas (`embaralhada=false`, motivo `dependente_de_posicao`); hoje há 0 casos no acervo atual pela regra refinada (conferir em `DISTRIBUICAO_GABARITOS.md`) — as que surgirem devem ser reescritas por um especialista.
- Onde é aplicado: **visão exportada** (`run.py export-sql`) e relatórios. O estado do pipeline permanece com a ordem de autoria porque resolução cega e revisões usam o índice original.
- Legado: `python tool/content/pipeline/embaralhar.py legado` grava `state/embaralhamento_legado.jsonl` (proposta; só será aplicada com autorização, junto com a integração).

## 2. Relatórios e alertas (implementado)
`python tool/content/pipeline/run.py gabaritos` → `docs/content/DISTRIBUICAO_GABARITOS.md`: acervo, legado×novas, origem, dificuldade, categoria, idioma, lote, matéria, família e tópico; colunas A–D, χ², "correta mais longa" e alertas (χ² gl=3, corrida longa, ciclo A→B→C→D, repetição imediata, correta+longa). Grupos com n<40 apenas informam; não se força 25%.
Achado: o estado bruto das famílias geradoras tinha ciclo A→B→C→D e nunca repetia letra seguida (z até 23); a visão exportada elimina o padrão. O viés "correta é a mais longa" (legado 62%, História 83%) é problema de redação e segue em `tool/content/vies.py`.

## 3. Testes de regressão (permanentes)
`python -m unittest discover -s tool/content/pipeline -p "test_embaralhar.py"` (alternativas sem perda/duplicação, gabarito e explicação preservados, PT/EN/ES iguais, distribuição sem padrão, reprodutibilidade, todas as famílias geradoras, posicionais) e `python -m unittest discover -s tool/content/agents` (nenhuma matéria sem especialista).

## 4. Embaralhamento no aplicativo (planejado para a etapa de integração; não implementado)
- A ordem exibida é **sorteada por tentativa** (semente = id da questão + id da tentativa/sessão + usuário) e **gravada junto com a tentativa**; durante a tentativa em andamento, ao reabrir, offline ou após sincronizar, a ordem salva é reutilizada. Nova tentativa → nova ordem.
- Simulados: a ordem é fixada na criação do simulado e guardada com ele; atualizar conteúdo nunca reordena simulado em andamento.
- O histórico grava a alternativa escolhida pelo **id estável** (índice original em `ordem_original`), não pela letra; acertos e estatísticas usam `correct_index` original. Feedback e explicação são montados na ordem exibida (explicações sem letras; as com letras só são exibidas depois do remapeamento).
- Fila offline: cada resposta pendente leva `question_id`, `choice_id` (estável) e `shown_order`; a sincronização é idempotente e não altera respostas anteriores.
- Questões posicionais ficam fixas na ordem do banco.
- Precisa de migration (campo da ordem exibida/escolha estável nas tentativas) e de testes de widget/integração; entra no roadmap em "Integração dos novos conteúdos ao app".
