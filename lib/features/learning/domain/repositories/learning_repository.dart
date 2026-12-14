import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';

/// Contrato único de dados de Teoria e Trilhas (ver docs/learning/CONTRATOS.md).
/// A implementação cuida de idioma, categoria ativa, cache e erros de rede.
abstract class LearningRepository {
  Future<Result<List<TheorySheetSummary>>> listSheets({
    String? catalogNodeId,
    String? subject,
    TheoryKind? kind,
  });

  Future<Result<TheorySheet>> getSheet(String slug);

  /// Última lista/ficha salva para uso offline, ou null.
  Future<List<TheorySheetSummary>?> cachedSheets({
    String? catalogNodeId,
    String? subject,
  }) async => null;

  Future<TheorySheet?> cachedSheet(String slug) async => null;

  /// Registra que a ficha foi aberta (e até onde foi lida) para "continuar".
  /// Não marca como lida. Falha silenciosa é aceitável.
  Future<Result<void>> touchSheet(String sheetId, {double? progress});

  Future<Result<void>> markSheetRead(String sheetId);
  Future<Result<void>> setSheetFavorite(String sheetId, {required bool value});

  Future<Result<List<LearningTrackSummary>>> listTracks({
    String? subject,
    bool allCategories = false,
  });
  Future<Result<LearningTrackDetail>> getTrack(String slug);
  Future<Result<void>> startTrack(String trackId);

  /// Marca a conclusão de uma etapa. [event]: 'theory_done' | 'practice_done'.
  /// O servidor valida (a prática é conferida contra as respostas reais).
  Future<Result<TrackStep>> recordStepProgress(
    String stepId, {
    required String event,
  });

  /// Próximo tópico de prática de uma etapa com vários tópicos [nodeIds] (o de
  /// menor proporção respondida; ver `next_practice_node`). Sem servidor
  /// (offline, versão antiga) faz rodízio local por etapa e conta, para o aluno
  /// não ficar preso no primeiro. `Success(null)` = tudo respondido.
  Future<Result<String?>> nextPracticeNode(String stepId, List<String> nodeIds);

  Future<Result<ContinueLearning?>> continueLearning();

  /// Matérias com Teoria/Trilhas publicadas no objetivo atual. Sem rede usa
  /// a última cópia da conta; sem cópia, falha (a UI esconde as seções).
  Future<Result<LearningAvailability>> availability();

  /// Escopo da disponibilidade (conta + objetivo): muda ao trocar de conta,
  /// sair ou trocar de objetivo, e separa as respostas guardadas em memória.
  String? availabilityScope() => null;

  /// Última disponibilidade salva para a conta/objetivo atuais, lida sem rede
  /// e de forma síncrona (primeiro frame); null quando não há cópia.
  LearningAvailability? cachedAvailability() => null;
}
