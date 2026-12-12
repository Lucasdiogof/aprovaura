# Trilhas — situação real (10/12/2026)

- **14 trilhas definidas**, **187 etapas**, **29 matérias** contempladas (`tool/content/learning/trails/out/tracks_seed.json`). Todas em rascunho (`readiness: incompleta_sem_teoria`).
- **Nenhuma trilha está pronta para publicar.** Etapas de teoria: 71, das quais só 24 apontam para fichas que já estão no seed revisado por IA (70 fichas, referências verificadas); 47 dependem de fichas ainda em revisão humana ou rascunho. 66 etapas são só de prática (o tópico não tem ficha mapeada).
- Critério de publicação: trilha só vai ao ar quando todas as suas etapas de teoria tiverem ficha publicada e cada etapa de prática tiver questões servíveis suficientes (a UI trata falta de questões, mas a trilha não deve ser publicada incompleta).

| Trilha | Etapas | Com teoria mapeada | Teoria já no seed revisado | Só prática |
|---|---:|---:|---:|---:|
| matematica-fundamentos | 16 | 1 | 1 | 11 |
| matematica-financeira | 10 | 2 | 2 | 5 |
| direito-administrativo-fundamentos | 10 | 0 | 0 | 7 |
| direito-constitucional-fundamentos | 6 | 1 | 0 | 3 |
| ti-seguranca-redes-dados | 14 | 3 | 2 | 7 |
| educacao-fundamentos-pedagogicos | 19 | 8 | 3 | 6 |
| saude-sus-fundamentos | 5 | 3 | 0 | 0 |
| administracao-publica-governanca | 11 | 8 | 0 | 0 |
| gestao-projetos-e-pessoas | 12 | 9 | 0 | 0 |
| economia-fundamentos | 10 | 7 | 1 | 0 |
| educacao-financeira-pessoal | 9 | 6 | 2 | 0 |
| filosofia-enem | 19 | 8 | 5 | 6 |
| sociologia-enem | 20 | 7 | 3 | 8 |
| concursos-administrativos-geral | 26 | 8 | 5 | 13 |
| **Total** | **187** | **71** | **24** | **66** |

A arquitetura aceita as 82 matérias: trilhas e fichas referenciam `catalog_nodes` e matérias por dado, sem lista fixa no app.
