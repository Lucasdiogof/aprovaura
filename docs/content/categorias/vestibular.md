# Categoria Vestibulares (`vestibular`)

Lida pelo `aura-conteudo` e pelo `revisor-vestibulares`. Código de banco: `vestibular`.

- **Referência:** programas e listas de temas dos vestibulares (fonte `vestibulares-programas`, só estrutura). Obras de leitura obrigatória só por referência, sem trechos protegidos.
- **Estilo:** mais profundidade conceitual e cálculo que o ENEM, quando cabível; enunciado direto ou situação curta. Sem atribuir questão a instituição ou ano sem origem oficial autorizada documentada.
- **Disciplinas:** `python tool/content/agents/ctx.py <disciplina> --categoria vestibular` (erro se a disciplina não tem a categoria).
- **Alternativas:** 4 (A–D) ou 5 (A–E), conforme `docs/QUESTOES_CINCO_ALTERNATIVAS.md`; escrever com o número pedido pelo lote, na dúvida 4. Cinco só chegam a apps com `x-aura-options-max: 5`.
- **Ordem fixa:** `preserve_option_order` só quando a ordem é parte da questão.
- **Compartilhamento:** pode dividir a questão com ENEM e Concurso; nunca com ENADE.
- **Dissertativas:** o app é de múltipla escolha; dissertativa só vira questão se reescrita como objetiva.
