# Categoria Concursos (`concurso`)

Lida pelo `aura-conteudo` e pelo `revisor-concursos`. Código de banco: `concurso`. É a maior categoria do acervo (48.155 servíveis em 27/12/2026) e está em todas as 120 disciplinas.

- **Referência:** conteúdos programáticos de bancas (fonte `bancas-programas`, só estrutura). Nunca atribuir banca, órgão ou ano sem origem oficial autorizada documentada; nunca copiar prova ou plataforma comercial.
- **Rigor normativo:** disciplina com módulo `normativo` (Direito, legislação) exige dispositivo lido em fonte oficial, artigo e inciso exatos, vigência na `data_referencia`, e passa pelo `auditor-legislacao`. Aprovação final humana; validação por IA nunca é apresentada como revisão humana.
- **Estilo:** múltipla escolha com distratores de erros típicos; sem pegadinha de redação; sem "todas/nenhuma das anteriores".
- **Alternativas:** 4 (A–D) é o padrão de concurso; o banco aceita 5 (`docs/QUESTOES_CINCO_ALTERNATIVAS.md`). Certo/errado, 2, 3 e 6+ são rejeitados pelo banco.
- **Ordem fixa:** `preserve_option_order` só quando a ordem é parte da questão.
- **Consulta:** `python tool/content/agents/ctx.py <disciplina> --categoria concurso`.
