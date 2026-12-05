# Tela Praticar: filtros por área, cards e contador

## Filtros por área
- Uma linha rolável de chips abaixo de ENEM / Vestibulares / Concursos. Primeiro chip sempre "Todas"; "Outras" só aparece se houver disciplina sem área; áreas sem disciplina disponível não aparecem.
- Definição: `lib/features/content_category/domain/subject_area.dart` (áreas por modalidade, nomes em PT/EN/ES). Uma disciplina pode estar em áreas diferentes conforme a modalidade (Economia: Humanas no ENEM, Sociais aplicadas nos Vestibulares, Contabilidade e finanças nos Concursos). É só organização visual: nada muda no banco.
- Cobertura conferida em produção (somente leitura): as 82 disciplinas de `catalog_nodes` têm área em pelo menos uma modalidade e nenhuma disciplina presente em ENEM (23), Vestibulares (21) ou Concursos (81) fica sem área.
- Persistência: `ContentCategoryCubit.savedArea/saveArea`, por usuário e por modalidade (`practice_area.<usuário>.<modalidade>`). Filtro salvo que não existe mais volta para "Todas"; o chip salvo é rolado para a vista ao entrar.
- Textos "Todas", "Outras" e contador: `PracticeStrings`.

## Cards e contador
- A grade é uma lista de linhas (`IntrinsicHeight`): cada linha tem a altura do maior card, sem altura fixa. Fonte grande (>1,15) vira coluna única.
- Contador no pé do card ("1 questão", "1.735 questões"; EN "1,735 questions"; ES "preguntas"), na cor da disciplina. Redação não exibe contador.
- Origem: RPC `content_category_subjects(p_category)` (já existente), que devolve `question_count` por disciplina contando só questões servíveis da modalidade, em uma única chamada por modalidade, sem N+1 e sem alteração de backend. Atualiza a cada carga do catálogo (troca de modalidade ou reentrada na tela).
- Ordenação: inalterada (`SubjectCatalogRepositoryImpl.prioritize`); o filtro só restringe a lista já ordenada.
