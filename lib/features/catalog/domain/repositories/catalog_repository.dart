import 'package:aura/core/error/result.dart';
import 'package:aura/features/catalog/domain/entities/catalog_node.dart';
import 'package:aura/features/progress/domain/entities/topic_progress.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';

/// Children of a node and the person's progress on each, from one request.
class CatalogOverview {
  const CatalogOverview(this.nodes, this.progress);

  final List<CatalogNode> nodes;
  final Map<String, TopicProgress> progress;
}

abstract class CatalogRepository {
  Future<Result<List<CatalogNode>>> getChildren({
    required String subject,
    String? parentId,
    QuestionDifficulty? difficulty,
  });

  /// The last list fetched successfully for the same arguments, or null when
  /// nothing was saved. Lets screens show something while (or instead of)
  /// asking the server.
  Future<List<CatalogNode>?> cachedChildren({
    required String subject,
    String? parentId,
    QuestionDifficulty? difficulty,
  }) async => null;

  /// Children and progress in one request (`catalog_children_overview`).
  /// Returns null when the server does not have it, so callers use
  /// [getChildren] plus a separate progress request instead.
  Future<Result<CatalogOverview>?> getOverview({
    required String subject,
    String? parentId,
    QuestionDifficulty? difficulty,
  }) async => null;
}
