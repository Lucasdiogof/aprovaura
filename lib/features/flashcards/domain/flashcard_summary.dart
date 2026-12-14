import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';

/// Uma matéria com os tópicos que têm cartões publicados. O progresso é por
/// cartão: a mesma matéria vista por duas categorias soma os mesmos cartões.
class FlashcardSubjectSummary {
  const FlashcardSubjectSummary(this.subject, this.topics);
  final String subject;
  final List<FlashcardNodeOverview> topics;

  int get total => topics.fold(0, (n, t) => n + t.total);
  int get studied => topics.fold(0, (n, t) => n + t.studied);
  int get learned => topics.fold(0, (n, t) => n + t.learned);
  int get due => topics.fold(0, (n, t) => n + t.due);
  int get newAvailable => topics.fold(0, (n, t) => n + t.newAvailable);

  static List<FlashcardSubjectSummary> group(
    Iterable<FlashcardNodeOverview> rows,
  ) {
    final by = <String, List<FlashcardNodeOverview>>{};
    for (final r in rows) {
      if (r.total > 0) by.putIfAbsent(r.subject, () => []).add(r);
    }
    return [
      for (final e in by.entries) FlashcardSubjectSummary(e.key, e.value),
    ];
  }
}

/// Por que uma sessão não tem cartões. Cada motivo pede uma mensagem e uma
/// ação diferentes.
enum FlashcardEmptyReason {
  noCards,
  allNewStudied,
  dailyLimit,
  noReviews,
  unknown,
}

/// Contagens de um escopo (soma das linhas do overview) e o que o servidor
/// entregaria agora, já respeitando o limite diário de novos.
class FlashcardAvailability {
  const FlashcardAvailability({
    required this.total,
    required this.newAvailable,
    required this.due,
    required this.dueNow,
    required this.newNow,
  });

  /// Cartões publicados, novos nunca vistos e revisões vencidas do escopo.
  final int total, newAvailable, due;

  /// Entregáveis agora (até 100 cada): revisões e novos dentro do limite diário.
  final int dueNow, newNow;

  int get recommended => (dueNow + newNow).clamp(0, 100);
  bool get isEmpty => dueNow + newNow == 0;

  /// Contagem e seleção divergem só por um motivo legítimo: a cota diária de
  /// novos. O `new_available` do overview não a considera.
  FlashcardEmptyReason get reason {
    if (!isEmpty) throw StateError('not_empty');
    if (total == 0) return FlashcardEmptyReason.noCards;
    if (newAvailable == 0) return FlashcardEmptyReason.allNewStudied;
    if (due == 0 && newNow == 0) return FlashcardEmptyReason.dailyLimit;
    return FlashcardEmptyReason.unknown;
  }

  static bool inScope(FlashcardNodeOverview r, FlashcardScope s) =>
      (s.nodeId == null || r.nodeId == s.nodeId) &&
      (s.subject == null || r.subject == s.subject);

  factory FlashcardAvailability.of(
    Iterable<FlashcardNodeOverview> rows,
    FlashcardScope scope, {
    required int dueNow,
    required int newNow,
  }) {
    final r = rows.where((r) => inScope(r, scope));
    return FlashcardAvailability(
      total: r.fold(0, (n, x) => n + x.total),
      newAvailable: r.fold(0, (n, x) => n + x.newAvailable),
      due: r.fold(0, (n, x) => n + x.due),
      dueNow: dueNow,
      newNow: newNow,
    );
  }
}

/// Resultado de uma sessão, só com o que foi feito nela. Cartão estudado é o
/// avaliado na sessão; revisado é o que já tinha sido visto antes.
class FlashcardSessionSummary {
  const FlashcardSessionSummary({
    required this.studied,
    required this.newCards,
    required this.reviewed,
    required this.learned,
    required this.grades,
    this.duration,
  });

  final int studied, newCards, reviewed, learned;
  final Map<FlashcardGrade, int> grades;

  /// Tempo ativo medido nesta execução; nulo se a sessão foi retomada depois
  /// de reiniciar o app (não dá para medir o que passou).
  final Duration? duration;

  factory FlashcardSessionSummary.from(
    List<Flashcard> cards,
    List<FlashcardReviewEvent> ratings, {
    Duration? duration,
  }) {
    final byId = {for (final c in cards) c.id: c};
    var fresh = 0, learned = 0;
    final grades = {for (final g in FlashcardGrade.values) g: 0};
    for (final e in ratings) {
      grades[e.grade] = grades[e.grade]! + 1;
      final card = byId[e.cardId];
      if (card == null) continue;
      if (card.schedule.dueAt == null) fresh++;
      final next = FlashcardSm2.review(
        cardId: card.id,
        previous: card.schedule,
        grade: e.grade,
        reviewedAt: e.reviewedAt,
      );
      if (card.schedule.phase != FlashcardPhase.review &&
          next.phase == FlashcardPhase.review) {
        learned++;
      }
    }
    return FlashcardSessionSummary(
      studied: ratings.length,
      newCards: fresh,
      reviewed: ratings.length - fresh,
      learned: learned,
      grades: grades,
      duration: duration,
    );
  }
}
