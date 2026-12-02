import 'package:equatable/equatable.dart';
import 'package:aura/features/essay/domain/entities/essay_evaluation.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';

/// One attempt in a theme's history: what was sent, when, and where its
/// marking stands.
///
/// [totalScore] exists only once an evaluation was really stored. An
/// attempt still waiting shows its status, never a zero.
class EssayAttempt extends Equatable {
  const EssayAttempt({
    required this.id,
    required this.status,
    required this.wordCount,
    required this.submittedAt,
    this.totalScore,
    this.evaluatedAt,
  });

  final String id;
  final EssaySubmissionStatus status;
  final int wordCount;
  final DateTime submittedAt;
  final int? totalScore;
  final DateTime? evaluatedAt;

  @override
  List<Object?> get props => [
    id,
    status,
    wordCount,
    submittedAt,
    totalScore,
    evaluatedAt,
  ];
}

/// Why a marking could not start or finish. The UI turns this into a
/// sentence -- the provider's own message never reaches the screen.
enum EssayEvaluationFailure {
  /// Two markings requested too close together (anti-abuse interval).
  tooFrequent,

  /// Gemini refused for now (rate limit) or was unreachable.
  providerUnavailable,

  /// The provider answered with something unusable, twice.
  invalidOutput,

  /// No API key configured on the server yet.
  notConfigured,

  /// The server's age/authorization gate refused to send this essay to an
  /// external AI provider (essay_ai_allowed_for_user).
  notAllowed,

  /// Anything else, including a marking already in flight.
  unexpected;

  static EssayEvaluationFailure fromReason(String? reason) => switch (reason) {
    'too_frequent' => EssayEvaluationFailure.tooFrequent,
    'rate_limited' ||
    'provider_unavailable' => EssayEvaluationFailure.providerUnavailable,
    'invalid_output' => EssayEvaluationFailure.invalidOutput,
    'not_configured' => EssayEvaluationFailure.notConfigured,
    'not_allowed' => EssayEvaluationFailure.notAllowed,
    _ => EssayEvaluationFailure.unexpected,
  };
}

/// A submitted attempt, read-only by construction: the server has no update
/// or delete policy for essay_submissions, so nothing in the app can change
/// what was sent.
class EssaySubmission extends Equatable {
  const EssaySubmission({
    required this.id,
    required this.themeId,
    required this.themeTitle,
    required this.body,
    required this.wordCount,
    required this.status,
    required this.submittedAt,
    this.totalScore,
    this.evaluatedAt,
    this.evaluation,
  });

  final String id;

  /// Kept so a finished attempt can offer to write another one for the
  /// same proposal.
  final String themeId;
  final String themeTitle;
  final String body;
  final int wordCount;
  final EssaySubmissionStatus status;
  final DateTime submittedAt;
  final int? totalScore;
  final DateTime? evaluatedAt;

  /// Present only once the marking finished. While it is null there is
  /// nothing to show but the status -- no empty competency blocks.
  final EssayEvaluation? evaluation;

  @override
  List<Object?> get props => [
    id,
    themeId,
    themeTitle,
    body,
    wordCount,
    status,
    submittedAt,
    totalScore,
    evaluatedAt,
    evaluation,
  ];
}
