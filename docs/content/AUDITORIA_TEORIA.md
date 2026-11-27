# Auditoria das fichas teóricas (somente leitura, 2026-11-27)

Fichas: **125** em 65 matérias (lote-0001: 8, lote-0002: 45, lote-0005: 72). Ids duplicados: 0.
Dois esquemas coexistem: lote-0001/0002 (`conteudo_md`, `nivel`, `categorias`) e lote-0005 (`conteudo`). Ambos aceitos; padronizar no próximo lote com `conteudo`.

| problema | fichas |
|---|---:|
| sem_revisao_independente | 117 |
| fonte_nao_cadastrada | 81 |
| fonte_nao_texto_oficial | 58 |
| conteudo_curto | 6 |

Revisadas por revisor independente: **8** (lote-0001; pareceres: {'aprovado': 4, 'ajustar': 4}). Nenhuma ficha passou por revisão humana especializada.

Providências na fila: tarefas `T-rev*` (revisão independente das fichas sem revisão, com WebFetch para as normativas), `T-<matéria>-compl` (exemplos resolvidos, resumos e erros comuns) e `T-<matéria>-trilha` (trilhas), todas separadas da produção de questões e de menor prioridade.
