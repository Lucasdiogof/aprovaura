/// Pure, versioned counterpart of app_private.flashcard_sm2 (SQL).
/// Timestamps are UTC; ease is integer hundredths, no floating rounding.
enum FlashcardGrade { again, hard, good, easy }

enum FlashcardPhase { learning, review, relearning }

class FlashcardSchedule {
  const FlashcardSchedule({
    this.phase = FlashcardPhase.learning,
    this.intervalDays = 0,
    this.easeHundredths = 250,
    this.reps = 0,
    this.lapses = 0,
    this.dueAt,
  });

  final FlashcardPhase phase;
  final int intervalDays;
  final int easeHundredths;
  final int reps;
  final int lapses;
  final DateTime? dueAt;
}

class FlashcardSm2 {
  static const algorithm = 'sm2';
  static const version = 1;

  static FlashcardSchedule review({
    required String cardId,
    required FlashcardSchedule previous,
    required FlashcardGrade grade,
    required DateTime reviewedAt,
  }) {
    var phase = previous.phase;
    var days = previous.intervalDays;
    var ease = previous.easeHundredths;
    var reps = previous.reps;
    var lapses = previous.lapses;
    if (days < 0 ||
        days > 36500 ||
        ease < 130 ||
        ease > 350 ||
        reps < 0 ||
        lapses < 0) {
      throw ArgumentError('invalid_scheduler_input');
    }
    int seconds;
    if (grade == FlashcardGrade.again) {
      if (phase == FlashcardPhase.review) {
        phase = FlashcardPhase.relearning;
        lapses++;
      }
      days = 0;
      reps = 0;
      ease = (ease - 20).clamp(130, 350).toInt();
      seconds = 60;
    } else if (grade == FlashcardGrade.hard && phase != FlashcardPhase.review) {
      ease = (ease - 15).clamp(130, 350).toInt();
      days = 0;
      seconds = 600;
    } else if (grade == FlashcardGrade.good &&
        phase != FlashcardPhase.review &&
        reps == 0) {
      reps = 1;
      days = 0;
      seconds = 600;
    } else {
      if (phase != FlashcardPhase.review) {
        days = grade == FlashcardGrade.easy ? 4 : 1;
        reps = 1;
        phase = FlashcardPhase.review;
        if (grade == FlashcardGrade.easy) {
          ease = (ease + 15).clamp(130, 350).toInt();
        }
      } else {
        reps++;
        int baseDays;
        switch (grade) {
          case FlashcardGrade.hard:
            ease = (ease - 15).clamp(130, 350).toInt();
            baseDays = (days * 120 + 50) ~/ 100;
          case FlashcardGrade.good:
            baseDays = previous.reps == 1 ? 6 : (days * ease + 50) ~/ 100;
          case FlashcardGrade.easy:
            ease = (ease + 15).clamp(130, 350).toInt();
            baseDays = (days * ease * 130 + 5000) ~/ 10000;
          case FlashcardGrade.again:
            throw StateError('unreachable');
        }
        final hash = cardId.codeUnits.fold<int>(0, (h, c) => (h + c) % 11);
        final fuzz = (hash + reps % 11) % 11 - 5;
        if (baseDays >= 7) {
          baseDays = (baseDays * (100 + fuzz) + 50) ~/ 100;
        }
        days = baseDays
            .clamp(days + 1 > 36500 ? 36500 : days + 1, 36500)
            .toInt();
      }
      seconds = days * 86400;
    }
    return FlashcardSchedule(
      phase: phase,
      intervalDays: days,
      easeHundredths: ease,
      reps: reps,
      lapses: lapses,
      dueAt: reviewedAt.toUtc().add(Duration(seconds: seconds)),
    );
  }
}
