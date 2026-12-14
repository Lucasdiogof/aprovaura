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
    this.version = 1,
    this.translationRevision = 0,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
    id: json['id'] as String,
    nodeId: json['catalog_node_id'] as String,
    subject: json['subject'] as String,
    front: json['front_md'] as String,
    back: json['back_md'] as String,
    hint: json['hint_md'] as String?,
    version: json['version'] as int,
    translationRevision: json['translation_revision'] as int? ?? 0,
    requestedLocaleServed: json['requested_locale_served'] == true,
    schedule: FlashcardSchedule(
      phase: FlashcardPhase.values.byName(
        json['state'] as String? ?? 'learning',
      ),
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
  final int version, translationRevision;

  Map<String, dynamic> toJson() => {
    'id': id,
    'catalog_node_id': nodeId,
    'subject': subject,
    'front_md': front,
    'back_md': back,
    'hint_md': hint,
    'requested_locale_served': requestedLocaleServed,
    'version': version,
    'translation_revision': translationRevision,
    'state': schedule.phase.name,
    'interval_days': schedule.intervalDays,
    'ease': schedule.easeHundredths / 100,
    'reps': schedule.reps,
    'lapses': schedule.lapses,
    'due_at': schedule.dueAt?.toIso8601String(),
  };

  Map<String, dynamic> get identity => {
    'id': id,
    'version': version,
    'translation_revision': translationRevision,
  };
  final FlashcardSchedule schedule;
  final bool requestedLocaleServed;
}

/// Student-tunable study sizes, kept on the device per account. Defaults match
/// the server's (20 per session, 10 new per day); the server still caps them.
class FlashcardPrefs {
  const FlashcardPrefs({
    this.limit = 20,
    this.newLimit = 10,
    this.mode = 'mixed',
  });
  final int limit, newLimit;

  /// Último modo escolhido na preparação da sessão (`mixed` = recomendado).
  final String mode;
  static const limitRange = (min: 5, max: 100);
  static const newRange = (min: 0, max: 50);
  FlashcardPrefs copyWith({int? limit, int? newLimit, String? mode}) =>
      FlashcardPrefs(
        limit: (limit ?? this.limit).clamp(limitRange.min, limitRange.max),
        newLimit: (newLimit ?? this.newLimit).clamp(newRange.min, newRange.max),
        mode: mode ?? this.mode,
      );
  Map<String, dynamic> toJson() => {
    'limit': limit,
    'new_limit': newLimit,
    'mode': mode,
  };
  factory FlashcardPrefs.fromJson(Map<String, dynamic> j) {
    final mode = j['mode'];
    return const FlashcardPrefs().copyWith(
      limit: j['limit'] as int?,
      newLimit: j['new_limit'] as int?,
      mode: mode == 'new' || mode == 'due' ? mode as String : 'mixed',
    );
  }
}

class FlashcardScope {
  const FlashcardScope({
    this.nodeId,
    this.subject,
    this.category,
    this.limit = 20,
    this.newLimit = 10,
    this.mode = 'mixed',
  });

  final String? nodeId, subject, category;
  final int limit, newLimit;
  final String mode;

  Map<String, dynamic> toJson() => {
    'node': nodeId,
    'subject': subject,
    'category': category,
    'limit': limit,
    'new_limit': newLimit,
    'mode': mode,
  };
  factory FlashcardScope.fromJson(Map<String, dynamic> j) => FlashcardScope(
    nodeId: j['node'] as String?,
    subject: j['subject'] as String?,
    category: j['category'] as String?,
    limit: j['limit'] as int,
    newLimit: j['new_limit'] as int,
    mode: j['mode'] as String? ?? 'mixed',
  );
  bool matches(FlashcardScope other) =>
      nodeId == other.nodeId &&
      subject == other.subject &&
      category == other.category &&
      limit == other.limit &&
      newLimit == other.newLimit &&
      mode == other.mode;
}

class FlashcardNodeOverview {
  const FlashcardNodeOverview({
    required this.subject,
    required this.nodeId,
    required this.nodeTitle,
    required this.studied,
    required this.total,
    required this.due,
    required this.newAvailable,
    required this.learned,
  });

  factory FlashcardNodeOverview.fromJson(Map<String, dynamic> json) =>
      FlashcardNodeOverview(
        subject: json['subject'] as String,
        nodeId: json['catalog_node_id'] as String,
        nodeTitle: json['node_title'] as String,
        studied: (json['studied'] as num).toInt(),
        total: (json['total'] as num).toInt(),
        due: (json['due'] as num).toInt(),
        newAvailable: (json['new_available'] as num).toInt(),
        learned: (json['learned'] as num).toInt(),
      );

  final String subject, nodeId, nodeTitle;
  final int total, due, newAvailable, learned, studied;
}

class FlashcardReviewEvent {
  const FlashcardReviewEvent({
    required this.id,
    required this.cardId,
    required this.grade,
    required this.reviewedAt,
    this.contentVersion = 1,
    this.ownerId,
  });

  final String id, cardId;
  final FlashcardGrade grade;
  final DateTime reviewedAt;
  final int contentVersion;
  final String? ownerId;

  factory FlashcardReviewEvent.fromJson(Map<String, dynamic> j) =>
      FlashcardReviewEvent(
        id: j['id'] as String,
        cardId: j['flashcard_id'] as String,
        grade: FlashcardGrade.values[(j['grade'] as int) - 1],
        reviewedAt: DateTime.parse(j['reviewed_at'] as String).toUtc(),
        contentVersion: j['content_version'] as int,
        ownerId: j['owner_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'flashcard_id': cardId,
    'grade': grade.index + 1,
    'content_version': contentVersion,
    if (ownerId != null) 'owner_id': ownerId,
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

  bool acknowledged(String id) =>
      accepted.contains(id) || duplicates.contains(id);
}
