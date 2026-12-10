import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/essay/domain/entities/essay_attempt.dart';
import 'package:aura/features/essay/domain/essay_failure.dart';
import 'package:aura/features/essay/domain/entities/essay_draft.dart';
import 'package:aura/features/essay/domain/entities/essay_evaluation.dart';
import 'package:aura/features/essay/domain/entities/essay_theme.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';

/// Makes any typed or pasted text storable in Postgres text / JSON: drops NUL
/// and other control characters (keeping line breaks and tabs) and unpaired
/// UTF-16 surrogates. Visible characters are never touched.
String sanitizeEssayText(String input) {
  final out = StringBuffer();
  final units = input.codeUnits;
  for (var i = 0; i < units.length; i++) {
    final u = units[i];
    if (u == 0x09 || u == 0x0A || u == 0x0D) {
      out.writeCharCode(u);
    } else if (u < 0x20 || (u >= 0x7F && u <= 0x9F)) {
      continue;
    } else if (u >= 0xD800 && u <= 0xDBFF) {
      if (i + 1 < units.length &&
          units[i + 1] >= 0xDC00 &&
          units[i + 1] <= 0xDFFF) {
        out.writeCharCode(u);
        out.writeCharCode(units[++i]);
      }
    } else if (u >= 0xDC00 && u <= 0xDFFF) {
      continue;
    } else {
      out.writeCharCode(u);
    }
  }
  return out.toString();
}

class EssayRepositoryImpl implements EssayRepository {
  EssayRepositoryImpl(this._client, this._localeCubit);

  final SupabaseClient _client;
  final LocaleCubit _localeCubit;

  @override
  Future<Result<List<EssayThemeSummary>>> listThemes() async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'list_essay_themes_for_user',
        params: {'p_locale': _localeCubit.state.databaseLocale},
      );
      return Success(
        rows
            .cast<Map<String, dynamic>>()
            .map(_summaryFromJson)
            .toList(growable: false),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<EssayTheme>> getTheme(String themeId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'get_essay_theme',
        params: {
          'p_theme_id': themeId,
          'p_locale': _localeCubit.state.databaseLocale,
        },
      );
      final list = rows.cast<Map<String, dynamic>>();
      if (list.isEmpty) return Error(ServerFailure());
      return Success(_themeFromJson(list.first));
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<EssayDraft?>> getDraft(String themeId) async {
    try {
      // No user id in the filter: the RLS policy on essay_drafts already
      // narrows this to the caller's own row.
      final row = await _client
          .from('essay_drafts')
          .select('body, updated_at')
          .eq('theme_id', themeId)
          .maybeSingle();
      if (row == null) return const Success(null);
      return Success(
        EssayDraft(
          body: row['body'] as String? ?? '',
          updatedAt: DateTime.parse(row['updated_at'] as String),
        ),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<DateTime?>> saveDraft(String themeId, String body) async {
    Future<Result<DateTime?>> call() async {
      final updatedAt = await _client.rpc<String?>(
        'save_essay_draft',
        // Anything can be typed or pasted; Postgres text cannot hold NUL etc.
        params: {
          'p_theme_id': themeId,
          'p_body': body.replaceAll('\u0000', ''),
        },
      );
      return Success(updatedAt == null ? null : DateTime.parse(updatedAt));
    }

    try {
      try {
        return await call();
      } on PostgrestException catch (e) {
        // Expired token: the rpc runs as anon and the function refuses it.
        // Renew the session once and try again before giving up.
        final expired =
            e.code == 'PGRST301' ||
            e.message.contains('JWT') ||
            e.message.contains('not authenticated');
        if (!expired) rethrow;
        await _client.auth.refreshSession();
        return await call();
      }
    } on PostgrestException catch (e) {
      debugPrint(
        '[essay-save] Postgrest code=${e.code} msg=${e.message} details=${e.details}',
      );
      return Error(ServerFailure());
    } catch (e, st) {
      debugPrint('[essay-save] ${e.runtimeType}: $e $st');
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> deleteDraft(String themeId) async {
    try {
      await _client.rpc<void>(
        'delete_essay_draft',
        params: {'p_theme_id': themeId},
      );
      return const Success(null);
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<EssayAttempt>> submitDraft({
    required String themeId,
    required String clientRequestId,
  }) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'submit_essay_draft',
        params: {'p_theme_id': themeId, 'p_client_request_id': clientRequestId},
      );
      final row = rows.cast<Map<String, dynamic>>().first;
      return Success(
        EssayAttempt(
          id: row['id'] as String,
          status:
              EssaySubmissionStatus.fromDb(row['status'] as String?) ??
              EssaySubmissionStatus.submitted,
          wordCount: 0,
          submittedAt: DateTime.parse(row['submitted_at'] as String),
        ),
      );
    } on PostgrestException catch (e) {
      // "Texto curto demais" is a refusal the person can act on, so it
      // travels as itself instead of collapsing into a server error.
      return Error(EssaySubmitFailure.fromCode(e.code));
    } catch (_) {
      return const Error(EssaySubmitFailure(EssaySubmitFailureKind.unexpected));
    }
  }

  @override
  Future<Result<List<EssayAttempt>>> listAttempts(String themeId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'list_essay_attempts',
        params: {'p_theme_id': themeId},
      );
      return Success(
        rows
            .cast<Map<String, dynamic>>()
            .map(_attemptFromJson)
            .toList(growable: false),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<EssaySubmission>> getSubmission(String submissionId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'get_essay_submission',
        params: {
          'p_submission_id': submissionId,
          'p_locale': _localeCubit.state.databaseLocale,
        },
      );
      final list = rows.cast<Map<String, dynamic>>();
      if (list.isEmpty) return Error(ServerFailure());
      final row = list.first;
      return Success(
        EssaySubmission(
          id: row['id'] as String,
          themeId: row['theme_id'] as String? ?? '',
          themeTitle: row['theme_title'] as String? ?? '',
          body: row['body'] as String? ?? '',
          wordCount: row['word_count'] as int? ?? 0,
          status:
              EssaySubmissionStatus.fromDb(row['status'] as String?) ??
              EssaySubmissionStatus.submitted,
          submittedAt: DateTime.parse(row['submitted_at'] as String),
          totalScore: row['total_score'] as int?,
          evaluatedAt: _dateOrNull(row['evaluated_at']),
          evaluation: _evaluationFromJson(row),
        ),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> requestEvaluation(String submissionId) async {
    try {
      final response = await _client.functions.invoke(
        'evaluate-essay',
        // The feedback comes back in the app's language, whatever language
        // the essay itself was written in.
        body: {
          'submission_id': submissionId,
          'locale': _localeCubit.state.databaseLocale,
        },
      );
      if (response.status == 200) return const Success(null);
      return Error(
        EssayEvaluationFailureWrapper(
          EssayEvaluationFailure.fromReason(_reasonOf(response.data)),
        ),
      );
    } on FunctionException catch (e) {
      return Error(
        EssayEvaluationFailureWrapper(
          EssayEvaluationFailure.fromReason(_reasonOf(e.details)),
        ),
      );
    } catch (_) {
      return const Error(
        EssayEvaluationFailureWrapper(
          EssayEvaluationFailure.providerUnavailable,
        ),
      );
    }
  }

  @override
  Future<Result<void>> reportCorrection(
    String submissionId,
    String reason, {
    String? details,
  }) async {
    try {
      await _client.rpc<void>(
        'report_essay_correction',
        params: {
          'p_submission_id': submissionId,
          'p_reason': reason,
          'p_details': details,
        },
      );
      return const Success(null);
    } on PostgrestException catch (e) {
      // P0041: already reported -- the person's goal is met.
      if (e.code == 'P0041') return const Success(null);
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<String?>> getCorrectionReportStatus(String submissionId) async {
    try {
      final status = await _client.rpc<String?>(
        'get_essay_correction_report_status',
        params: {'p_submission_id': submissionId},
      );
      return Success(status);
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  String? _reasonOf(Object? data) =>
      data is Map && data['reason'] is String ? data['reason'] as String : null;

  /// Null until the marking finished: get_essay_submission left-joins the
  /// evaluation, so every column of it comes back null while the attempt
  /// is still waiting.
  EssayEvaluation? _evaluationFromJson(Map<String, dynamic> row) {
    final total = row['total_score'] as int?;
    if (total == null) return null;
    return EssayEvaluation(
      totalScore: total,
      competencies: _competencies(row),
      generalFeedback: row['general_feedback'] as String? ?? '',
      strengths: _strings(row['strengths']),
      priorityImprovements: _strings(row['priority_improvements']),
      possibleThemeDeviation: row['possible_theme_deviation'] as bool? ?? false,
      insufficientText: row['insufficient_text'] as bool? ?? false,
    );
  }

  List<EssayCompetency> _competencies(Map<String, dynamic> row) {
    final raw = row['competencies'];
    if (raw is List && raw.isNotEmpty) {
      final parsed = raw
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => EssayCompetency(
              key: e['competency'] as String? ?? '',
              title: e['title'] as String? ?? '',
              score: (e['score'] as num?)?.toInt() ?? 0,
              summary: e['summary'] as String? ?? '',
              strengths: _strings(e['strengths']),
              improvements: _strings(e['improvements']),
              evidence: _strings(e['evidence']),
            ),
          )
          .where((e) => e.key.isNotEmpty)
          .toList(growable: false);
      if (parsed.isNotEmpty) return parsed;
    }
    // Falls back to the five score columns, which are never null on a
    // finished marking: better a scoreboard with no commentary than an
    // empty screen.
    return [
      for (var i = 1; i <= 5; i++)
        EssayCompetency(
          key: 'c$i',
          title: '',
          score: row['c${i}_score'] as int? ?? 0,
        ),
    ];
  }

  List<String> _strings(Object? value) => value is List
      ? value.whereType<String>().toList(growable: false)
      : const [];

  EssayAttempt _attemptFromJson(Map<String, dynamic> json) => EssayAttempt(
    id: json['id'] as String,
    status:
        EssaySubmissionStatus.fromDb(json['status'] as String?) ??
        EssaySubmissionStatus.submitted,
    wordCount: json['word_count'] as int? ?? 0,
    submittedAt: DateTime.parse(json['submitted_at'] as String),
    totalScore: json['total_score'] as int?,
    evaluatedAt: _dateOrNull(json['evaluated_at']),
  );

  DateTime? _dateOrNull(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  EssayThemeOrigin _originFromJson(Map<String, dynamic> json) {
    final examName = json['exam_name'] as String?;
    final examYear = json['exam_year'] as int?;
    // Defensive on purpose: the database constraint already guarantees an
    // official theme has both, but a half-filled row must degrade to
    // "practice" rather than render "null · null" as if it were an exam.
    if (json['source_type'] != 'official' ||
        examName == null ||
        examYear == null) {
      return const EssayThemeOrigin.practice();
    }
    return EssayThemeOrigin.official(
      examName: examName,
      examYear: examYear,
      sourceUrl: json['source_url'] as String?,
    );
  }

  EssayThemeSummary _summaryFromJson(Map<String, dynamic> json) =>
      EssayThemeSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        origin: _originFromJson(json),
        hasDraft: json['has_draft'] as bool? ?? false,
        attemptCount: json['attempt_count'] as int? ?? 0,
        lastStatus: EssaySubmissionStatus.fromDb(
          json['last_status'] as String?,
        ),
        lastScore: json['last_score'] as int?,
      );

  EssayTheme _themeFromJson(Map<String, dynamic> json) => EssayTheme(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    prompt: json['prompt'] as String,
    origin: _originFromJson(json),
    supportingTexts: _supportingTexts(json['supporting_texts']),
  );

  List<EssaySupportingText> _supportingTexts(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => EssaySupportingText(
            body: e['body'] as String? ?? '',
            title: e['title'] as String?,
            source: e['source'] as String?,
          ),
        )
        .where((e) => e.body.trim().isNotEmpty)
        .toList(growable: false);
  }
}
