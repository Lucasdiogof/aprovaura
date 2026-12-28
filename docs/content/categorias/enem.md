# Categoria ENEM (`enem`)

Lida pelo `aura-conteudo` e pelo `revisor-enem` quando a categoria pedida é ENEM. Código de banco: `content_categories.code = 'enem'`.

- **Referência:** Matriz de Referência do INEP (fonte `inep-matriz-enem` em `tool/content/curriculum/sources.json`): competências e habilidades por área. Só a estrutura; nada de copiar questões do exame.
- **Estilo:** situação-problema com texto-base autoral ou de domínio público, que exige interpretar ou aplicar, não só lembrar. Contexto realista, linguagem acessível, interdisciplinaridade quando couber.
- **Disciplinas:** escolares (Português, Matemática, ciências, humanas, línguas, Artes, Educação Física, Atualidades) e as que o catálogo liga a ENEM. Consulte `python tool/content/agents/ctx.py <disciplina> --categoria enem`; disciplina sem a categoria devolve erro.
- **Alternativas:** o banco aceita 4 (A–D) ou 5 (A–E) (`docs/QUESTOES_CINCO_ALTERNATIVAS.md`). O exame real usa 5; o `tool/content/pipeline/SCHEMA.md` ainda descreve 4. Regra: escrever com o número do pedido do lote; na dúvida, 4. Cinco só entram para apps que enviam `x-aura-options-max: 5`.
- **Ordem fixa:** só marque `preserve_option_order` quando a ordem faz parte da questão (ex.: "I e II apenas"). Caso contrário o app embaralha.
- **Sem imagem:** o app não usa figura; questão que depende de imagem é descartada.
- **Isolamento:** questão de ENEM pode ser compartilhada com Vestibular ou Concurso; nunca com ENADE.
- **Redação:** matriz de 5 competências só na modalidade ENEM; nesta fase a IA de correção está desligada.
