import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/flashcards/data/flashcard_runtime.dart';
import 'package:aura/features/flashcards/domain/flashcard_repository.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_history_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_performance_page.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Public integration seam. No changes to app_router, Home or theory/trails.
class FlashcardNavigation {
  const FlashcardNavigation._();
  static Future<void> openHub(BuildContext context) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards'),
        builder: (_) => BlocProvider(
          create: (_) => FlashcardHubCubit(sl<FlashcardRuntime>())..load(),
          child: const FlashcardHubPage(),
        ),
      ),
    );
  }

  /// Botão "Memorizar" da teoria: só existe se o tópico tem cartões publicados
  /// (uma contagem, sem baixar cartões). Falha de rede/plano => sem botão; o
  /// hub explica o motivo.
  static Future<bool> nodeHasCards(String nodeId) async {
    final r = await sl<FlashcardRepository>().nodeAvailability(nodeId);
    return r is Success<Map<String, dynamic>> &&
        ((r.data['published'] as num?)?.toInt() ?? 0) > 0;
  }

  static Future<void> openSession(
    BuildContext context,
    FlashcardScope scope, {
    String? title,
    String? subtitle,
    Map<String, String> topics = const {},
  }) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards/session'),
        builder: (_) => BlocProvider(
          create: (_) =>
              FlashcardSessionCubit(sl<FlashcardRuntime>(), scope)..load(),
          child: FlashcardSessionPage(
            title: title,
            subtitle: subtitle,
            topics: topics,
          ),
        ),
      ),
    );
  }

  /// Trail step with several topics: resume the interrupted session of this
  /// step, else ask the server which topic still needs study (no cards are
  /// downloaded to decide), else a local round-robin when offline.
  static Future<void> openStepSession(
    BuildContext context,
    String stepId,
    List<String> nodeIds, {
    String? title,
  }) async {
    if (openPaywallIfBlocked(context)) return;
    final runtime = sl<FlashcardRuntime>();
    final store = runtime.storeForCurrentUser();
    final lang = context.read<LocaleCubit>().state;
    FlashcardScope? scope;
    if (store != null) {
      final saved = await store.readSession(runtime.repository.locale);
      final n = saved?.scope.nodeId;
      if (n != null && nodeIds.contains(n)) scope = saved!.scope;
    }
    if (scope == null) {
      String? node;
      final next = runtime.monitor.isOnline
          ? await runtime.repository.nextStepNode(stepId)
          : null;
      if (next is Success<String?>) {
        node = next.data;
        if (node == null) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(FlashcardStrings(lang).nothingNow)),
            );
          }
          return;
        }
      } else if (store != null && nodeIds.isNotEmpty) {
        node = nodeIds[await store.nextRoundRobin(stepId, nodeIds.length)];
      }
      if (node == null) return;
      final prefs = await store?.prefs() ?? const FlashcardPrefs();
      scope = FlashcardScope(
        nodeId: node,
        limit: prefs.limit,
        newLimit: prefs.newLimit,
      );
    }
    if (!context.mounted) return;
    await openSession(context, scope, title: title);
  }

  static Future<void> openPerformance(
    BuildContext context,
    FlashcardHubCubit hub,
  ) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards/performance'),
        builder: (_) => BlocProvider.value(
          value: hub,
          child: const FlashcardPerformancePage(),
        ),
      ),
    );
  }

  static Future<void> openHistory(BuildContext context) async {
    if (openPaywallIfBlocked(context)) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'flashcards/history'),
        builder: (_) => FlashcardHistoryPage(runtime: sl<FlashcardRuntime>()),
      ),
    );
  }
}
