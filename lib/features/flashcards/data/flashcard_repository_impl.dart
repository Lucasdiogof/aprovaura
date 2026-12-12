import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Online transport only. Never stores protected card text on disk.
/// Offline persistence must be wired to the existing access lifecycle first.
class FlashcardRepositoryImpl implements FlashcardRepository {
  FlashcardRepositoryImpl(this._client, this._locale);
  final SupabaseClient _client;
  final LocaleCubit _locale;

  @override
  String get locale => _locale.state.databaseLocale;

  @override
  Stream<String> get localeChanges =>
      _locale.stream.map((l) => l.databaseLocale).distinct();

  @override
  Future<Result<bool>> validateSession(List<Flashcard> cards) => _call(
    'validate_flashcard_session',
    {'p_cards': cards.map((c) => c.identity).toList(), 'p_locale': locale},
    (raw) {
      final byId = {for (final row in _rows(raw)) row['id']: row};
      return cards.every(
        (c) =>
            byId[c.id]?['version'] == c.version &&
            byId[c.id]?['translation_revision'] == c.translationRevision,
      );
    },
  );

  @override
  Future<Result<Map<String, dynamic>>> studyStepStatus(String stepId) =>
      _call('get_study_step_status', {'p_step_id': stepId}, _map);

  @override
  Future<Result<String?>> nextStepNode(String stepId) => _call(
    'next_flashcard_node',
    {'p_step_id': stepId},
    (raw) => _map(raw)['node_id'] as String?,
  );

  @override
  Future<Result<Map<String, dynamic>>> stats({String? category}) =>
      _call('get_flashcard_stats', {'p_category': category}, _map);

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  Stream<String?> get accountChanges => _client.auth.onAuthStateChange
      .map((event) => event.session?.user.id)
      .distinct();

  Future<Result<T>> _call<T>(
    String name,
    Map<String, dynamic> params,
    T Function(Object?) parse,
  ) async {
    final uid = userId;
    if (uid == null) return Error(AuthFailure());
    try {
      final raw = await _client
          .rpc<Object?>(name, params: params)
          .withRequestTimeout();
      if (userId != uid) return Error(AuthFailure());
      return Success(parse(raw));
    } catch (error) {
      if (userId != uid) return Error(AuthFailure());
      return Error(failureFromError(error));
    }
  }

  static Map<String, dynamic> _map(Object? raw) =>
      Map<String, dynamic>.from(raw as Map);

  static List<Map<String, dynamic>> _rows(Object? raw) => [
    for (final row in raw as List) _map(row),
  ];

  @override
  Future<Result<List<Flashcard>>> session(FlashcardScope scope) =>
      _call('get_flashcard_session', {
        'p_node_id': scope.nodeId,
        'p_subject': scope.subject,
        'p_category': scope.category,
        'p_locale': _locale.state.databaseLocale,
        'p_limit': scope.limit,
        'p_new_limit': scope.newLimit,
        'p_mode': scope.mode,
      }, (raw) => _rows(raw).map(Flashcard.fromJson).toList(growable: false));

  @override
  Future<Result<List<FlashcardNodeOverview>>> overview({String? category}) =>
      _call(
        'get_flashcard_overview',
        {'p_category': category, 'p_locale': _locale.state.databaseLocale},
        (raw) => _rows(
          raw,
        ).map(FlashcardNodeOverview.fromJson).toList(growable: false),
      );

  @override
  Future<Result<FlashcardReviewReceipt>> submit(
    List<FlashcardReviewEvent> events,
  ) {
    final owner = userId;
    if (owner == null ||
        events.any((e) => e.ownerId != null && e.ownerId != owner)) {
      return Future.value(Error(AuthFailure()));
    }
    return _call('submit_flashcard_reviews', {
      'p_reviews': events.map((e) => e.toJson()).toList(growable: false),
    }, (raw) => FlashcardReviewReceipt.fromJson(_map(raw)));
  }

  @override
  Future<Result<Map<String, dynamic>>> nodeAvailability(String nodeId) =>
      _call('get_flashcard_node_availability', {'p_node': nodeId}, _map);

  @override
  Future<Result<Map<String, dynamic>>> dueSummary({String? category}) =>
      _call('get_due_summary', {'p_category': category}, _map);

  @override
  Future<Result<List<Map<String, dynamic>>>> history({
    DateTime? before,
    String? beforeId,
    int limit = 50,
  }) => _call('get_flashcard_history', {
    'p_before': before?.toUtc().toIso8601String(),
    'p_before_id': beforeId,
    'p_limit': limit,
  }, _rows);
}
