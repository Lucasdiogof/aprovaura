import 'package:aura/core/error/result.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';

abstract interface class FlashcardRepository {
  String? get userId;
  Stream<String?> get accountChanges;
  Future<Result<List<Flashcard>>> session(FlashcardScope scope);
  Future<Result<List<FlashcardNodeOverview>>> overview({String? category});
  Future<Result<FlashcardReviewReceipt>> submit(List<FlashcardReviewEvent> events);
  Future<Result<Map<String, dynamic>>> dueSummary({String? category});
  Future<Result<List<Map<String, dynamic>>>> history({
    DateTime? before,
    String? beforeId,
    int limit = 50,
  });
}
