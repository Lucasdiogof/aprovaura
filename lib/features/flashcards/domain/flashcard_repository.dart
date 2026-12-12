import 'package:aura/core/error/result.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';

abstract interface class FlashcardRepository {
  String? get userId;
  Stream<String?> get accountChanges;
  String get locale;
  Stream<String> get localeChanges;
  Future<Result<bool>> validateSession(List<Flashcard> cards);
  Future<Result<Map<String, dynamic>>> stats({String? category});
  Future<Result<List<Flashcard>>> session(FlashcardScope scope);
  Future<Result<List<FlashcardNodeOverview>>> overview({String? category});
  Future<Result<FlashcardReviewReceipt>> submit(
    List<FlashcardReviewEvent> events,
  );

  /// Trail step criteria (flashcards / error_review), computed server-side.
  Future<Result<Map<String, dynamic>>> studyStepStatus(String stepId);

  /// Next topic of a flashcards trail step, null when nothing to study now.
  Future<Result<String?>> nextStepNode(String stepId);
  Future<Result<Map<String, dynamic>>> dueSummary({String? category});

  /// Só contagens de UM tópico (`published`, `due`); nunca baixa cartões.
  Future<Result<Map<String, dynamic>>> nodeAvailability(String nodeId);
  Future<Result<List<Map<String, dynamic>>>> history({
    DateTime? before,
    String? beforeId,
    int limit = 50,
  });
}
