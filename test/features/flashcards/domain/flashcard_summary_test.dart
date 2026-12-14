import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:flutter_test/flutter_test.dart';

FlashcardNodeOverview node(
  String id,
  String subject, {
  int total = 5,
  int studied = 0,
  int fresh = 5,
}) => FlashcardNodeOverview(
  subject: subject,
  nodeId: id,
  nodeTitle: id,
  studied: studied,
  total: total,
  due: 0,
  newAvailable: fresh,
  learned: 0,
);

void main() {
  group('availability (cenário 0/5)', () {
    // Administração Geral já teve 10 estudados; o tópico tem 5 novos e não há cota diária.
    final rows = [
      node('adm', 'adm_geral', total: 60, studied: 10, fresh: 50),
      node('ctrl', 'adm_geral', fresh: 5),
    ];
    final scope = const FlashcardScope(nodeId: 'ctrl', subject: 'adm_geral');

    test('sem cota diária: sem entrega com novos restantes é inesperado', () {
      final a = FlashcardAvailability.of(rows, scope, dueNow: 0, newNow: 0);
      expect(a.newAvailable, 5);
      expect(a.isEmpty, isTrue);
      expect(a.reason, FlashcardEmptyReason.unknown);
    });

    test('sem novos nem revisões: tudo estudado', () {
      final a = FlashcardAvailability.of(
        [node('ctrl', 'adm_geral', studied: 5, fresh: 0)],
        scope,
        dueNow: 0,
        newNow: 0,
      );
      expect(a.reason, FlashcardEmptyReason.allNewStudied);
    });

    test('tópico sem cartões publicados', () {
      final a = FlashcardAvailability.of([], scope, dueNow: 0, newNow: 0);
      expect(a.reason, FlashcardEmptyReason.noCards);
    });

    test('nunca oferece mais do que o servidor entrega', () {
      final a = FlashcardAvailability.of(rows, scope, dueNow: 2, newNow: 3);
      expect(a.recommended, 5);
      expect(a.isEmpty, isFalse);
    });

    test('escopo filtra só o tópico pedido', () {
      final a = FlashcardAvailability.of(rows, scope, dueNow: 0, newNow: 5);
      expect(a.total, 5);
    });
  });

  test('matéria agrupa tópicos e ignora tópicos sem cartões', () {
    final g = FlashcardSubjectSummary.group([
      node('a', 'x', studied: 2),
      node('b', 'x', total: 3, studied: 1, fresh: 2),
      node('c', 'y', total: 0, fresh: 0),
    ]);
    expect(g.length, 1);
    expect(g.single.total, 8);
    expect(g.single.studied, 3);
  });

  group('resumo da sessão', () {
    Flashcard card(String id, {DateTime? due, FlashcardPhase? phase}) =>
        Flashcard(
          id: id,
          nodeId: 'n',
          subject: 's',
          front: 'f',
          back: 'b',
          requestedLocaleServed: true,
          schedule: FlashcardSchedule(
            phase: phase ?? FlashcardPhase.learning,
            dueAt: due,
            reps: due == null ? 0 : 3,
            intervalDays: due == null ? 0 : 6,
          ),
        );
    FlashcardReviewEvent ev(String card, FlashcardGrade g) =>
        FlashcardReviewEvent(
          id: 'e$card',
          cardId: card,
          grade: g,
          reviewedAt: DateTime.utc(2026, 12, 14),
        );

    test('estudado, novo, revisado e aprendido são métricas distintas', () {
      final cards = [
        card('1'),
        card('2'),
        card('3', due: DateTime.utc(2026, 12, 1), phase: FlashcardPhase.review),
      ];
      final s = FlashcardSessionSummary.from(cards, [
        ev('1', FlashcardGrade.easy),
        ev('2', FlashcardGrade.again),
        ev('3', FlashcardGrade.good),
      ]);
      expect(s.studied, 3);
      expect(s.newCards, 2);
      expect(s.reviewed, 1);
      expect(s.learned, 1); // só o "fácil" de um cartão novo entra em revisão
      expect(s.grades[FlashcardGrade.good], 1);
      expect(s.duration, isNull);
    });
  });
}
