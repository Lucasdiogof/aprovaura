import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';

class Flashcard {
  const Flashcard({
    required this.id,
    required this.nodeId,
    required this.subject,
    required this.front,
    required this.back,
    required this.schedule,
    required this.requestedLocaleServed,
    this.hint,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
    id: json['id'] as String,
    nodeId: json['catalog_node_id'] as String,
    subject: json['subject'] as String,
    front: json['front_md'] as String,
    back: json['back_md'] as String,
    hint: json['hint_md'] as String?,
    requestedLocaleServed: json['requested_locale_served'] == true,
    schedule: FlashcardSchedule(
      phase: FlashcardPhase.values.byName(json['state'] as String? ?? 'learning'),
      intervalDays: (json['interval_days'] as num).toInt(),
      easeHundredths: ((json['ease'] as num) * 100).round(),
      reps: (json['reps'] as num).toInt(),
      lapses: (json['lapses'] as num).toInt(),
      dueAt: json['due_at'] == null
          ? null
          : DateTime.parse(json['due_at'] as String).toUtc(),
    ),
  );

  final String id, nodeId, subject, front, back;
  final String? hint;
  final FlashcardSchedule schedule;
  final bool requestedLocaleServed;
}

class FlashcardScope {
  const FlashcardScope({
    this.nodeId,
    this.subject,
    this.category,
    this.limit = 20,
    this.newLimit = 10,
  });

  final String? nodeId, subject, category;
  final int limit, newLimit;
}

class FlashcardNodeOverview {
  const FlashcardNodeOverview({
    required this.subject,
    required this.nodeId,
    required this.total,
    required this.due,
    required this.newAvailable,
    required this.learned,
  });

  factory FlashcardNodeOverview.fromJson(Map<String, dynamic> json) =>
      FlashcardNodeOverview(
        subject: json['subject'] as String,
        nodeId: json['catalog_node_id'] as String,
        total: (json['total'] as num).toInt(),
        due: (json['due'] as num).toInt(),
        newAvailable: (json['new_available'] as num).toInt(),
        learned: (json['learned'] as num).toInt(),
      );

  final String subject, nodeId;
  final int total, due, newAvailable, learned;
}

class FlashcardReviewEvent {
  const FlashcardReviewEvent({
    required this.id,
    required this.cardId,
    required this.grade,
    required this.reviewedAt,
  });

  final String id, cardId;
  final FlashcardGrade grade;
  final DateTime reviewedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'flashcard_id': cardId,
    'grade': grade.index + 1,
    'reviewed_at': reviewedAt.toUtc().toIso8601String(),
  };
}

class FlashcardReviewReceipt {
  const FlashcardReviewReceipt({
    required this.accepted,
    required this.duplicates,
    required this.rejected,
  });

  factory FlashcardReviewReceipt.fromJson(Map<String, dynamic> json) =>
      FlashcardReviewReceipt(
        accepted: Set<String>.from(json['accepted'] as List),
        duplicates: Set<String>.from(json['duplicates'] as List),
        rejected: {
          for (final row in json['rejected'] as List)
            if (row['id'] != null) row['id'] as String: row['reason'] as String,
        },
      );

  final Set<String> accepted, duplicates;
  final Map<String, String> rejected;

  bool acknowledged(String id) => accepted.contains(id) || duplicates.contains(id);
}
