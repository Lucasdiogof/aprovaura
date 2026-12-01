import 'package:aura/core/error/result.dart';
import 'package:aura/features/essay/domain/entities/essay_attempt.dart';
import 'package:aura/features/essay/domain/entities/essay_draft.dart';
import 'package:aura/features/essay/domain/entities/essay_theme.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';

abstract class EssayRepository {
  /// Active themes plus this user's standing on each, in one round trip
  /// (`list_essay_themes_for_user`). Ordered by the server and stable --
  /// the list never reshuffles between openings.
  Future<Result<List<EssayThemeSummary>>> listThemes();

  /// The full proposal: instruction and motivating texts.
  Future<Result<EssayTheme>> getTheme(String themeId);

  /// The user's saved draft for a theme, or null when there is none. The
  /// server is the source of truth: reopening the app, or opening it on
  /// another device, restores from here.
  Future<Result<EssayDraft?>> getDraft(String themeId);

  /// Upserts the draft and returns when the server stored it. Blank text
  /// deletes the draft instead of storing an empty row, and returns null.
  ///
  /// The user id is never sent -- `save_essay_draft` takes it from
  /// auth.uid() on the server.
  Future<Result<DateTime?>> saveDraft(String themeId, String body);

  /// Deletes the draft. Never touches submissions: a previously graded
  /// attempt survives throwing away a new draft.
  Future<Result<void>> deleteDraft(String themeId);

  /// Freezes the saved draft into a submission and deletes the draft, in
  /// one transaction on the server. The text is not sent again: it is read
  /// from the draft, so what the screen showed as saved is exactly what
  /// becomes the attempt.
  ///
  /// [clientRequestId] identifies this attempt to submit, not the essay:
  /// repeating the call with the same id returns the submission already
  /// created instead of making another one.
  Future<Result<EssayAttempt>> submitDraft({
    required String themeId,
    required String clientRequestId,
  });

  /// Every attempt at a theme, newest first.
  Future<Result<List<EssayAttempt>>> listAttempts(String themeId);

  /// One attempt in full, including the text exactly as it was sent.
  Future<Result<EssaySubmission>> getSubmission(String submissionId);

  /// Asks the server to mark an attempt (the `evaluate-essay` function).
  ///
  /// This is the call that spends one of the day's free markings -- but
  /// only for a submission that has not been charged today, and never for
  /// one already marked or already in flight. The app never talks to the
  /// provider itself and never holds its key.
  ///
  /// Returns the failure reason when the server could not go through with
  /// it; the submission and its text are untouched either way.
  Future<Result<void>> requestEvaluation(String submissionId);

  /// Reports a marking as wrong, offensive or inappropriate (one report per
  /// marking; reporting twice counts as success). [reason] is one of
  /// `incorrect`, `offensive`, `inappropriate`, `other`; [details] is
  /// optional free text, cut to 500 characters by the server.
  Future<Result<void>> reportCorrection(
    String submissionId,
    String reason, {
    String? details,
  });

  /// Status of this person's report on the marking (`open`, `reviewing`,
  /// `resolved`, `dismissed`), or null when none was sent.
  Future<Result<String?>> getCorrectionReportStatus(String submissionId);
}
