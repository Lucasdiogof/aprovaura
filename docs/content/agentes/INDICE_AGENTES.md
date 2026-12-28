# Índice de agentes do AprovaAura (conteúdo)

Gerado por `python tool/content/agents/gen_agents.py` — **não edite à mão**: altere `tool/content/agents/especializacoes.py` ou o gerador e rode de novo. Definições versionadas em `.claude/agents/`.

Total: **11 transversais** + agentes `aura-*` e `revisor-enade` (escritos à mão). Os 82 `esp-*` foram aposentados na E6 (28/12/2026; histórico em `git log`, tag `e6-antes`).

## Como acionar

- Conteúdo de qualquer disciplina: `aura-conteudo` com **disciplina**, **categoria** (`enem|vestibular|concurso|enade`) e **tarefa** (ex.: "use o agente aura-conteudo: disciplina dir_penal, categoria concurso, tarefa revisar Penas"); no código, `Agent(subagent_type="aura-conteudo")`.
- Tarefas multi-matéria: `claude --agent coordenador-pedagogico` e peça, ex.: "adicione 200 questões de Física, foco em difíceis". O coordenador grava um plano em `tool/content/plans/`, aciona poucos agentes por vez e consolida. (Subagentes não acionam outros subagentes: fora da sessão principal o coordenador só entrega o plano.)
- Catálogo de 120 disciplinas (inclui ENADE): `tool/content/curriculum/disciplinas.json`, gerado por `python tool/content/agents/gen_disciplinas.py`; `ctx.py <código> [--categoria enem|vestibular|concurso|enade]` lê as 120. Agentes `aura-*` e `revisor-enade` (plano em `docs/AGENTES_POR_FUNCIONALIDADE.md`) e este gerador não os toca.
- Contexto vivo de qualquer matéria: `python tool/content/agents/ctx.py <slug>`. Protocolo comum: `docs/content/agentes/PROTOCOLO_ESPECIALISTA.md`.
- **Matéria nova**: (1) incluir em `tool/content/curriculum/materias_novas.txt` e `python tool/content/gen_matrix.py`; (2) adicionar a disciplina ao catálogo (`especializacoes.py` + `python tool/content/agents/gen_disciplinas.py`); (4) `python -m unittest discover -s tool/content/agents` (falha se faltar agente).
- **Regra permanente**: toda matéria (currículo, lote, família geradora, app, plano), existente ou futura, tem de estar no catálogo `disciplinas.json` (atendida pelo `aura-conteudo`). `python tool/content/agents/auditoria_agentes.py --md` gera `MAPA_MATERIA_ESPECIALISTA.md` e falha se houver lacuna; faz parte de `python -m unittest discover -s tool/content/agents`. Agentes mantêm contexto reduzido (ctx.py carrega os dados vivos).
- Independência: especialista produz; **outro** agente resolve em modo cego (`valida-gabaritos`), revisa (`revisor-pedagogico`, `revisor-<categoria>`, auditores); o pipeline decide o estado. Validação por IA não é revisão humana.

## Transversais

| Agente | Responsabilidade |
|---|---|
| `coordenador-pedagogico` | Coordenador pedagógico do acervo do AprovaAura. Use para pedidos que envolvem várias matérias, lotes ou validações (ex.: 'adicione 500 questões de Matemática', 'revise todo Direito Constitucional', 'ache matérias com baixa cobertura em Concursos'). Planeja o lote, escolhe o agente de conteúdo e os validadores, consolida resultados. |
| `revisor-enem` | Revisor específico de ENEM: confere adequação à Matriz de Referência do INEP (competências e habilidades), estilo de situação-problema, interdisciplinaridade e contextualização das questões classificadas como `enem`. |
| `revisor-vestibulares` | Revisor específico de Vestibulares: confere aprofundamento, programas de vestibulares próprios, questões dissertativas/objetivas conforme o app e adequação por nível; classifica a categoria `vestibular`. |
| `revisor-concursos` | Revisor específico de Concursos: confere aderência a conteúdos programáticos de bancas, rigor técnico/normativo, vigência e estilo de múltipla escolha (4 alternativas por padrão; o banco aceita 5); classifica a categoria `concurso`. |
| `revisor-enade` | Revisor específico de ENADE: confere aderência às Diretrizes Curriculares e matrizes do curso, estudo de caso/situação profissional, 4 ou 5 alternativas, ordem fixa e isolamento da categoria `enade` (nunca compartilhada com ENEM, Vestibular ou Concurso). |
| `valida-gabaritos` | Validador independente de gabaritos: resolve as questões SEM ver o gabarito (arquivo *_cego.jsonl), usa python/sympy/sqlite/ipaddress para cálculo e registra divergências e ambiguidades. Nunca o autor do lote. |
| `revisor-pedagogico` | Revisor pedagógico: avalia clareza, nível, qualidade dos distratores e das explicações (devem ensinar e justificar as alternativas erradas pelo conteúdo, não pela posição), coerência da dificuldade e ausência de viés (correta mais longa). |
| `auditor-duplicidades` | Auditor de duplicidades: detecta questões iguais ou quase iguais (hash, normalização, n-gramas/MinHash locais) dentro do lote, entre lotes e contra o acervo; nunca apaga questão com histórico. |
| `auditor-fontes-licencas` | Auditor de fontes e licenciamento: confere se cada referência existe, está registrada em sources.json com licença/uso adequados, e se nenhuma questão copia ou parafraseia provas, bancos comerciais ou textos protegidos. |
| `auditor-legislacao` | Auditor de legislação: confere artigos, incisos, vigência, revogações, alterações recentes e jurisprudência citada nas questões e teorias jurídicas/normativas; mantém datas de revisão. Não substitui revisão humana especializada. |
| `gestor-acervo` | Gestor e consolidador do acervo: acompanha lotes, estados, cobertura, metas, pendências e relatórios; mantém docs/content/COBERTURA.md, o registro de pendências e o roadmap fiéis ao progresso real. |
