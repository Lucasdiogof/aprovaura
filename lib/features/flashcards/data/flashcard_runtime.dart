import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/domain/repositories/access_repository.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_offline_store.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-scoped. No catalog reads on startup; only checks the current owner's
/// pending journal. The central AccessCubit remains the authority.
class FlashcardRuntime {
  FlashcardRuntime(
    this.repository,
    this.prefs,
    this.access,
    this.monitor,
    this.accessRepository,
  );
  final FlashcardRepository repository;
  final SharedPreferences prefs;
  final AccessCubit access;
  final ConnectionMonitor monitor;
  final AccessRepository accessRepository;
  AccessStatus? _verified;
  Future<void>? _flushing;
  bool _wired = false;
  String? _authorizedOwner;

  FlashcardOfflineStore? storeForCurrentUser() {
    final uid = repository.userId;
    return uid == null ? null : FlashcardOfflineStore(prefs, uid);
  }

  bool allowed(String owner, {bool offline = false}) {
    final s = access.state;
    final verified = _verified;
    if (repository.userId != owner ||
        _authorizedOwner != owner ||
        access.gate != AccessGate.open ||
        s.legalPending.isNotEmpty ||
        !s.status.allowed ||
        verified == null ||
        !verified.allowed ||
        verified.needsConnection)
      return false;
    final now = DateTime.now().toUtc();
    if (verified.enforced &&
        [
          verified.accessUntil,
          verified.authorizationExpiresAt,
          s.status.accessUntil,
          s.status.authorizationExpiresAt,
        ].whereType<DateTime>().any((d) => !d.isAfter(now)))
      return false;
    if (offline &&
        verified.enforced &&
        (!verified.fromOfflineGrant || verified.authorizationExpiresAt == null))
      return false;
    return true;
  }

  /// Force the existing server/signed-grant verification before opening any
  /// cached content. A different account never inherits the previous decision.
  Future<bool> authorize(String owner, {bool offline = false}) async {
    if (repository.userId != owner) return false;
    // Independent owner-bound check avoids inheriting an in-flight AccessCubit
    // refresh that was started for the previous account. Same verifier/gate.
    final verified = await accessRepository.refresh();
    if (repository.userId != owner || verified is! Success<AccessStatus>)
      return false;
    await access.refresh(force: true);
    if (repository.userId != owner || access.state.failure != null)
      return false;
    _verified = verified.data;
    _authorizedOwner = owner;
    return allowed(owner, offline: offline);
  }

  void wire() {
    if (_wired) return;
    _wired = true;
    String? previous = repository.userId;
    repository.accountChanges.listen((uid) {
      if (previous != uid) {
        final old = previous;
        previous = uid;
        _authorizedOwner = null;
        _verified = null;
        if (old != null)
          unawaited(FlashcardOfflineStore(prefs, old).clearDeck());
      }
      if (uid != null) unawaited(sync());
    });
    access.stream.listen((s) {
      final store = storeForCurrentUser();
      if (store == null) return;
      if (access.gate == AccessGate.paywall ||
          access.gate == AccessGate.connectionRequired ||
          access.gate == AccessGate.signupRequired ||
          access.gate == AccessGate.updateRequired) {
        unawaited(store.clearDeck());
      }
      if (access.gate == AccessGate.open && !s.loading && monitor.isOnline)
        unawaited(sync());
    });
    monitor.onReconnect(sync);
  }

  Future<void> sync() {
    if (!monitor.isOnline) return Future.value();
    return _flushing ??= _runSync().whenComplete(() => _flushing = null);
  }

  Future<void> _runSync() async {
    final store = storeForCurrentUser();
    if (store == null) return;
    try {
      // Avoid refreshing access / making requests if there's nothing to send.
      if ((await store.pending()).isEmpty) return;
      if (!await authorize(store.owner) || !monitor.isOnline) return;
      while (allowed(store.owner) && monitor.isOnline) {
        final batch = (await store.pending()).take(200).toList();
        if (batch.isEmpty || !allowed(store.owner)) break;
        final result = await repository.submit(batch);
        if (repository.userId != store.owner) break;
        if (result case Success(:final data)) {
          // Only acknowledge UUIDs in the request (defensive).
          final ids = batch.map((e) => e.id).toSet();
          if (!data.accepted.every(ids.contains) ||
              !data.duplicates.every(ids.contains) ||
              !data.rejected.keys.every(ids.contains))
            break;
          await store.reconcile(data);
          final remaining = (await store.pending()).map((e) => e.id).toSet();
          if (batch.every((e) => remaining.contains(e.id))) break;
        } else {
          if (result case Error(:final failure)
              when failure is PremiumRequiredFailure ||
                  failure is AuthFailure ||
                  failure is EmailUnverifiedFailure) {
            await store.clearDeck();
          }
          break;
        }
      }
    } catch (_) {
      // Pending events remain; the hub exposes journal/read errors and counts.
      // No logging of user IDs, card contents or event payloads.
    }
  }
}
