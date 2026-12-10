# Teoria e Trilhas de Aprendizagem — visão geral

Fluxo: **Aprender → Praticar → Avaliar → Revisar → Evoluir.** Teoria (fichas por tópico) e Trilhas (sequências de etapas) usam o catálogo (`catalog_nodes`) e o banco de questões existentes; não há segunda matriz curricular nem segundo banco.

## Arquitetura
- Feature isolada em `lib/features/learning/` (data / domain / presentation / l10n), Cubit + get_it; `LearningRepository` abstrato com cache offline (`OfflineCache`).
- Banco: tabelas e RPCs em `supabase/migrations/20270110000100_learning_theory_tracks.sql` (rollback em `supabase/rollbacks/`, testes em `supabase/tests/local/test_learning_theory_tracks.sql`). Contrato completo: [CONTRATOS.md](CONTRATOS.md).
- Conteúdo: Markdown restrito + LaTeX (`flutter_markdown_plus`, `flutter_math_fork`), sem HTML/WebView; links externos só https com confirmação; imagens só https.

## Navegação
- Home: seção "Continuar estudando" só quando há trilha iniciada; sem estudo iniciado, uma linha discreta leva às Trilhas. Nenhum progresso fictício.
- Matéria: três abas compactas **Questões | Teoria | Trilhas** (Questões mantém o comportamento anterior). Sem nova aba na barra inferior, sem chips.
- Tópico: ícone de livro na barra só aparece quando existe ficha publicada.
- Ficha: leitura, favorito, marcar como estudada, praticar o tópico, ficha anterior/seguinte.
- Trilha: jornada vertical com estados (não iniciada, em andamento, concluída, bloqueada); a etapa abre a ficha ou a prática.

## Regras de progresso
- Abrir uma ficha não a conclui; "estudada" é marcação consciente (progresso de leitura é só indicação).
- Prática: concluída quando o número configurado de questões do(s) tópico(s) foi respondido, calculado no servidor a partir de `user_question_progress` × `servable_questions` (sem estatística duplicada).
- Revisão/avaliação: concluída ao executar a atividade; sem percentual global de aprovação; repetição permitida.
- Progresso é por usuário autenticado e sincroniza entre dispositivos; identificadores de ficha/etapa são estáveis, então uma nova revisão editorial não apaga o progresso.

## Segurança
RLS em todas as tabelas; leitura de conteúdo só publicado e servível; progresso/favoritos só do próprio usuário (`auth.uid()`); escrita de conteúdo só por RPC de serviço/admin; nenhuma chave privilegiada no Flutter. Questões não servíveis (ocultas, aposentadas, quarentena, expiradas) nunca contam.

## Idiomas e offline
UI e conteúdo em pt-BR/en/es; ausência de tradução é exibida como aviso e a ficha cai para pt-BR (legislação permanece identificada como brasileira). Fichas e metadados de trilha consultados ficam em cache; telas mostram aviso offline.

## Publicação de conteúdo (sem release do app)
1. Rascunho → 2. Em revisão → 3. Aprovado (**somente revisão humana**) → 4. Publicado → 5. Arquivado. Conteúdo gerado/revisado por IA nunca é aprovado automaticamente (`revisada_ia` ≠ `aprovada`).
2. Pipeline local: `tool/content/learning/build_theory_seed.py` (normaliza) → revisão por área → `merge_reviews.py` (gera `out/theory_seed_final.json`) → `import_theory.py` (valida em dry-run; `--apply` só após a RPC de serviço existir e com autorização).
3. Trilhas: `tool/content/learning/trails/` (`trails_spec.py`, `build.py`, `validate.py`); trilhas só são publicadas quando todas as etapas têm teoria aprovada e questões suficientes.

## Cobertura
Ver [COBERTURA.md](COBERTURA.md) e [TRILHAS_MATRIZ.md](TRILHAS_MATRIZ.md). A conclusão técnica da feature **não** significa cobertura editorial dos 82 assuntos: ver [PENDENCIAS.md](PENDENCIAS.md).

## Futuro
Recomendações determinísticas (sem IA em tempo real), tradução em lote en/es, revisão humana por área, trilhas por concurso/vestibular, painel editorial no portal.
