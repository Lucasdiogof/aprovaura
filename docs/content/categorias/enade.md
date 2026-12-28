# Categoria ENADE (`enade`)

Lida pelo `aura-conteudo` e pelo `revisor-enade`. Código de banco: `enade` (check em `supabase/migrations/20270120000100_f14_enade_preserve_option_order.sql`). Existe em 104 das 120 disciplinas (`tool/content/curriculum/disciplinas.json`, dados de 28/12/2026); 2.763 questões servíveis em 27/12/2026.

- **Isolamento (regra dura):** ENADE nunca aparece em ENEM, Vestibulares ou Concursos, e questão ENADE não é compartilhada com outra categoria. Chamada sem categoria exclui ENADE (`question_in_category`). Ao classificar, nunca marque `enade` junto de outra categoria.
- **Referência:** exame de estudantes de graduação: Diretrizes Curriculares Nacionais e matrizes por curso, componentes de formação geral e específica. Só a estrutura; sem copiar itens de provas. Existem lotes oficiais de triagem em `tool/content/batches/oficial-c138d-enade2023/` e `oficial-c138e-enade2019/`.
- **Estilo:** estudo de caso ou situação profissional, com texto-base autoral; avalia análise e decisão, não memorização. Questão de saúde: sem conduta clínica individual; dados e protocolos com fonte oficial e data.
- **Alternativas:** 4 (A–D) ou 5 (A–E); o ENADE real costuma usar 5. Cinco só chegam a apps com `x-aura-options-max: 5`. Afirmações do tipo "I, II e III" exigem `preserve_option_order`, pois o app embaralha por padrão.
- **Consulta:** `python tool/content/agents/ctx.py <disciplina> --categoria enade`. A cobertura é muito desigual (de 1 a 248 vínculos por disciplina no snapshot `tool/content/curriculum/categorias_snapshot.json`): registrar lacunas em vez de forçar quantidade.
