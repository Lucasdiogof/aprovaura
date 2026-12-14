import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

FlashcardNodeOverview n(String id, String subject, int total, int studied) =>
    FlashcardNodeOverview(
      subject: subject,
      nodeId: id,
      nodeTitle: id,
      studied: studied,
      total: total,
      due: 0,
      newAvailable: total - studied,
      learned: 0,
    );

void main() {
  test('só categorias com cartões, na ordem do Praticar', () {
    final s = FlashcardHubState(
      byCategory: {
        ContentCategory.concurso: [n('a', 'adm_geral', 60, 10)],
        ContentCategory.enem: [n('b', 'fisica', 4, 0)],
        ContentCategory.vestibular: [n('c', 'fisica', 0, 0)],
      },
    );
    expect(s.categories, [ContentCategory.enem, ContentCategory.concurso]);
  });

  test('matéria em duas categorias mostra o mesmo progresso (por cartão)', () {
    final shared = n('t', 'economia', 5, 2);
    final s = FlashcardHubState(
      byCategory: {
        ContentCategory.enem: [shared],
        ContentCategory.concurso: [shared],
      },
    );
    expect(s.subjectsOf(ContentCategory.enem).single.studied, 2);
    expect(s.subjectsOf(ContentCategory.concurso).single.studied, 2);
    expect(s.topicTitle('t'), 't');
  });
}
