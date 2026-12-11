import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/attribution/campaign_attribution.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/sync/pending_sync_queue.dart';
import 'package:aura/core/network/request_guard.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/content_category/data/category_rpc.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/progress/domain/entities/profile_stats.dart';
import 'package:aura/features/progress/domain/entities/topic_progress.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/domain/entities/question_difficulty.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(
    this._client,
    this._cache,
    this._queue,
    this._monitor, {
    ContentCategory? Function()? categorySource,
  }) : _categorySource = categorySource ?? _noCategory;

  static ContentCategory? _noCategory() => null;

  /// The objective being studied; null = no filter.
  final ContentCategory? Function() _categorySource;

  final SupabaseClient _client;
  final OfflineCache _cache;
  final PendingSyncQueue _queue;
  final ConnectionMonitor _monitor;

  // Personal data: keyed by the signed-in user and wiped on sign-out.
  String? _progressKey(List<String> ids, QuestionDifficulty? difficulty) {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final sorted = [...ids]..sort();
    return _cache.userKey(
      uid,
      'progress.${difficulty?.dbValue ?? 'all'}.'
      '${_categorySource()?.dbValue ?? 'all'}.${sorted.join(',').hashCode}',
    );
  }

  @override
  Future<Map<String, TopicProgress>?> cachedBatchProgress(
    List<String> catalogNodeIds, {
    QuestionDifficulty? difficulty,
  }) async {
    final key = _progressKey(catalogNodeIds, difficulty);
    if (key == null) return null;
    final raw = _cache.read(key);
    if (raw is! Map) return null;
    try {
      return {
        for (final entry in raw.entries)
          entry.key as String: TopicProgress(
            completed: (entry.value as Map)['completed'] as int,
            total: (entry.value as Map)['total'] as int,
          ),
      };
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<Map<String, TopicProgress>>> getBatchProgress(
    List<String> catalogNodeIds, {
    QuestionDifficulty? difficulty,
  }) async {
    if (catalogNodeIds.isEmpty) return const Success({});
    try {
      final params = {
        'p_node_ids': catalogNodeIds,
        'p_difficulty': difficulty?.dbValue,
      };
      final category = _categorySource();
      List<dynamic> rows;
      if (category == null) {
        rows = await _client
            .rpc<List<dynamic>>('catalog_node_progress', params: params)
            .withRequestTimeout();
      } else {
        // The by-category totals live in a separate function (migration
        // 20261217000100); without it, fall back to the unfiltered totals.
        try {
          rows = await _client
              .rpc<List<dynamic>>(
                'catalog_node_progress_by_category',
                params: {...params, 'p_category': category.dbValue},
              )
              .withRequestTimeout();
        } on PostgrestException catch (e) {
          if (e.code != 'PGRST202' && e.code != '42883') rethrow;
          rows = await _client
              .rpc<List<dynamic>>('catalog_node_progress', params: params)
              .withRequestTimeout();
        }
      }
      final progress = <String, TopicProgress>{
        for (final row in rows.cast<Map<String, dynamic>>())
          row['node_id'] as String: TopicProgress(
            completed: row['completed'] as int,
            total: row['total'] as int,
          ),
      };
      await storeBatchProgress(
        catalogNodeIds,
        progress,
        difficulty: difficulty,
      );
      return Success(progress);
    } catch (error) {
      return Error(failureFromError(error));
    }
  }

  @override
  Future<void> storeBatchProgress(
    List<String> catalogNodeIds,
    Map<String, TopicProgress> progress, {
    QuestionDifficulty? difficulty,
  }) async {
    final key = _progressKey(catalogNodeIds, difficulty);
    if (key == null) return;
    await _cache.write(key, {
      for (final e in progress.entries)
        e.key: {'completed': e.value.completed, 'total': e.value.total},
    });
  }

  // Offline, the answer is kept on the device and sent later (see
  // PendingSyncQueue); the result is a QueuedOfflineFailure so nothing
  // upstream mistakes it for "already saved on the server".
  @override
  Future<Result<void>> registerQuestionAnswered({
    required String questionId,
    required bool isCorrect,
  }) async {
    unawaited(campaignAttribution?.questionAnswered());
    Future<Result<void>> queue() async {
      await _queue.enqueue(
        PendingAction(
          kind: PendingKind.answer,
          key: questionId,
          payload: {
            'isCorrect': isCorrect,
            'answeredAt': DateTime.now().toUtc().toIso8601String(),
          },
        ),
      );
      return Error(QueuedOfflineFailure());
    }

    if (!_monitor.isOnline) return queue();
    // Older offline answers go first so a newer answer is never overwritten
    // by an older one replayed after it.
    if (_queue.pendingCount > 0) {
      await _queue.flush();
      if (!_monitor.isOnline) return queue();
    }
    try {
      await _client
          .rpc<void>(
            'register_question_answered',
            params: {'p_question_id': questionId, 'p_is_correct': isCorrect},
          )
          .withRequestTimeout();
      return const Success(null);
    } catch (_) {
      // Qualquer falha (rede ou servidor): a resposta fica guardada no aparelho e a fila reenvia no próximo
      // momento oportuno (reconexão, abertura do app), com limite de tentativas. O aluno não vê erro.
      return queue();
    }
  }

  @override
  Future<Result<ProfileStats>> getProfileStats() async {
    try {
      final rows = await categoryRpc(
        _client,
        'get_profile_stats',
        {},
        _categorySource(),
      ).withRequestTimeout();
      final row = rows.cast<Map<String, dynamic>>().first;
      return Success(
        ProfileStats(
          totalAnswered: row['total_answered'] as int,
          correctAnswered: row['correct_answered'] as int,
        ),
      );
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> registerRegionFound({
    required String catalogNodeId,
    required String regionId,
  }) async {
    try {
      await _client.rpc<void>(
        'register_region_found',
        params: {'p_catalog_node_id': catalogNodeId, 'p_region_id': regionId},
      );
      return const Success(null);
    } on PostgrestException {
      return Error(ServerFailure());
    } catch (_) {
      return Error(UnexpectedFailure());
    }
  }
}
