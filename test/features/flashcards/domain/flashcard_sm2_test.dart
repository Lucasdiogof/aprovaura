import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime.utc(2026, 1, 1, 12);
  FlashcardSchedule run(
    FlashcardGrade grade, [
    FlashcardSchedule previous = const FlashcardSchedule(),
  ]) => FlashcardSm2.review(
    cardId: 'FC-teste-00000000-0001',
    previous: previous,
    grade: grade,
    reviewedAt: at,
  );

  test('again and hard learning steps', () {
    final again = run(FlashcardGrade.again);
    expect(again.dueAt, at.add(const Duration(minutes: 1)));
    expect(again.easeHundredths, 230);
    final hard = run(FlashcardGrade.hard);
    expect(hard.dueAt, at.add(const Duration(minutes: 10)));
    expect(hard.easeHundredths, 235);
  });
  test('good graduates after second step', () {
    final first = run(FlashcardGrade.good);
    expect(first.phase, FlashcardPhase.learning);
    expect(first.reps, 1);
    expect(first.dueAt, at.add(const Duration(minutes: 10)));
    final second = run(FlashcardGrade.good, first);
    expect(second.phase, FlashcardPhase.review);
    expect(second.intervalDays, 1);
    expect(run(FlashcardGrade.good, second).intervalDays, 6);
  });
  test('easy graduates in four days; lapse floors ease', () {
    final easy = run(FlashcardGrade.easy);
    expect(easy.intervalDays, 4);
    expect(easy.easeHundredths, 265);
    final lapse = run(
      FlashcardGrade.again,
      const FlashcardSchedule(
        phase: FlashcardPhase.review,
        intervalDays: 6,
        easeHundredths: 130,
        reps: 2,
        lapses: 3,
      ),
    );
    expect(lapse.phase, FlashcardPhase.relearning);
    expect(lapse.lapses, 4);
    expect(lapse.easeHundredths, 130);
  });
  test('fuzz deterministic and upper cap safe', () {
    const prior = FlashcardSchedule(
      phase: FlashcardPhase.review,
      intervalDays: 36500,
      reps: 9,
    );
    final a = run(FlashcardGrade.easy, prior);
    expect(a.intervalDays, 36500);
    expect(run(FlashcardGrade.easy, prior).dueAt, a.dueAt);
  });
}
